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
        var properties: JSON?
        if let propertiesJson = event.propertiesJson {
            guard let object = Self.jsonValue(propertiesJson) as? [String: Any], let json = try? JSON(object) else {
                logger.error("In-app action event \(event.name) ignored: properties are not a JSON object")
                return
            }
            properties = json
        }
        writePinned(TrackEvent(event: event.name, properties: properties), userId: event.userId, tapTime: event.timestamp, action: "event \(event.name)")
    }

    /// Sets the profile attribute an in-app button asked for, on the profile that tapped it, if that profile is still
    /// the identified one. Written pinned to that profile and the tap time, like `trackInAppAction`.
    func setProfileAttributeFromInAppAction(_ event: SetProfileAttributeInAppActionEvent) {
        guard let value = Self.jsonValue(event.valueJson), let traits = try? JSON([event.name: value]) else {
            logger.error("In-app action attribute \(event.name) ignored: the value is not valid JSON")
            return
        }
        writePinned(IdentifyEvent(userId: event.userId, traits: traits), userId: event.userId, tapTime: event.timestamp, action: "attribute \(event.name)")
    }

    /// Writes `event` for `userId` if that user is still the identified one, under the identity lock so an identify
    /// or clearIdentify can't land between the check and the write.
    ///
    /// The event carries its own message ID (so the server can drop a re-sent copy) and the anonymous ID read with the
    /// check, since `process` doesn't add them. An identify written here only sets an attribute: it never tells other
    /// modules a profile was identified, so in-app, Live Activities and the rest keep the current profile.
    private func writePinned<E: RawEvent>(_ event: E, userId: String, tapTime: Date, action: String) {
        identityLock.lock()
        defer { identityLock.unlock() }

        guard isStillIdentified(userId, action: action) else { return }
        var pinned = event
        pinned.userId = userId
        pinned.anonymousId = segment.anonymousId
        let messageId = UUID().uuidString
        pinned.messageId = messageId
        pinned.timestamp = tapTime.string(format: .iso8601WithMilliseconds)
        if pinned is IdentifyEvent {
            publishedEvents.markAttributeOnly(identifyMessageId: messageId)
        }
        segment.process(event: pinned)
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
