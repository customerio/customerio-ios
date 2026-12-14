import CioInternalCommon
import Foundation

/// Product defaults for the tap actions (`customerio://track-event`, `customerio://set-profile-attribute`), each
/// decided here only. Strict by default: an action that breaks a rule is ignored and logged.
enum TapActionPolicy {
    /// Tap actions run only for an identified profile; on an anonymous profile they are ignored.
    static let requiresIdentifiedProfile = true
    /// Attribute names a message can never set, compared without case.
    static let blockedAttributeNames: Set<String> = ["id", "email", "cio_id"]
    /// Attribute name prefixes a message can never set, compared without case.
    static let blockedAttributeNamePrefixes = ["cio_", "_"]

    /// Why an event name is refused, or nil when it is accepted.
    static func eventNameRejection(_ name: String) -> String? {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "the event name is empty" : nil
    }

    /// Why an attribute name is refused, or nil when it is accepted.
    static func attributeNameRejection(_ name: String) -> String? {
        let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if normalized.isEmpty {
            return "the attribute name is empty"
        }
        if blockedAttributeNames.contains(normalized) || blockedAttributeNamePrefixes.contains(where: normalized.hasPrefix) {
            return "the attribute name is reserved"
        }
        return nil
    }

    /// The event properties as a JSON object string. Nil when there are none; a failure when they are not a JSON object.
    static func propertiesJson(_ raw: String?) -> Result<String?, TapActionRejection> {
        guard let raw, !raw.isEmpty else { return .success(nil) }
        guard let object = try? JSONSerialization.jsonObject(with: Data(raw.utf8)), object is [String: Any] else {
            return .failure(TapActionRejection(reason: "the properties are not a JSON object"))
        }
        return .success(raw)
    }

    /// The attribute value as a JSON literal: parsed as JSON so `true` stays a boolean and `42` a number, or the raw
    /// text as a JSON string when it is not valid JSON. Nil when the value is missing.
    static func valueJson(_ raw: String?) -> String? {
        guard let raw else { return nil }
        if (try? JSONSerialization.jsonObject(with: Data(raw.utf8), options: .fragmentsAllowed)) != nil {
            return raw
        }
        return (try? JSONEncoder().encode(raw)).flatMap { String(data: $0, encoding: .utf8) }
    }
}

/// Why a tap action was refused.
struct TapActionRejection: Error, Equatable {
    let reason: String
}

/// Runs `customerio://track-event` and `customerio://set-profile-attribute` by posting an event that DataPipeline
/// handles, the same way in-app metrics reach it. Logs names only, never values.
///
/// Each `prepare` method checks the action and reads the tapping profile and the tap time right away, then returns
/// the work that posts the event. The router calls it before the tap is recorded: recording the tap calls the app's
/// listener, which could identify another profile.
struct TapActions {
    /// The identified user's ID right now, nil when anonymous.
    let identifiedUserId: () -> String?
    /// The time right now.
    let now: () -> Date
    let eventBusHandler: EventBusHandler
    let logger: Logger

    func prepareTrackEvent(name: String, properties: String?) -> () -> Void {
        if let reason = TapActionPolicy.eventNameRejection(name) {
            return ignore("track-event", reason)
        }
        let propertiesJson: String?
        switch TapActionPolicy.propertiesJson(properties) {
        case .success(let json):
            propertiesJson = json
        case .failure(let rejection):
            return ignore("track-event \(name)", rejection.reason)
        }
        return whenIdentified("track-event \(name)") { [eventBusHandler] userId, tapTime in
            eventBusHandler.postEvent(TrackInAppActionEvent(userId: userId, name: name, propertiesJson: propertiesJson, timestamp: tapTime))
        }
    }

    func prepareSetProfileAttribute(name: String, value: String?) -> () -> Void {
        if let reason = TapActionPolicy.attributeNameRejection(name) {
            return ignore("set-profile-attribute \(name)", reason)
        }
        guard let valueJson = TapActionPolicy.valueJson(value) else {
            return ignore("set-profile-attribute \(name)", "the value is missing")
        }
        return whenIdentified("set-profile-attribute \(name)") { [eventBusHandler] userId, tapTime in
            eventBusHandler.postEvent(SetProfileAttributeInAppActionEvent(userId: userId, name: name, valueJson: valueJson, timestamp: tapTime))
        }
    }

    /// Reads the user identified at the moment of the tap, and the tap time, and returns the work that runs `post`
    /// with them, so the action stays that user's even if another profile is identified before it is delivered.
    private func whenIdentified(_ description: String, _ post: @escaping (String, Date) -> Void) -> () -> Void {
        let tapTime = now()
        guard let userId = identifiedUserId(), !userId.isEmpty else {
            guard TapActionPolicy.requiresIdentifiedProfile else { return {} }
            return ignore(description, "the profile is not identified")
        }
        return { [logger] in
            logger.logWithModuleTag("Reserved action \(description): sending to DataPipeline", level: .info)
            post(userId, tapTime)
        }
    }

    /// Logs why the action is ignored, and returns no work.
    private func ignore(_ description: String, _ reason: String) -> () -> Void {
        logger.logWithModuleTag("Reserved action \(description) ignored: \(reason)", level: .info)
        return {}
    }
}
