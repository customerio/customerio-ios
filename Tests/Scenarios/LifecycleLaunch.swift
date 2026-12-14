@testable import CioAnalytics
@testable import CioDataPipelines
@_spi(Internal) import CioInternalCommon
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
/// Application Foregrounded is the exception: the SDK tracks it itself (`ApplicationForegroundedPlugin`,
/// with Segment's turned off), so it passes the seam and the hand-off log records it.
enum LifecycleLaunch {
    static func finish(capture: HandOffCapture) {
        let analytics = DataPipeline.shared.analytics
        let lifecycle = LifecycleEventCapture(capture: capture)
        analytics.add(plugin: lifecycle)
        LifecycleEventCapture.recordAtIssue(lifecycle, in: analytics)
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
/// events the SDK hands over. It records each one when Segment's plugin tracks it, the moment the
/// SDK's own hand-offs are logged at, so the two keep the order they were made in.
final class LifecycleEventCapture: EventPlugin {
    let type = PluginType.before
    weak var analytics: Analytics?

    /// Segment's startup queue (the first `before` plugin, added when `Analytics` is built) holds every
    /// event until Segment is running and then processes it again from the top. Behind it, this plugin
    /// would record Segment's launch events only on their second pass, after hand-offs the SDK made
    /// later (its Application Foregrounded among them). Only this plugin moves ahead of the queue: it
    /// records each event on its first pass and skips the second (same message id), while the SDK's own
    /// `before` plugins stay behind the queue and see each event once, as on a device.
    static func recordAtIssue(_ capture: LifecycleEventCapture, in analytics: Analytics) {
        guard let before = analytics.timeline.plugins[.before] else { return }
        // Segment keeps the array's storage private, so the rest are taken out and added back in order
        let behind = before.plugins.filter { $0 !== capture }
        behind.forEach { before.remove(plugin: $0) }
        behind.forEach { before.add(plugin: $0) }
    }

    private let recorded = Synchronized(Set<String>())

    private static let names: Set<String> = [
        "Application Installed", "Application Updated", "Application Opened", "Application Backgrounded"
    ]

    private let capture: HandOffCapture

    init(capture: HandOffCapture) {
        self.capture = capture
    }

    func track(event: TrackEvent) -> TrackEvent? {
        guard Self.names.contains(event.event) else { return event }
        if let messageId = event.messageId {
            guard recorded.mutating({ $0.insert(messageId).inserted }) else { return event }
        }
        var fields = ["sdk": String(DataPipelineLogTail.instance), "event": event.event]
        fields["user"] = event.userId
        fields["anon"] = event.anonymousId
        capture.output("segment.track", fields)
        return event
    }
}
