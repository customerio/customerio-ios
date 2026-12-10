import CioInternalCommon
import Foundation

/// Thread-safe holder for the two values that gate Live Activity reporting: the currently
/// identified user id (`nil` while anonymous or logged out) and the latest APNs device token.
///
/// Shared by `LiveActivityRegistrar` (which decides when to register) and `LiveActivityReporter`
/// (which gates every event on it), so both read a single source of truth without a dependency cycle.
final class LiveActivityIdentity: @unchecked Sendable {
    private let _userId = Synchronized<String?>(nil)
    private let _deviceToken = Synchronized<String?>(nil)
    private let _deviceTokenDeleted = Synchronized<Bool>(false)

    var userId: String? {
        get { _userId.wrappedValue }
        set { _userId.wrappedValue = newValue }
    }

    var deviceToken: String? {
        get { _deviceToken.wrappedValue }
        set { _deviceToken.wrappedValue = newValue }
    }

    /// Applies a `RegisterDeviceTokenEvent`. Events arrive asynchronously and not always in order. One that
    /// DataPipeline posted for a token it already stored resolves to the stored token, so a late event for an
    /// older token can't replace a newer one.
    func registerDeviceToken(from event: RegisterDeviceTokenEvent, storedToken: String?) {
        deviceToken = event.isStoredByDataPipeline ? (storedToken ?? event.token) : event.token
        _deviceTokenDeleted.wrappedValue = false
    }

    func deleteDeviceToken() {
        deviceToken = nil
        _deviceTokenDeleted.wrappedValue = true
    }

    /// The token to report with. DataPipeline stores a token before `registerDeviceToken` returns, while this
    /// copy follows the event bus, so the stored token is current right after a registration or a rotation. A
    /// deleted token stays stored for later identifications, so a delete wins until a token is registered again.
    func reportingDeviceToken(storedToken: String?) -> String? {
        if _deviceTokenDeleted.wrappedValue { return nil }
        return storedToken ?? deviceToken
    }
}
