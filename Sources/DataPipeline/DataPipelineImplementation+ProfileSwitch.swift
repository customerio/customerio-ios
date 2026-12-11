import CioInternalCommon

extension DataPipelineImplementation {
    /// Runs before another profile is identified. With a token, removes the device from the old profile.
    /// Without one, forgets the push setup status, so the new profile can get the failure event.
    func leaveIdentifiedProfile() {
        guard registeredDeviceToken != nil else {
            forgetPushSetupStatusWithoutToken()
            return
        }

        dataPipelinesLogger.logDeletingTokenDueToNewProfileIdentification()
        deleteDeviceToken()
    }
}
