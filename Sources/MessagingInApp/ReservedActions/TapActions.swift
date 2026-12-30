import CioInternalCommon
import Foundation

/// Who tapped: the identified profile, or an anonymous person when `userId` is nil.
struct TappingProfile: Equatable {
    let userId: String?
    let anonymousId: String

    init(userId: String?, anonymousId: String) {
        self.userId = userId?.isEmpty == true ? nil : userId
        self.anonymousId = anonymousId
    }
}

/// What a message button may ask for. The editor blocks the same names; this guards hand-written links.
enum TapActionPolicy {
    /// Attribute names a message can never set, compared without case.
    static let blockedAttributeNames: Set<String> = ["id", "email", "cio_id"]
    /// Attribute name prefixes a message can never set, compared without case.
    static let blockedAttributeNamePrefixes = ["cio_", "_"]

    /// Whether a message may set the profile attribute `name`: not empty, not an identifier, not reserved.
    static func isAttributeNameAllowed(_ name: String) -> Bool {
        let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if normalized.isEmpty || blockedAttributeNames.contains(normalized) { return false }
        return !blockedAttributeNamePrefixes.contains(where: normalized.hasPrefix)
    }

    /// Whether `raw` is a JSON object.
    static func isJsonObject(_ raw: String) -> Bool {
        (try? JSONSerialization.jsonObject(with: Data(raw.utf8))) is [String: Any]
    }

    /// The attribute value as a JSON literal: parsed as JSON so `true` stays a boolean and `42` a number, or the raw
    /// text as a JSON string when it is not valid JSON. Nil when it is JSON `null`.
    static func valueJson(_ raw: String) -> String? {
        if let value = try? JSONSerialization.jsonObject(with: Data(raw.utf8), options: .fragmentsAllowed) {
            return value is NSNull ? nil : raw
        }
        return (try? JSONEncoder().encode(raw)).flatMap { String(data: $0, encoding: .utf8) }
    }
}

/// Runs `customerio://track-event` and `customerio://set-profile-attribute` by posting an event that DataPipeline
/// handles, the same way in-app metrics reach it.
///
/// Each `prepare` method checks the link and reads who tapped and when right away, then returns the work that posts the
/// event, or that logs why the link is ignored. Logs hold names only, never values.
///
/// An event is tracked for anyone. An attribute is only set on an identified profile: the server rejects attributes of
/// anonymous people.
struct TapActions {
    /// Who would be tapping right now; nil when DataPipeline is not set up.
    let tappingProfile: () -> TappingProfile?
    /// The time right now.
    let now: () -> Date
    let eventBusHandler: EventBusHandler
    let logger: Logger

    func prepareTrackEvent(_ action: ReservedAction) -> () -> Void {
        let name = Self.name(of: action)
        guard !name.isEmpty else { return ignore(action, "the event name is empty") }
        let properties = action.query[ReservedAction.propertiesParameter].flatMap { $0.isEmpty ? nil : $0 }
        if let properties, !TapActionPolicy.isJsonObject(properties) {
            return ignore(action, "the properties are not a JSON object")
        }
        guard let profile = tappingProfile() else { return ignore(action, Self.noDataPipeline) }

        return post(action, TrackInAppActionEvent(userId: profile.userId, anonymousId: profile.anonymousId, name: name, propertiesJson: properties, timestamp: now()))
    }

    func prepareSetProfileAttribute(_ action: ReservedAction) -> () -> Void {
        let name = Self.name(of: action)
        guard TapActionPolicy.isAttributeNameAllowed(name) else { return ignore(action, "the attribute name is empty or reserved") }
        guard let raw = action.query[ReservedAction.valueParameter] else { return ignore(action, "the value is missing") }
        guard let valueJson = TapActionPolicy.valueJson(raw) else { return ignore(action, "the value is null") }
        guard let profile = tappingProfile() else { return ignore(action, Self.noDataPipeline) }
        guard let userId = profile.userId else { return ignore(action, "the profile is not identified") }

        return post(action, SetProfileAttributeInAppActionEvent(userId: userId, name: name, valueJson: valueJson, timestamp: now()))
    }

    private static let noDataPipeline = "DataPipeline is not set up"

    private static func name(of action: ReservedAction) -> String {
        (action.query[ReservedAction.nameParameter] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func post<E: EventRepresentable>(_ action: ReservedAction, _ event: E) -> () -> Void {
        { [eventBusHandler, logger] in
            logger.logWithModuleTag("Reserved action \(action.describeForLogs): sending to DataPipeline", level: .debug)
            eventBusHandler.postEvent(event)
        }
    }

    private func ignore(_ action: ReservedAction, _ reason: String) -> () -> Void {
        { [logger] in
            logger.logWithModuleTag("Reserved action \(action.describeForLogs) ignored: \(reason)", level: .info)
        }
    }
}
