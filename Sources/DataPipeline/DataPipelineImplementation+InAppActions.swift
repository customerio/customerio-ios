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

    /// Tracks the event an in-app button asked for, if the profile that tapped it is still the identified one.
    func trackInAppAction(_ event: TrackInAppActionEvent) {
        guard registeredUserId == event.userId else {
            logger.info("In-app action event \(event.name) ignored: the profile that tapped it is no longer identified")
            return
        }
        var properties: [String: Any]?
        if let propertiesJson = event.propertiesJson {
            guard let object = Self.jsonValue(propertiesJson) as? [String: Any] else {
                logger.error("In-app action event \(event.name) ignored: properties are not a JSON object")
                return
            }
            properties = object
        }
        track(name: event.name, properties: properties)
    }

    /// Sets the profile attribute an in-app button asked for, if the profile that tapped it is still the identified one.
    func setProfileAttributeFromInAppAction(_ event: SetProfileAttributeInAppActionEvent) {
        guard registeredUserId == event.userId else {
            logger.info("In-app action attribute \(event.name) ignored: the profile that tapped it is no longer identified")
            return
        }
        guard let value = Self.jsonValue(event.valueJson) else {
            logger.error("In-app action attribute \(event.name) ignored: the value is not valid JSON")
            return
        }
        setProfileAttributes([event.name: value])
    }

    private static func jsonValue(_ json: String) -> Any? {
        try? JSONSerialization.jsonObject(with: Data(json.utf8), options: .fragmentsAllowed)
    }
}
