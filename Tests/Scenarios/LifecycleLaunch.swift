import CioAnalytics
@testable import CioDataPipelines
import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// The OS finishing an app launch, for the scenarios that turn lifecycle events on. Segment's
/// lifecycle plugin tracks Application Installed, Updated and Opened when UIKit posts its launch
/// notifications, which it does once the app's `application(_:didFinishLaunchingWithOptions:)`,
/// where a native app initializes the SDK, has returned. The suite runs without a host app, so
/// nothing posts them unless the runner does, right after `initialize`. The same goes for the user
/// leaving the app and returning to it (`os.app_backgrounded`, `os.app_foregrounded`), which the
/// runner posts in every scenario: with lifecycle events off, Segment's plugin tracks nothing for them.
///
/// Those events come from Segment's plugin, not the SDK, so they never pass the SDK's hand-off
/// seam. `LifecycleEventCapture` records them as outputs with the identity Segment stamped on them.
enum LifecycleLaunch {
    static func finish(capture: HandOffCapture) {
        DataPipeline.shared.analytics.add(plugin: LifecycleEventCapture(capture: capture))
        #if canImport(UIKit)
        NotificationCenter.default.post(name: UIApplication.didFinishLaunchingNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        #endif
    }

    /// The user leaves the app: UIKit's notifications, in the order it posts them.
    static func leave() {
        #if canImport(UIKit)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        #endif
    }

    /// The user returns to the app: UIKit's notifications, in the order it posts them.
    static func returnTo() {
        #if canImport(UIKit)
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        #endif
    }
}

/// Records each lifecycle event Segment's own plugin tracks, as the SDK's hand-off log records the
/// events the SDK hands over.
final class LifecycleEventCapture: EventPlugin {
    let type = PluginType.before
    weak var analytics: Analytics?

    private static let names: Set<String> = [
        "Application Installed", "Application Updated", "Application Opened",
        "Application Backgrounded", "Application Foregrounded"
    ]

    private let capture: HandOffCapture

    init(capture: HandOffCapture) {
        self.capture = capture
    }

    func track(event: TrackEvent) -> TrackEvent? {
        guard Self.names.contains(event.event) else { return event }
        var fields = ["sdk": String(DataPipelineLogTail.instance), "event": event.event]
        fields["user"] = event.userId
        fields["anon"] = event.anonymousId
        capture.output("segment.track", fields)
        return event
    }
}
