import CioInternalCommon

extension PushSetupStatus {
    /// Profile event for a failed setup when there's no device to carry the status.
    static let failedEventName = "Push Setup Failed"

    /// Device attributes for the status. Reason and detail are empty when the app has a token,
    /// which clears values sent before, as a missing attribute keeps them.
    var deviceAttributes: [String: Any] {
        ["cio_push_setup_status": status, "cio_push_setup_reason": reason, "cio_push_setup_detail": detail]
    }

    /// Properties of the failed event. It has no device, so it names the platform.
    var failedEventProperties: [String: Any] {
        deviceAttributes.mergeWith(["platform": "ios"])
    }
}

extension Dictionary where Key == String, Value == Any {
    /// Adds the push setup status attributes, over any value the app passed. Unchanged when there's no status yet.
    func withPushSetupStatus(_ status: PushSetupStatus?) -> [String: Any] {
        guard let status else { return self }

        return mergeWith(status.deviceAttributes)
    }
}

extension DataPipelineImplementation {
    /// Sends the push setup status when MessagingPush reports a change that no token registration carries.
    func subscribeToPushSetupStatus() {
        eventBusHandler.addObserver(PushSetupStatusChangedEvent.self) { [weak self] _ in
            DataPipelineLogTail.input("bus.push_setup_status") { self?.sendPushSetupStatus() }
        }
    }

    /// Runs on logout and before another profile is identified. Without a token there's no device to carry a failure,
    /// so the status is forgotten and the next profile can get the event. With a token, it goes on the next device update.
    func forgetPushSetupStatusWithoutToken() {
        deviceTokenLock.lock()
        defer { deviceTokenLock.unlock() }

        guard registeredDeviceToken == nil else { return }

        globalDataStore.pushSetupStatus = nil
    }

    /// Sends a status that changed without a new token: on a device update for an identified profile with a token,
    /// or as a profile event for a failure without a token.
    func sendPushSetupStatus() {
        // Held through sending, as in token registration, so a token registered meanwhile isn't replaced by this one
        deviceTokenLock.lock()
        defer { deviceTokenLock.unlock() }

        guard let status = globalDataStore.pushSetupStatus else { return }

        if let token = registeredDeviceToken {
            // An anonymous device update would re-create a device deleted on logout; the next identify sends the status
            guard registeredUserId != nil else { return }
            addDeviceAttributes(token: token)
        } else if status != .ok {
            segment.track(name: PushSetupStatus.failedEventName, properties: status.failedEventProperties)
        }
    }
}
