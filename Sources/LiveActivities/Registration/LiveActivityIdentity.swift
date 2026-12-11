import CioInternalCommon
import Foundation

/// Thread-safe holder for the two values that gate Live Activity reporting: the currently
/// identified user id (`nil` while anonymous or logged out) and the APNs device token.
///
/// Shared by `LiveActivityRegistrar` (which decides when to register) and `LiveActivityReporter`
/// (which gates every event on it), so both read a single source of truth without a dependency cycle.
final class LiveActivityIdentity: @unchecked Sendable {
    /// The token as the event bus delivered it, and whether a `DeleteDeviceTokenEvent` came after it. They
    /// change together, so they share one lock.
    private struct DeviceTokenState {
        var cached: String?
        var deleted = false
    }

    private let _userId = Synchronized<String?>(nil)
    private let tokenState = Synchronized(DeviceTokenState())
    private let storedDeviceToken: () -> String?

    /// - Parameter storedDeviceToken: reads the token DataPipeline has stored. It is current as soon as
    ///   `registerDeviceToken` returns, while the event bus delivers the matching event later.
    init(storedDeviceToken: @escaping () -> String? = { nil }) {
        self.storedDeviceToken = storedDeviceToken
    }

    var userId: String? {
        get { _userId.wrappedValue }
        set { _userId.wrappedValue = newValue }
    }

    /// The one token every Live Activity registration and event uses. The event-fed copy wins, because the
    /// registrar re-evaluates on each event, so a rotation is picked up with its signature. The stored token
    /// covers the first registration, before its event is delivered. A deleted token stays stored for later
    /// identifications, so a delete hides it until a token is registered again.
    var deviceToken: String? {
        get {
            let stored = storedDeviceToken()
            return tokenState.using { $0.deleted ? nil : ($0.cached ?? stored) }
        }
        set { tokenState.wrappedValue = DeviceTokenState(cached: newValue, deleted: false) }
    }

    /// Applies a `RegisterDeviceTokenEvent`. Events arrive asynchronously and not always in order. One that
    /// DataPipeline posted for a token it already stored resolves to the stored token, so a late event for an
    /// older token can't replace a newer one.
    func registerDeviceToken(from event: RegisterDeviceTokenEvent) {
        let token = event.isStoredByDataPipeline ? (storedDeviceToken() ?? event.token) : event.token
        deviceToken = token
    }

    func deleteDeviceToken() {
        tokenState.wrappedValue = DeviceTokenState(cached: nil, deleted: true)
    }
}
