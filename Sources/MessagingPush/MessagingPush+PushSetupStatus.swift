@_spi(Internal) import CioInternalCommon
import Foundation

public extension MessagingPush {
    /// Handles a failed registration for remote notifications, from every integration path.
    /// Reports the failure as the push setup status. The device stays on the profile.
    @_spi(Internal)
    func didFailToRegisterForRemoteNotifications(error: Error) {
        logger.error("CIO: Failed to register for remote notifications: \(error.localizedDescription)")
        // The SDK registers again on the next launch
        guard !Self.isNetworkError(error) else { return }

        reportPushSetupFailure(PushSetupStatus(failure: error, fallback: .apnsRegistrationFailed))
    }

    /// Saves a push setup failure and sends it if it changed, except `service_unavailable` while a token is stored.
    @_spi(Internal)
    func reportPushSetupFailure(_ status: PushSetupStatus) {
        // A stored token keeps working through an outage, e.g. an offline launch that must refresh a stale FCM cache
        if case .noToken(reason: .serviceUnavailable, _) = status, globalDataStore.pushDeviceToken != nil { return }

        if savePushSetupStatus(status) {
            postPushSetupStatusChanged()
        }
    }

    /// Errors from not reaching the server, which a later attempt can fix. Same cases as Android.
    @_spi(Internal)
    static func isNetworkError(_ error: Error) -> Bool {
        let error = error as NSError
        return error.domain == NSURLErrorDomain && networkErrorCodes.contains(error.code)
    }

    /// Counts tokens registered through MessagingPush, so a Firebase fetch retrying since before the latest one stops.
    @_spi(Internal)
    static let registeredTokenCount = Synchronized(0)

    /// Counts a non-blank token and saves `ok` if the token shows push works. Returns whether to send the status.
    internal func recordRegisteredToken(_ deviceToken: String, confirmsPushSetup: Bool) -> Bool {
        guard !deviceToken.isBlankOrEmpty() else { return false }

        Self.registeredTokenCount.mutating { $0 += 1 }
        return confirmsPushSetup && savePushSetupStatus(.ok)
    }

    /// Confirms push setup for the stored token without registering it again.
    /// Registering would race a newer token whose save is still on its way to DataPipeline.
    @_spi(Internal)
    func confirmPushSetupForStoredToken() {
        guard let token = globalDataStore.pushDeviceToken, !token.isBlankOrEmpty() else { return }

        if savePushSetupStatus(.ok) {
            postPushSetupStatusChanged()
        }
    }

    /// Saves the result of the latest push registration. Returns whether to send it: any change, except a first `ok`,
    /// which the next device update carries. At the latest, that's the one the SDK sends on the next launch.
    internal func savePushSetupStatus(_ status: PushSetupStatus) -> Bool {
        // APNs and Firebase callbacks arrive on different threads
        Self.pushSetupStatusLock.withLock {
            let previous = globalDataStore.pushSetupStatus
            guard previous != status, !Self.isOutageOverConfigFailure(status, previous: previous) else { return false }

            globalDataStore.pushSetupStatus = status
            return previous != nil || status != .ok
        }
    }

    /// A rejected Firebase config puts Firebase in a backoff that later fetches see as an outage, so an outage keeps the config failure.
    private static func isOutageOverConfigFailure(_ status: PushSetupStatus, previous: PushSetupStatus?) -> Bool {
        guard case .noToken(reason: .serviceUnavailable, _) = status, case .noToken(let previousReason, _)? = previous else { return false }

        return previousReason == .firebaseBadConfig || previousReason == .firebaseNotConfigured
    }

    /// Asks DataPipeline to send the saved status, for a change that no token registration carries.
    internal func postPushSetupStatusChanged() {
        DIGraphShared.shared.eventBusHandler.postEvent(PushSetupStatusChangedEvent())
    }

    private static let pushSetupStatusLock = NSLock()
    // No network or server unreachable. Not certificate or ATS errors, which won't fix themselves.
    private static let networkErrorCodes: Set<Int> = [
        NSURLErrorNotConnectedToInternet,
        NSURLErrorTimedOut,
        NSURLErrorNetworkConnectionLost,
        NSURLErrorCannotConnectToHost,
        NSURLErrorCannotFindHost,
        NSURLErrorDNSLookupFailed,
        NSURLErrorInternationalRoamingOff,
        NSURLErrorDataNotAllowed
    ]
}

public extension PushSetupStatus {
    /// Status for a failed token registration or fetch. `fallback` is the reason for an error with no better match.
    @_spi(Internal)
    init(failure: Error, fallback: Reason) {
        let error = failure as NSError
        self = .noToken(reason: Self.reason(for: error, fallback: fallback), detail: "\(error.domain):\(error.code)")
    }

    private static func reason(for error: NSError, fallback: Reason) -> Reason {
        switch (error.domain, error.code) {
        case (NSCocoaErrorDomain, 3000):
            return .missingPushEntitlement
        default:
            return fallback
        }
    }
}
