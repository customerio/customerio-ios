import Foundation

/// What the app's preferences hold after a run, one entry per domain, with the values that differ on
/// every run by design replaced: the run's write key, random ids, timestamps. Two builds that persist
/// the same state give the same snapshot, so a refactor that changes what is stored (or stops storing
/// something) shows up even when no hand-off changes. The SDK's stores and Segment's are all
/// `UserDefaults` suites in the app's own `Library/Preferences`; a run launched into the simulator's
/// xctest agent shares that directory with the simulator's own services, so only theirs are read.
enum StorageSnapshot {
    /// The SDK's suites (`io.customer.sdk.<bundle>.<siteId>`, `.shared`) and Segment's
    /// (`com.segment.storage.<writeKey>`)
    private static let domainPrefixes = ["io.customer.", "com.segment."]

    private static let uuid = "[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}"
    private static let isoTime = "\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}(\\.\\d+)?(Z|[+-]\\d{2}:?\\d{2})?"
    private static let longNumber = "\\b\\d{10,}(\\.\\d+)?\\b"

    static func of(writeKey: String) -> [String: String] {
        guard let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first else { return [:] }
        let files = (try? FileManager.default.contentsOfDirectory(atPath: library.appendingPathComponent("Preferences").path)) ?? []
        var snapshot: [String: String] = [:]
        for file in files where file.hasSuffix(".plist") {
            let domain = String(file.dropLast(".plist".count))
            guard domainPrefixes.contains(where: domain.hasPrefix) else { continue }
            // Earlier runs' domains are emptied at the start of each run (`wipeAppData`), not deleted
            guard let values = UserDefaults.standard.persistentDomain(forName: domain), !values.isEmpty else { continue }
            snapshot[normalize(domain, writeKey)] = values
                .map { normalize("\($0.key) = \(render($0.value))", writeKey) }
                .sorted()
                .joined(separator: "\n")
        }
        return snapshot
    }

    /// Stable text for a preferences value: dictionaries by key, JSON or property-list data as its
    /// contents (Segment encodes its values as property lists).
    private static func render(_ value: Any) -> String {
        switch value {
        case is Date: return "<time>"
        case let data as Data:
            if let json = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) { return render(json) }
            if let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) { return render(plist) }
            return "<\(data.count) bytes>"
        case let dictionary as [String: Any]:
            return "{" + dictionary.sorted { $0.key < $1.key }.map { "\($0.key): \(render($0.value))" }.joined(separator: ", ") + "}"
        case let array as [Any]: return "[" + array.map(render).joined(separator: ", ") + "]"
        default: return "\(value)"
        }
    }

    private static func normalize(_ text: String, _ writeKey: String) -> String {
        text
            .replacingOccurrences(of: writeKey, with: "<writeKey>")
            .replacingOccurrences(of: uuid, with: "<uuid>", options: .regularExpression)
            .replacingOccurrences(of: isoTime, with: "<time>", options: .regularExpression)
            .replacingOccurrences(of: longNumber, with: "<n>", options: .regularExpression)
    }
}
