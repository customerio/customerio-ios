@_spi(Internal) import CioInternalCommon
import Foundation

/// What the runner can feed the SDK: the OS starting the app, a public SDK call, an OS callback through
/// the entry point the OS or the app delegate uses, or an OS fact the SDK reads through a seam the
/// tests mock. Nothing here reaches into the SDK.
enum Input: Equatable {
    /// The OS launches the app process: session 1 is a fresh install, a later one relaunches over the
    /// same disk.
    case processStart(session: Int)
    /// `CustomerIO.initialize` with the suite's fixed config.
    case initialize
    case identify(userId: String)
    case track(name: String)
    case screen(title: String)
    /// `setProfileAttributes` with this many attributes; their values aren't graded.
    case setProfileAttributes(count: Int)
    /// `setDeviceAttributes` with this many attributes; their values aren't graded.
    case setDeviceAttributes(count: Int)
    case clearIdentify
    case registerDeviceToken(String)
    case deleteDeviceToken
    case trackMetric(deliveryId: String, metric: Metric, token: String)
    /// Reads the synchronous identity getters on the caller's thread: one `sdk.identity` record.
    case readIdentity
    /// The OS's answer to "are notifications allowed", from now on.
    case pushPermission(granted: Bool)
    /// The OS gives the app its APNs token, which the app delegate hands to the push module.
    case pushToken(Data)
    /// A Customer.io push arrives, and the notification service extension's call runs.
    case pushDelivered(deliveryId: String, token: String)
    /// A Customer.io silent push arrives, and the app hands it to `handleBackgroundPush`, as its delegate's
    /// `didReceiveRemoteNotification` does.
    case silentPush(deliveryId: String, token: String)
    /// The user taps a Customer.io push, and the OS calls the notification center's delegate.
    case pushOpened(deliveryId: String, token: String)
    /// The user leaves the app: UIKit posts that it resigns active and enters the background.
    case appBackgrounded
    /// The user returns to the app: UIKit posts that it enters the foreground and becomes active.
    case appForegrounded
}
