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

    /// Errors from not reaching the server or a busy server, which a later fetch can fix. Same cases as Android.
    static func isTransientFirebaseError(_ error: Error) -> Bool {
        let error = error as NSError
        switch error.domain {
        case firebaseInstallationsErrorDomain:
            // ServerUnreachable is Installations' own backoff. Other failures come as Unknown, around the network error or HTTP response.
            if error.code == 2 { return true }
            guard error.code == 0 else { return false }
            if let underlyingError = error.userInfo[NSUnderlyingErrorKey] as? Error, MessagingPush.isNetworkError(underlyingError) {
                return true
            }
            return installationsHTTPStatus(of: error).map { $0 == 429 || (500 ... 599).contains($0) } ?? false
        case firebaseMessagingErrorDomain:
            // Timeout, Network, OperationInProgress, or a server error Firebase passes through as code 0
            guard error.code != 0 else {
                return transientFirebaseServerErrors.contains(error.localizedFailureReason ?? "")
                    || fidRegistrationHTTPStatus(of: error).map { $0 == 429 || (500 ... 599).contains($0) } ?? false
            }
            return [3, 4, 5].contains(error.code)
        default:
            return MessagingPush.isNetworkError(error)
        }
    }

    /// The HTTP status of an Installations server error, read from the `HTTPResponse` property of Firebase's error class.
    /// Checked with `responds(to:)` first, so a plain error is never asked for a property it doesn't have.
    fileprivate static func installationsHTTPStatus(of error: NSError) -> Int? {
        let selector = NSSelectorFromString("HTTPResponse")
        guard error.responds(to: selector) else { return nil }

        return (error.perform(selector)?.takeUnretainedValue() as? HTTPURLResponse)?.statusCode
    }

    /// The HTTP status of a failed FID registration, which FCM passes as "Server returned status code <status>: <body>".
    fileprivate static func fidRegistrationHTTPStatus(of error: NSError) -> Int? {
        let prefix = "Server returned status code "
        guard let reason = error.localizedFailureReason, reason.hasPrefix(prefix) else { return nil }

        return Int(reason.dropFirst(prefix.count).prefix(while: \.isNumber))
    }

    fileprivate static let firebaseInstallationsErrorDomain = "com.firebase.installations"
    fileprivate static let firebaseMessagingErrorDomain = "com.google.fcm"
    private static let transientFirebaseServerErrors: Set<String> = ["SERVICE_NOT_AVAILABLE", "INTERNAL_SERVER_ERROR", "InternalServerError", "TIMEOUT"]
}

extension PushSetupStatus {
    /// Status for a failed Firebase fetch. Errors Firebase doesn't own get the shared mapping.
    init(firebaseFailure: Error) {
        let error = firebaseFailure as NSError
        let sharedStatus = PushSetupStatus(failure: error, fallback: .tokenFetchFailed)
        let reason = Self.firebaseReason(for: error) ?? Reason(rawValue: sharedStatus.reason) ?? .tokenFetchFailed
        self = .noToken(reason: reason, detail: Self.firebaseDetail(for: error))
    }

    private static func firebaseReason(for error: NSError) -> Reason? {
        switch (error.domain, error.code) {
        case (MessagingPushFCM.firebaseInstallationsErrorDomain, 0) where MessagingPushFCM.installationsHTTPStatus(of: error).map([400, 403, 404].contains) == true:
            // The server rejected the app's API key, project or app ID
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

    /// `domain:code`, plus the server's error code that FCM passes as the failure reason, as on Android,
    /// or the HTTP status of a failed FID registration or Installations request.
    private static func firebaseDetail(for error: NSError) -> String {
        let detail = "\(error.domain):\(error.code)"
        guard error.code == 0 else { return detail }

        switch error.domain {
        case MessagingPushFCM.firebaseMessagingErrorDomain:
            let suffix = serverErrorCode(of: error) ?? MessagingPushFCM.fidRegistrationHTTPStatus(of: error).map(String.init)
            return suffix.map { "\(detail):\($0)" } ?? detail
        case MessagingPushFCM.firebaseInstallationsErrorDomain:
            return MessagingPushFCM.installationsHTTPStatus(of: error).map { "\(detail):\($0)" } ?? detail
        default:
            return detail
        }
    }

    /// A failure reason that is a server error code, such as `SERVICE_NOT_AVAILABLE`. Free text never leaves the device.
    private static func serverErrorCode(of error: NSError) -> String? {
        guard let reason = error.localizedFailureReason,
              reason == "InternalServerError" || reason.range(of: "^[A-Z][A-Z_]{2,63}$", options: .regularExpression) != nil
        else { return nil }

        return reason
    }
}
