@testable import CioAnalytics
@testable import CioDataPipelines
import Foundation
import SharedTests
import UIKit
import XCTest

/// Application lifecycle events on each launch path, tracked by Segment's lifecycle plugin and
/// `ApplicationForegroundedPlugin` together. Late initialization while the app is active is covered in
/// `MissedLaunchLifecycleReplayTest`.
///
/// Each app callback below reaches the lifecycle plugins the way Segment's lifecycle monitor passes on the matching
/// UIKit notification.
class ApplicationForegroundedPluginTest: UnitTest {
    // Segment's lifecycle plugin stores the app version and build here when the app launches
    private static let storedVersionKeys = ["SEGVersionKey", "SEGBuildKeyV2"]

    private var storedVersionValues: [String: Any] = [:]
    private var outputReader: OutputReaderPlugin!
    private var scheduledOnMainQueue: [() -> Void] = []

    private enum AppCallback {
        case didFinishLaunching
        case willEnterForeground
        case didBecomeActive
        case willResignActive
        case didEnterBackground
    }

    override func setUp() {
        super.setUp()

        storedVersionValues = Self.storedVersionKeys.reduce(into: [:]) { values, key in
            values[key] = UserDefaults.standard.object(forKey: key)
        }
        // A first launch, so Application Installed is tracked
        Self.storedVersionKeys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        addOutputReader()
    }

    override func tearDown() {
        // Restores what was stored before, so later tests in this process don't see a build written by these tests
        Self.storedVersionKeys.forEach { key in
            UserDefaults.standard.set(storedVersionValues[key], forKey: key)
        }

        super.tearDown()
    }

    private func addOutputReader() {
        outputReader = OutputReaderPlugin()
        analytics.add(plugin: outputReader)
    }

    private func app(_ callbacks: AppCallback...) {
        for callback in callbacks {
            analytics.apply { plugin in
                guard let plugin = plugin as? iOSLifecycle else { return }
                switch callback {
                case .didFinishLaunching: plugin.application(nil, didFinishLaunchingWithOptions: nil)
                case .willEnterForeground: plugin.applicationWillEnterForeground(application: nil)
                case .didBecomeActive: plugin.applicationDidBecomeActive(application: nil)
                case .willResignActive: plugin.applicationWillResignActive(application: nil)
                case .didEnterBackground: plugin.applicationDidEnterBackground(application: nil)
                }
            }
        }
    }

    /// Lifecycle events tracked since the last call.
    private func takeLifecycleEvents() -> [TrackEvent] {
        let events = outputReader.events
            .compactMap { $0 as? TrackEvent }
            .filter { $0.event.hasPrefix("Application ") }
        outputReader.events.removeAll()
        return events
    }

    private func takeLifecycleEventNames() -> [String] {
        takeLifecycleEvents().map(\.event)
    }

    private func createReplay(state: UIApplication.State) -> MissedLaunchLifecycleReplay {
        MissedLaunchLifecycleReplay(
            analytics: analytics,
            notificationCenter: NotificationCenter(),
            applicationState: { state },
            runOnMainQueue: { [weak self] block in self?.scheduledOnMainQueue.append(block) }
        )
    }

    private func runScheduledOnMainQueue() {
        let blocks = scheduledOnMainQueue
        scheduledOnMainQueue.removeAll()
        blocks.forEach { $0() }
    }

    private func property(_ key: String, of event: TrackEvent?) -> Any? {
        event?.properties?.dictionaryValue?[key]
    }

    // MARK: - SDK initialized at launch

    func test_launch_whenAppOpensInForeground_thenTracksForegroundedOnBecomingActive() {
        app(.didFinishLaunching)
        let events = takeLifecycleEvents()
        XCTAssertEqual(events.map(\.event), ["Application Installed", "Application Opened"])
        XCTAssertEqual(property("from_background", of: events.last) as? Bool, false)

        app(.didBecomeActive)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Foregrounded"])
    }

    // UIKit passes the launch URL as an NSURL, which Application Opened leaves out, as it did before analytics 1.10
    func test_launch_whenOpenedFromURL_thenOpenedLeavesURLEmpty() {
        let launchOptions: [UIApplication.LaunchOptionsKey: Any] = [
            .url: NSURL(string: "myapp://reset-password?token=secret")!,
            .sourceApplication: "com.example.mail"
        ]
        analytics.apply { plugin in
            (plugin as? iOSLifecycle)?.application(nil, didFinishLaunchingWithOptions: launchOptions)
        }

        let opened = takeLifecycleEvents().last
        XCTAssertEqual(opened?.event, "Application Opened")
        XCTAssertEqual(property("url", of: opened) as? String, "")
        XCTAssertEqual(property("referring_application", of: opened) as? String, "com.example.mail")
    }

    // Control Center, notification center and system alerts make the app inactive without leaving the foreground
    func test_becomeActive_whenAppStayedInForeground_thenTracksNothing() {
        app(.didFinishLaunching, .didBecomeActive)
        _ = takeLifecycleEvents()

        app(.willResignActive, .didBecomeActive)
        app(.willResignActive, .didBecomeActive)

        XCTAssertEqual(takeLifecycleEventNames(), [])
    }

    func test_returnFromBackground_thenTracksForegroundedOncePerReturnOnBecomingActive() {
        app(.didFinishLaunching, .didBecomeActive)
        _ = takeLifecycleEvents()

        for _ in 1 ... 2 {
            app(.willResignActive, .didEnterBackground)
            XCTAssertEqual(takeLifecycleEventNames(), ["Application Backgrounded"])

            app(.willEnterForeground)
            let events = takeLifecycleEvents()
            XCTAssertEqual(events.map(\.event), ["Application Opened"])
            XCTAssertEqual(property("from_background", of: events.first) as? Bool, true)

            app(.didBecomeActive)
            XCTAssertEqual(takeLifecycleEventNames(), ["Application Foregrounded"])
        }
    }

    // MARK: - App launched into the background, such as for a silent push or background fetch

    func test_launchIntoBackground_thenTracksForegroundedOnlyWhenAppBecomesActive() {
        app(.didFinishLaunching)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Installed", "Application Opened"])

        app(.willEnterForeground)
        XCTAssertEqual(takeLifecycleEventNames(), [])

        app(.didBecomeActive)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Foregrounded"])
    }

    func test_launchIntoBackground_whenBackgroundCallbackArrivesBeforeOpening_thenTracksForegroundedOnce() {
        app(.didFinishLaunching, .didEnterBackground)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Installed", "Application Opened", "Application Backgrounded"])

        app(.willEnterForeground)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Opened"])

        app(.didBecomeActive)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Foregrounded"])
    }

    // MARK: - SDK initialized after launch, as React Native and Flutter apps do

    func test_lateInit_whenAppActive_thenLaterCallbacksTrackAsAfterANormalLaunch() {
        createReplay(state: .active).start()
        runScheduledOnMainQueue()
        _ = takeLifecycleEvents()

        app(.willResignActive, .didBecomeActive)
        XCTAssertEqual(takeLifecycleEventNames(), [])

        app(.willResignActive, .didEnterBackground, .willEnterForeground, .didBecomeActive)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Backgrounded", "Application Opened", "Application Foregrounded"])
    }

    func test_lateInit_whenLaunchMissedBeforeAppBecameActive_thenTracksForegroundedWhenActive() {
        createReplay(state: .inactive).start()
        runScheduledOnMainQueue()
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Installed", "Application Opened"])

        app(.didBecomeActive)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Foregrounded"])
    }

    func test_lateInit_whenAppInBackground_thenTracksForegroundedWhenActive() {
        createReplay(state: .background).start()
        runScheduledOnMainQueue()
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Installed", "Application Opened"])

        app(.willEnterForeground)
        XCTAssertEqual(takeLifecycleEventNames(), [])

        app(.didBecomeActive)
        XCTAssertEqual(takeLifecycleEventNames(), ["Application Foregrounded"])
    }

    // MARK: - Lifecycle events turned off

    func test_givenLifecycleEventsOff_expectNoLifecycleEventsOnAnyPath() {
        setUp(modifySdkConfig: { $0.trackApplicationLifecycleEvents(false) })
        addOutputReader()

        app(.didFinishLaunching, .didBecomeActive)
        app(.willResignActive, .didBecomeActive)
        app(.willResignActive, .didEnterBackground, .willEnterForeground, .didBecomeActive)
        createReplay(state: .active).start()
        runScheduledOnMainQueue()

        XCTAssertEqual(takeLifecycleEventNames(), [])
    }
}
