import CioInternalCommon

extension DataPipelineImplementation {
    func deleteDeviceToken() {
        logger.info("deleting device token request made")

        // Do not delete push token from device storage. The token is valid
        // once given to SDK. We need it for future profile identifications.

        if let storedToken = registeredDeviceToken {
            // Before the event, so a device update still loading, or a push_enabled refresh, isn't sent after it
            dropDeviceUpdatesInProgress()
            // send delete device event to remove it from current profile only if the token was registered before
            // The Context plugin adds the token when the event is processed, which can be after a newer token is
            // set (events wait while settings refresh). Set the token being deleted on the event.
            let token = contextPlugin.deviceToken ?? storedToken
            segment.track(name: "Device Deleted", properties: nil, deviceToken: token)
        }
    }

    private func dropDeviceUpdatesInProgress() {
        deviceTokenLock.lock()
        defer { deviceTokenLock.unlock() }

        deviceDeletionCount += 1
        // The next registration re-creates the device
        lastSentDeviceUpdate = nil
        // In the same lock section, so a refresh can't see the old value after the count changed
        forgetSentPushEnabled()
    }
}
