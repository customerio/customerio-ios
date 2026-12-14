import Foundation

/// Result of the app's latest push registration: did the app get a push token and hand it to Customer.io.
/// Plain codes, never a token or OS error text, the same as on Android, so a non-SDK integration can send the same values.
public enum PushSetupStatus: Equatable {
    /// The app got a push token and passed it to the SDK.
    case ok
    /// The app has no push token.
    /// `detail` is the platform error's domain and code, e.g. `NSCocoaErrorDomain:3000`, or empty without an error.
    /// Firebase errors add the server's error code or HTTP status, e.g. `com.google.fcm:0:AUTHENTICATION_FAILED`.
    case noToken(reason: Reason, detail: String)

    /// Why the app has no push token.
    public enum Reason: String, CaseIterable {
        /// The app has no `aps-environment` entitlement.
        case missingPushEntitlement = "missing_push_entitlement"
        /// Registering for remote notifications failed for another reason.
        case apnsRegistrationFailed = "apns_registration_failed"
        /// Firebase was asked for a token before the app had an APNs token.
        case apnsTokenMissing = "apns_token_missing"
        /// Firebase isn't set up in the app. Sent by Android only.
        case firebaseNotConfigured = "firebase_not_configured"
        /// Firebase rejected the app's API key, project or app ID.
        case firebaseBadConfig = "firebase_bad_config"
        /// Firebase rejected the app's credentials.
        case fcmAuthFailed = "fcm_auth_failed"
        /// Google Play Services is missing. Sent by Android only.
        case playServicesUnavailable = "play_services_unavailable"
        /// No network, or Firebase was down, through every retry.
        case serviceUnavailable = "service_unavailable"
        /// Any other failure; `detail` has the error.
        case tokenFetchFailed = "token_fetch_failed"
    }

    init?(status: String?, reason: String?, detail: String?) {
        switch status {
        case Self.okStatus:
            self = .ok
        case Self.noTokenStatus:
            self = .noToken(reason: reason.flatMap(Reason.init(rawValue:)) ?? .tokenFetchFailed, detail: detail ?? "")
        default:
            return nil
        }
    }

    /// Reads the form saved by `stored`.
    init?(stored: String) {
        guard let data = stored.data(using: .utf8),
              let values = try? JSONDecoder().decode([String: String].self, from: data)
        else { return nil }

        self.init(status: values["status"], reason: values["reason"], detail: values["detail"])
    }

    /// The status as one string, for saving.
    var stored: String? {
        let values = ["status": status, "reason": reason, "detail": detail]
        return (try? JSONEncoder().encode(values)).flatMap { String(data: $0, encoding: .utf8) }
    }

    private static let okStatus = "ok"
    private static let noTokenStatus = "no_token"

    /// Sent as the `cio_push_setup_status` attribute.
    public var status: String {
        switch self {
        case .ok: return Self.okStatus
        case .noToken: return Self.noTokenStatus
        }
    }

    /// Sent as the `cio_push_setup_reason` attribute. Empty when the app has a token.
    public var reason: String {
        switch self {
        case .ok: return ""
        case .noToken(let reason, _): return reason.rawValue
        }
    }

    /// Sent as the `cio_push_setup_detail` attribute. Empty when the app has a token.
    public var detail: String {
        switch self {
        case .ok: return ""
        case .noToken(_, let detail): return detail
        }
    }
}
