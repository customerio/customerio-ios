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
struct TapActions {
    /// The identified user's ID right now, nil when anonymous. Read synchronously when the button is tapped.
    let identifiedUserId: () -> String?
    let eventBusHandler: EventBusHandler
    let logger: Logger

    func trackEvent(name: String, properties: String?) {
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
        withIdentifiedProfile("track-event \(name)") { userId in
            eventBusHandler.postEvent(TrackInAppActionEvent(userId: userId, name: name, propertiesJson: propertiesJson))
        }
    }

    func setProfileAttribute(name: String, value: String?) {
        if let reason = TapActionPolicy.attributeNameRejection(name) {
            return ignore("set-profile-attribute \(name)", reason)
        }
        guard let valueJson = TapActionPolicy.valueJson(value) else {
            return ignore("set-profile-attribute \(name)", "the value is missing")
        }
        withIdentifiedProfile("set-profile-attribute \(name)") { userId in
            eventBusHandler.postEvent(SetProfileAttributeInAppActionEvent(userId: userId, name: name, valueJson: valueJson))
        }
    }

    /// Runs `body` with the user identified at the moment of the tap, so the action stays theirs even if another
    /// profile is identified before it is delivered.
    private func withIdentifiedProfile(_ description: String, _ body: (String) -> Void) {
        guard let userId = identifiedUserId(), !userId.isEmpty else {
            guard TapActionPolicy.requiresIdentifiedProfile else { return }
            return ignore(description, "the profile is not identified")
        }
        logger.logWithModuleTag("Reserved action \(description): sending to DataPipeline", level: .info)
        body(userId)
    }

    private func ignore(_ description: String, _ reason: String) {
        logger.logWithModuleTag("Reserved action \(description) ignored: \(reason)", level: .info)
    }
}
