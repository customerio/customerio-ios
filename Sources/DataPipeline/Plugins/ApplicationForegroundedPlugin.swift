#if os(iOS) || os(tvOS) || os(visionOS) || targetEnvironment(macCatalyst)
import CioAnalytics
import CioInternalCommon
import UIKit

/// Tracks Application Foregrounded each time the app moves to the foreground: the first time it becomes active after
/// launching, and each time it becomes active after entering the background.
///
/// Since analytics 1.9.1 (segmentio/analytics-swift#409), Segment's lifecycle plugin skips it at launch and tracks it
/// on `applicationWillEnterForeground`, so the SDK turns that event off there (`toSegmentConfiguration`) and tracks it
/// here on `applicationDidBecomeActive`, as analytics did before. That matches Customer.io's Android SDK, which tracks
/// it each time the app moves to the foreground, the first open included. Becoming active without leaving the
/// foreground, such as when Control Center or a system alert closes, tracks nothing.
final class ApplicationForegroundedPlugin: Plugin, iOSLifecycle {
    // Lifecycle callbacks reach before plugins first, as they reach Segment's lifecycle plugin
    let type = PluginType.before
    weak var analytics: Analytics?

    // Weak, as the gateway holds `Analytics`, which holds this plugin
    private weak var segment: SegmentGateway?
    // True at launch and after the app enters the background
    private let isMovingToForeground = Synchronized(true)

    init(segment: SegmentGateway) {
        self.segment = segment
    }

    func applicationDidEnterBackground(application: UIApplication?) {
        isMovingToForeground.wrappedValue = true
    }

    // Also reached through `MissedLaunchLifecycleReplay` when the SDK is initialized after the app became active
    func applicationDidBecomeActive(application: UIApplication?) {
        guard isMovingToForeground.atomicSetAndFetch(false) else { return }

        segment?.track(name: "Application Foregrounded")
    }
}
#endif
