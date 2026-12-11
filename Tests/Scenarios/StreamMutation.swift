import Foundation

/// A defect put into a run's captured outputs (`CIO_DATAPIPELINES_MUTATION`), to show the grader
/// catches it. `drop`, `duplicate` and `swap` touch the run's first `segment.track`: `drop` removes
/// it, `duplicate` makes it twice, `swap` moves it after the next output. `wrong_user` makes the first
/// output of any kind that carries a non-empty `user` carry `mallory` instead. `missing_field` removes
/// every `p.*` field and `path` from the first output carrying any; `wrong_delivery` makes the first
/// output carrying a `p.deliveryId` name another delivery. The SDK runs untouched; only the stream the
/// grader reads changes.
enum StreamMutation: String, CaseIterable {
    case drop
    case duplicate
    case wrongUser = "wrong_user"
    case swap
    case missingField = "missing_field"
    case wrongDelivery = "wrong_delivery"

    static let otherUser = "mallory"
    static let otherDelivery = "d9"
    static let deliveryField = "p.deliveryId"

    func apply(_ emitted: [Emitted]) -> [Emitted] {
        guard let first = emitted.firstIndex(where: isTarget) else { return emitted }
        var records = emitted
        let target = records[first]
        switch self {
        case .drop:
            records.remove(at: first)
        case .duplicate:
            records.insert(target, at: first + 1)
        case .wrongUser:
            records[first] = target.with(target.fields.merging(["user": Self.otherUser]) { _, other in other })
        case .swap:
            guard let next = records[(first + 1)...].firstIndex(where: \.isHandOff) else { return emitted }
            records.remove(at: first)
            records.insert(target, at: next)
        case .missingField:
            records[first] = target.with(target.fields.filter { !Self.isPayloadField($0.key) })
        case .wrongDelivery:
            records[first] = target.with(target.fields.merging([Self.deliveryField: Self.otherDelivery]) { _, other in other })
        }
        return records.enumerated().map { Emitted(index: $0.offset, ev: $0.element.ev, io: $0.element.io, fields: $0.element.fields) }
    }

    /// The output this mutation changes.
    private func isTarget(_ record: Emitted) -> Bool {
        guard record.isHandOff else { return false }
        switch self {
        case .drop, .duplicate, .swap: return record.ev == "segment.track"
        case .wrongUser: return !(record.fields["user"] ?? "").isEmpty
        case .missingField: return record.fields.keys.contains(where: Self.isPayloadField)
        case .wrongDelivery: return record.fields[Self.deliveryField] != nil
        }
    }

    /// A `p.*` field or an HTTP output's `path`.
    private static func isPayloadField(_ key: String) -> Bool {
        key.hasPrefix(DataPipelinesVocabulary.propertyPrefix) || key == "path"
    }
}

private extension Emitted {
    func with(_ fields: [String: String]) -> Emitted {
        Emitted(index: index, ev: ev, io: io, fields: fields)
    }
}
