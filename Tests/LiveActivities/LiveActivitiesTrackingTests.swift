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

/// Stands in for an ActivityKit `Activity`, which a package test can't create.
private struct FakeActivity: Identifiable, Sendable {
    let id: String
    var serverInstanceId: String?
}

/// Which activities the SDK follows: those the app handed it through `start` or `adopt`, and those
/// the server started with a `cioInstanceId`. An activity the app started with ActivityKit and never
/// handed over is left alone.
struct LiveActivitiesTrackingTests {
    private final class App {
        let sdk: FakeLiveActivitiesSDK
        private var module: LiveActivitiesModuleImplementation?
        private var sinks: LiveActivityObservationSinks?

        init(store: FakeTokenStore = FakeTokenStore(), identified: Bool = true) {
            self.sdk = FakeLiveActivitiesSDK(isUserIdentified: identified)
            var config = LiveActivityConfig()
            config.registrations = [
                ActivityTypeRegistration(
                    activityIdentifier: "io.test.order",
                    attributesTypeName: "OrderAttributes",
                    startObserving: { [unowned self] sinks in
                        self.sinks = sinks
                        return Task {}
                    },
                    endAllActivities: { _ in }
                )
            ]
            let module = LiveActivitiesModuleImplementation(config: config, sdk: sdk, tokenStorage: store)
            self.module = module
            module.performInitialization()
        }

        var starts: [[String: Any]] {
            sdk.tracked.events
                .filter { $0.properties[LiveActivityContract.Key.eventType] as? String == LiveActivityContract.EventType.start }
                .map(\.properties)
        }

        /// ActivityKit shows the activity to the SDK.
        func see(_ activity: FakeActivity) {
            sinks?.onCandidate(CandidateActivity(activity: activity))
        }

        @available(iOS 16.2, *)
        func adopt<Attributes: ActivityAttributes>(
            _ activity: FakeActivity,
            _ attributes: Attributes,
            _ contentState: Attributes.ContentState
        ) -> String? {
            module?.handOver(activity, attributes: attributes, contentState: contentState, notificationType: "io.test.order")
        }

        /// Works through everything the SDK was shown or handed and returns the instance ids it followed.
        /// `whenLeftAlone` runs right after the SDK has passed over an activity.
        func followed(whenLeftAlone: (FakeActivity) -> Void = { _ in }) async -> [String] {
            guard let sinks else { return [] }
            see(Self.last)
            let followed = Synchronized<[String]>([])
            await LiveActivityObservation.observeFollowed(
                sinks.candidates,
                trackedInstanceId: { (activity: FakeActivity) in
                    if activity.id == Self.last.id {
                        // Releasing the module ends the stream.
                        module = nil
                        return nil
                    }
                    let instanceId = sinks.trackedInstanceId(activity.id, activity.serverInstanceId)
                    if instanceId == nil { whenLeftAlone(activity) }
                    return instanceId
                },
                observe: { _, instanceId in followed.mutating { $0.append(instanceId) } }
            )
            return followed.wrappedValue
        }

        private static let last = FakeActivity(id: "last")
    }

    // MARK: - Observing

    @Test func observe_givenActivityTheAppNeverHandedOver_expectLeftAlone() async {
        let store = FakeTokenStore()
        let app = App(store: store)

        app.see(FakeActivity(id: "activitykit-1"))
        app.see(FakeActivity(id: "activitykit-2", serverInstanceId: ""))

        #expect(await app.followed().isEmpty)
        #expect(store.instanceId(forActivityId: "activitykit-1") == nil)
        #expect(store.instanceId(forActivityId: "activitykit-2") == nil)
        #expect(app.sdk.tracked.isEmpty)
    }

    @Test func observe_givenServerStartedActivity_expectFollowedUnderServerIdWithoutStart() async {
        let app = App()

        app.see(FakeActivity(id: "activitykit-1", serverInstanceId: "server-id"))

        #expect(await app.followed() == ["server-id"])
        #expect(app.starts.isEmpty)
    }

    /// The observer can see an activity before `adopt` has stored its id. Passing over it then must
    /// not stop it from being followed once it is handed over.
    @Test func observe_givenActivityLeftAloneThenAdopted_expectFollowedOnce() async throws {
        guard #available(iOS 16.2, *) else { return }
        let app = App()
        var adoptedId: String?
        app.see(FakeActivity(id: "activitykit-1"))

        let followed = await app.followed(whenLeftAlone: { activity in
            adoptedId = app.adopt(activity, OrderAttributes(), .init())
            app.see(activity)
        })

        #expect(try followed == [#require(adoptedId)])
        #expect(app.starts.count == 1)
    }

    // MARK: - Adopting

    @Test func adopt_givenActivityWithoutServerId_expectFollowedAndStartReportedOnce() async throws {
        guard #available(iOS 16.2, *) else { return }
        let app = App()
        let activity = FakeActivity(id: "activitykit-1")

        let instanceId = try #require(app.adopt(activity, OrderAttributes(), .init()))

        #expect(app.adopt(activity, OrderAttributes(), .init()) == instanceId)
        #expect(app.starts.count == 1)
        let start = try #require(app.starts.first)
        #expect(start[LiveActivityContract.Key.cioInstanceId] as? String == instanceId)
        #expect(start[LiveActivityContract.Key.notificationType] as? String == "io.test.order")
        #expect((start[LiveActivityContract.Key.attributes] as? [String: String]) == ["orderNumber": "42"])
        #expect((start[LiveActivityContract.Key.contentState] as? [String: String]) == ["status": "packing"])
        #expect(await app.followed() == [instanceId])
    }

    /// Every caller must return with the start already sent, or the `end` of one could get ahead of it.
    @Test func adopt_givenConcurrentCallsForOneActivity_expectOneIdAndStartSentBeforeAnyReturns() {
        guard #available(iOS 16.2, *) else { return }
        let app = App()
        let ids = Synchronized<Set<String?>>([])
        let startsOnReturn = Synchronized<Set<Int>>([])

        DispatchQueue.concurrentPerform(iterations: 50) { _ in
            let id = app.adopt(FakeActivity(id: "activitykit-1"), OrderAttributes(), .init())
            let starts = app.starts.count
            _ = ids.mutating { $0.insert(id) }
            _ = startsOnReturn.mutating { $0.insert(starts) }
        }

        #expect(ids.wrappedValue.count == 1)
        #expect(startsOnReturn.wrappedValue == [1])
    }

    @Test func adopt_givenStartDroppedWhileAnonymous_expectNextAdoptReportsItUnderSameId() {
        guard #available(iOS 16.2, *) else { return }
        let app = App(identified: false)
        let activity = FakeActivity(id: "activitykit-1")

        let instanceId = app.adopt(activity, OrderAttributes(), .init())
        #expect(app.starts.isEmpty)

        app.sdk.isUserIdentified = true
        #expect(app.adopt(activity, OrderAttributes(), .init()) == instanceId)
        #expect(app.starts.map { $0[LiveActivityContract.Key.cioInstanceId] as? String } == [instanceId])
    }

    /// `start` stamps its own id into a `CIOActivityAttribute` type, which looks like a server's id.
    @Test func adopt_givenIdInAttributesButStartDropped_expectStartReported() throws {
        guard #available(iOS 16.2, *) else { return }
        let app = App(identified: false)
        let activity = FakeActivity(id: "activitykit-1")
        let instanceId = try #require(app.adopt(activity, ServerStartableAttributes(), .init()))
        #expect(app.starts.isEmpty)

        app.sdk.isUserIdentified = true
        #expect(app.adopt(activity, ServerStartableAttributes(cioInstanceId: instanceId), .init()) == instanceId)
        #expect(app.starts.count == 1)
    }

    /// Earlier versions stored an id for every activity they observed, without reporting a start.
    @Test func adopt_givenIdStoredByEarlierVersion_expectStartReportedUnderIt() {
        guard #available(iOS 16.2, *) else { return }
        let store = FakeTokenStore()
        _ = store.resolveInstanceId(forActivityId: "activitykit-1") { "stored-id" }
        let app = App(store: store)

        #expect(app.adopt(FakeActivity(id: "activitykit-1"), OrderAttributes(), .init()) == "stored-id")
        #expect(app.starts.count == 1)
    }

    /// `adopt` can see a server-started activity before the observer does. It must take the id the
    /// server stamped into the attributes, or the server's updates target an id the device never
    /// reports.
    @Test func adopt_givenServerStartedActivity_expectFollowedUnderServerIdWithoutStart() async {
        guard #available(iOS 16.2, *) else { return }
        let app = App()
        let activity = FakeActivity(id: "activitykit-1", serverInstanceId: "server-id")

        #expect(app.adopt(activity, ServerStartableAttributes(cioInstanceId: "server-id"), .init()) == "server-id")
        app.see(activity)

        #expect(app.starts.isEmpty)
        #expect(await app.followed() == ["server-id"])
    }
}
#endif
