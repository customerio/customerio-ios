@_spi(Internal) import CioInternalCommon
@_spi(Internal) import CioMessagingPush
import Foundation

extension MessagingPushFCM {
    /// Reports that the app has no push token because Firebase couldn't fetch one.
    /// `error` is Firebase's error, or nil when it gave no token and no error.
    /// Callers retry a transient error (see `isTransientFirebaseError`) before reporting it.
    func didFailToGetPushToken(error: Error?) {
        MessagingPush.shared.reportPushSetupFailure(error.map(PushSetupStatus.init(firebaseFailure:)) ?? .noToken(reason: .tokenFetchFailed, detail: ""))
    }

    /// Errors from not reaching the server or a busy client, which a later fetch can fix. Same cases as Android.
    /// Firebase passes a network failure through as the URL error, or as Installations' server-unreachable code.
    static func isTransientFirebaseError(_ error: Error) -> Bool {
        let error = error as NSError
        switch error.domain {
        case firebaseInstallationsErrorDomain:
            // ServerUnreachable: network error or backoff
            return error.code == 2
        case firebaseMessagingErrorDomain:
            // Timeout, Network, OperationInProgress, or a server error Firebase passes through as code 0
            return [3, 4, 5].contains(error.code) || (error.code == 0 && transientFirebaseServerErrors.contains(error.localizedFailureReason ?? ""))
        default:
            return MessagingPush.isNetworkError(error)
        }
    }

    fileprivate static let firebaseInstallationsErrorDomain = "com.firebase.installations"
    fileprivate static let firebaseMessagingErrorDomain = "com.google.fcm"
    private static let transientFirebaseServerErrors: Set<String> = ["SERVICE_NOT_AVAILABLE", "INTERNAL_SERVER_ERROR", "InternalServerError", "TIMEOUT"]
}

extension PushSetupStatus {
    /// Status for a failed Firebase fetch. Errors Firebase doesn't own get the shared mapping.
    init(firebaseFailure: Error) {
        let error = firebaseFailure as NSError
        guard let reason = Self.firebaseReason(for: error) else {
            self = PushSetupStatus(failure: error, fallback: .tokenFetchFailed)
            return
        }

        self = .noToken(reason: reason, detail: "\(error.domain):\(error.code)")
    }

    private static func firebaseReason(for error: NSError) -> Reason? {
        switch (error.domain, error.code) {
        case (MessagingPushFCM.firebaseInstallationsErrorDomain, 3):
            // InvalidConfiguration
            return .firebaseBadConfig
        case (MessagingPushFCM.firebaseMessagingErrorDomain, 505):
            // MissingDeviceToken: no APNs token yet
            return .apnsTokenMissing
        case (MessagingPushFCM.firebaseMessagingErrorDomain, 0) where error.localizedFailureReason == "AUTHENTICATION_FAILED":
            // Firebase passes the server's error code as the failure reason
            return .fcmAuthFailed
        case _ where MessagingPushFCM.isTransientFirebaseError(error):
            // Reported only after every retry failed
            return .serviceUnavailable
        default:
            return nil
        }
    }
}
