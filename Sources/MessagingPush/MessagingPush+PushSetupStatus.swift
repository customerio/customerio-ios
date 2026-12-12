@_spi(Internal) import CioInternalCommon
import Foundation

public extension MessagingPush {
    /// Handles a failed registration for remote notifications, from every integration path.
    /// Reports the failure as the push setup status. The device stays on the profile.
    @_spi(Internal)
    func didFailToRegisterForRemoteNotifications(error: Error) {
        logger.error("CIO: Failed to register for remote notifications: \(error.localizedDescription)")
        // The SDK registers again on the next launch
        guard !Self.isTransientTokenError(error) else { return }

        reportNoToken(PushSetupStatus(failure: error, fallback: .apnsRegistrationFailed))
    }

    /// Reports that the app has no push token because Firebase couldn't fetch one.
    /// `error` is Firebase's error, or nil when it gave no token and no error.
    /// Callers retry a transient error (see `isTransientTokenError`) before reporting it.
    @_spi(Internal)
    func didFailToGetPushToken(error: Error?) {
        reportNoToken(error.map { PushSetupStatus(failure: $0, fallback: .tokenFetchFailed) } ?? .noToken(reason: .tokenFetchFailed, detail: ""))
    }

    /// Errors from not reaching the server or a busy client, which a later fetch can fix. Same cases as Android.
    /// Firebase passes a network failure through as the URL error, or as Installations' server-unreachable code.
    @_spi(Internal)
    static func isTransientTokenError(_ error: Error) -> Bool {
        let error = error as NSError
        switch error.domain {
        case NSURLErrorDomain:
            return transientURLErrorCodes.contains(error.code)
        case firebaseInstallationsErrorDomain:
            // ServerUnreachable: network error or backoff
            return error.code == 2
        case firebaseMessagingErrorDomain:
            // Timeout, Network, OperationInProgress, or a server error Firebase passes through as code 0
            return [3, 4, 5].contains(error.code) || (error.code == 0 && transientFirebaseServerErrors.contains(error.localizedFailureReason ?? ""))
        default:
            return false
        }
    }

    /// Saves the result of the latest push registration. Returns whether it differs from the saved one.
    internal func savePushSetupStatus(_ status: PushSetupStatus) -> Bool {
        // APNs and Firebase callbacks arrive on different threads
        Self.pushSetupStatusLock.withLock {
            guard globalDataStore.pushSetupStatus != status else { return false }

            globalDataStore.pushSetupStatus = status
            return true
        }
    }

    /// Asks DataPipeline to send the saved status, for a change that no token registration carries.
    internal func postPushSetupStatusChanged() {
        DIGraphShared.shared.eventBusHandler.postEvent(PushSetupStatusChangedEvent())
    }

    private func reportNoToken(_ status: PushSetupStatus) {
        if savePushSetupStatus(status) {
            postPushSetupStatusChanged()
        }
    }

    private static let pushSetupStatusLock = NSLock()
    fileprivate static let firebaseInstallationsErrorDomain = "com.firebase.installations"
    fileprivate static let firebaseMessagingErrorDomain = "com.google.fcm"
    // No network or server unreachable. Not certificate or ATS errors, which won't fix themselves.
    private static let transientURLErrorCodes: Set<Int> = [
        NSURLErrorNotConnectedToInternet,
        NSURLErrorTimedOut,
        NSURLErrorNetworkConnectionLost,
        NSURLErrorCannotConnectToHost,
        NSURLErrorCannotFindHost,
        NSURLErrorDNSLookupFailed,
        NSURLErrorInternationalRoamingOff,
        NSURLErrorDataNotAllowed
    ]
    private static let transientFirebaseServerErrors: Set<String> = ["SERVICE_NOT_AVAILABLE", "INTERNAL_SERVER_ERROR", "InternalServerError", "TIMEOUT"]
}

extension PushSetupStatus {
    /// Status for a failed token registration or fetch. `fallback` is the reason for an error with no better match.
    init(failure: Error, fallback: Reason) {
        let error = failure as NSError
        self = .noToken(reason: Self.reason(for: error, fallback: fallback), detail: "\(error.domain):\(error.code)")
    }

    private static func reason(for error: NSError, fallback: Reason) -> Reason {
        switch (error.domain, error.code) {
        case (NSCocoaErrorDomain, 3000):
            return .missingPushEntitlement
        case (MessagingPush.firebaseInstallationsErrorDomain, 3):
            // InvalidConfiguration
            return .firebaseBadConfig
        case (MessagingPush.firebaseMessagingErrorDomain, 505):
            // MissingDeviceToken: no APNs token yet
            return .apnsTokenMissing
        case (MessagingPush.firebaseMessagingErrorDomain, 0) where error.localizedFailureReason == "AUTHENTICATION_FAILED":
            // Firebase passes the server's error code as the failure reason
            return .fcmAuthFailed
        case _ where MessagingPush.isTransientTokenError(error):
            // Reported only after every retry failed
            return .serviceUnavailable
        default:
            return fallback
        }
    }
}
