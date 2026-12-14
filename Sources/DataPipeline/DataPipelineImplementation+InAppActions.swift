import CioAnalytics
import CioInternalCommon
import Foundation

/// Runs what in-app message buttons ask for (`customerio://track-event`, `customerio://set-profile-attribute`).
/// The in-app module posts them on the EventBus so the call goes through the same path as the app's own calls.
extension DataPipelineImplementation {
    func subscribeToInAppActionEvents() {
        eventBusHandler.addObserver(TrackInAppActionEvent.self) { event in
            DataPipelineLogTail.input("bus.inapp_action_track", [("event", event.name)]) { self.trackInAppAction(event) }
        }

        eventBusHandler.addObserver(SetProfileAttributeInAppActionEvent.self) { event in
            DataPipelineLogTail.input("bus.inapp_action_attribute", [("attribute", event.name)]) { self.setProfileAttributeFromInAppAction(event) }
        }
    }

    /// Tracks the event an in-app button asked for, for the profile that tapped it, if that profile is still the
    /// identified one. The event is written pinned to that profile and the tap time, so a later identify can't move it.
    func trackInAppAction(_ event: TrackInAppActionEvent) {
        guard isStillIdentified(event.userId, action: "event \(event.name)") else { return }
        var properties: JSON?
        if let propertiesJson = event.propertiesJson {
            guard let object = Self.jsonValue(propertiesJson) as? [String: Any], let json = try? JSON(object) else {
                logger.error("In-app action event \(event.name) ignored: properties are not a JSON object")
                return
            }
            properties = json
        }
        var trackEvent = TrackEvent(event: event.name, properties: properties)
        trackEvent.userId = event.userId
        trackEvent.timestamp = event.timestamp.string(format: .iso8601WithMilliseconds)
        segment.process(event: trackEvent)
    }

    /// Sets the profile attribute an in-app button asked for, on the profile that tapped it, if that profile is still
    /// the identified one. Written pinned to that profile and the tap time, like `trackInAppAction`.
    func setProfileAttributeFromInAppAction(_ event: SetProfileAttributeInAppActionEvent) {
        guard isStillIdentified(event.userId, action: "attribute \(event.name)") else { return }
        guard let value = Self.jsonValue(event.valueJson), let traits = try? JSON([event.name: value]) else {
            logger.error("In-app action attribute \(event.name) ignored: the value is not valid JSON")
            return
        }
        var identifyEvent = IdentifyEvent(userId: event.userId, traits: traits)
        identifyEvent.timestamp = event.timestamp.string(format: .iso8601WithMilliseconds)
        segment.process(event: identifyEvent)
    }

    /// True when a user is identified and it is the one that tapped. False after a logout or a user switch.
    private func isStillIdentified(_ tappingUserId: String, action: String) -> Bool {
        guard let current = registeredUserId, !current.isEmpty else {
            logger.info("In-app action \(action) ignored: no profile is identified now")
            return false
        }
        guard current == tappingUserId else {
            logger.info("In-app action \(action) ignored: another profile is identified now")
            return false
        }
        return true
    }

    private static func jsonValue(_ json: String) -> Any? {
        try? JSONSerialization.jsonObject(with: Data(json.utf8), options: .fragmentsAllowed)
    }
}
