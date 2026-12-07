import SharedTests
import UserNotifications

/// The OS's notification center for the app process. A test process has no app bundle, so
/// `UNUserNotificationCenter.current()` raises there ("bundleProxyForCurrentProcess is nil"). Each
/// app process gets a fresh stand-in center instead (`swizzleNotificationCenter`, the one the push
/// module's unit tests use), which keeps the delegate it is given, as the real one does.
@MainActor
enum ReplayNotificationCenter {
    private static var standingIn = false

    /// A new process: a center with no delegate yet.
    static func startProcess() {
        guard !standingIn else { return }
        UNUserNotificationCenter.swizzleNotificationCenter()
        standingIn = true
    }

    /// The process ended: its center goes with it.
    static func stopProcess() {
        guard standingIn else { return }
        UNUserNotificationCenter.unswizzleNotificationCenter()
        standingIn = false
    }
}
