import CioInternalCommon
import Foundation

/// Thread-safe holder for the two values that gate Live Activity reporting: the currently
/// identified user id (`nil` while anonymous or logged out) and the APNs device token.
///
/// Shared by `LiveActivityRegistrar` (which decides when to register) and `LiveActivityReporter`
/// (which gates every event on it), so both read a single source of truth without a dependency cycle.
final class LiveActivityIdentity: @unchecked Sendable {
    private let _userId = Synchronized<String?>(nil)
    private let _tokenDeleted = Synchronized(false)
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

    /// The one token every Live Activity registration and event uses: whatever DataPipeline stored last.
    /// Reading it on each use keeps an older token from winning when events arrive late or out of order.
    /// A deleted token stays stored for later identifications, so a delete hides it until a token is
    /// registered again.
    var deviceToken: String? {
        _tokenDeleted.wrappedValue ? nil : storedDeviceToken()
    }

    /// Applies a `RegisterDeviceTokenEvent`. Its token isn't read: the stored token is current by the time
    /// DataPipeline announces it. The event only ends a delete.
    func deviceTokenRegistered() {
        _tokenDeleted.wrappedValue = false
    }

    func deleteDeviceToken() {
        _tokenDeleted.wrappedValue = true
    }
}
