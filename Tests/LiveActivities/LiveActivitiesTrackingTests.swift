#if os(iOS)
import ActivityKit
import CioInternalCommon
import CioLiveActivities_Attributes
import Foundation
import Testing

@testable import CioLiveActivities

@available(iOS 16.2, *)
private struct ServerStartableAttributes: CIOActivityAttribute {
    struct ContentState: Codable, Hashable {}
    var cioInstanceId: String = ""
}

@available(iOS 16.2, *)
private struct OrderAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status = "packing"
    }

    var orderNumber = "42"
}

/// Which activities the SDK follows: those the app handed it through `start` or `adopt`, and those
/// the server started with a `cioInstanceId`. An activity the app started with ActivityKit and never
/// handed over is left alone.
struct LiveActivitiesTrackingTests {
    private final class CapturedSinks: @unchecked Sendable {
        var sinks: LiveActivityObservationSinks?
    }

    private struct App {
        let sdk: FakeLiveActivitiesSDK
        let sinks: LiveActivityObservationSinks
        let module: LiveActivitiesModuleImplementation

        var starts: [[String: Any]] {
            sdk.tracked.events
                .filter { $0.properties[LiveActivityContract.Key.eventType] as? String == LiveActivityContract.EventType.start }
                .map(\.properties)
        }

        /// What the observer does when it first sees an activity.
        @discardableResult
        func observe(_ activityId: String, attributesInstanceId: String? = nil) -> String? {
            sinks.trackedInstanceId(activityId, attributesInstanceId)
        }

        /// What `adopt` does with the activity it is handed.
        @available(iOS 16.2, *)
        func adopt<Attributes: ActivityAttributes>(
            _ activityId: String,
            _ attributes: Attributes,
            _ contentState: Attributes.ContentState
        ) -> String {
            module.track(activityId: activityId, attributes: attributes, contentState: contentState, notificationType: "io.test.order")
        }
    }

    /// A module over `store`.
    private func launch(identified: Bool = true, store: FakeTokenStore) -> App {
        let captured = CapturedSinks()
        var config = LiveActivityConfig()
        config.registrations = [
            ActivityTypeRegistration(
                activityIdentifier: "io.test.order",
                attributesTypeName: "OrderAttributes",
                startObserving: { sinks in
                    captured.sinks = sinks
                    return Task {}
                },
                endAllActivities: { _ in }
            )
        ]
        let sdk = FakeLiveActivitiesSDK(isUserIdentified: identified)
        let module = LiveActivitiesModuleImplementation(config: config, sdk: sdk, tokenStorage: store)
        module.performInitialization()
        return App(sdk: sdk, sinks: captured.sinks!, module: module)
    }

    @Test func observe_givenActivityTheAppNeverHandedOver_expectLeftAlone() {
        let store = FakeTokenStore()
        let app = launch(store: store)

        #expect(app.observe("activitykit-1") == nil)
        #expect(app.observe("activitykit-2", attributesInstanceId: "") == nil)
        #expect(store.instanceId(forActivityId: "activitykit-1") == nil)
        #expect(store.instanceId(forActivityId: "activitykit-2") == nil)
        #expect(app.starts.isEmpty)
    }

    @Test func observe_givenServerStartedActivity_expectServerIdAndNoStart() {
        let app = launch(store: FakeTokenStore())

        #expect(app.observe("activitykit-1", attributesInstanceId: "server-id") == "server-id")
        #expect(app.starts.isEmpty)
    }

    @Test func adopt_givenActivityWithoutServerId_expectStartReportedOnce() throws {
        guard #available(iOS 16.2, *) else { return }
        let app = launch(store: FakeTokenStore())

        let instanceId = app.adopt("activitykit-1", OrderAttributes(), .init())

        #expect(app.adopt("activitykit-1", OrderAttributes(), .init()) == instanceId)
        #expect(app.observe("activitykit-1") == instanceId)
        #expect(app.starts.count == 1)
        let start = try #require(app.starts.first)
        #expect(start[LiveActivityContract.Key.cioInstanceId] as? String == instanceId)
        #expect(start[LiveActivityContract.Key.notificationType] as? String == "io.test.order")
        #expect((start[LiveActivityContract.Key.attributes] as? [String: String]) == ["orderNumber": "42"])
        #expect((start[LiveActivityContract.Key.contentState] as? [String: String]) == ["status": "packing"])
    }

    @Test func adopt_givenConcurrentCallsForOneActivity_expectOneIdAndOneStart() {
        guard #available(iOS 16.2, *) else { return }
        let app = launch(store: FakeTokenStore())
        let ids = Synchronized<Set<String>>([])

        DispatchQueue.concurrentPerform(iterations: 50) { _ in
            let id = app.adopt("activitykit-1", OrderAttributes(), .init())
            ids.mutating { $0.insert(id) }
        }

        #expect(ids.wrappedValue.count == 1)
        #expect(app.starts.count == 1)
    }

    @Test func adopt_givenAnonymousUser_expectFollowedWithoutStart() {
        guard #available(iOS 16.2, *) else { return }
        let app = launch(identified: false, store: FakeTokenStore())

        let instanceId = app.adopt("activitykit-1", OrderAttributes(), .init())

        #expect(app.observe("activitykit-1") == instanceId)
        #expect(app.starts.isEmpty)
    }

    /// `adopt` can see a server-started activity before the observer does. It must take the id the
    /// server stamped into the attributes, or the server's updates target an id the device never
    /// reports.
    @Test func adopt_givenServerStartedActivity_expectServerIdAndNoStart() {
        guard #available(iOS 16.2, *) else { return }
        let app = launch(store: FakeTokenStore())

        #expect(app.adopt("activitykit-1", ServerStartableAttributes(cioInstanceId: "server-id"), .init()) == "server-id")
        #expect(app.observe("activitykit-1", attributesInstanceId: "server-id") == "server-id")
        #expect(app.starts.isEmpty)
    }
}
#endif
