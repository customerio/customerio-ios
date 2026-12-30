#if os(iOS)
import ActivityKit
import CioLiveActivities_Attributes
import Foundation
import Testing

@testable import CioLiveActivities

@available(iOS 16.2, *)
private struct OrderAttributes: CIOActivityAttribute {
    struct ContentState: Codable, Hashable, CIOMetadataCarrying {
        var cioMetadata: CIOLiveActivityMetadata? = .init(deliveryId: "delivery-1", deliveryToken: "token")
    }

    var cioInstanceId: String = ""
}

struct LiveActivityObserverTests {
    /// What the observer passed on, as "<signal> <instance id>".
    private final class Reported: @unchecked Sendable {
        private let lock = NSLock()
        private var _all: [String] = []
        var all: [String] { lock.withLock { _all } }
        func add(_ signal: String, _ instanceId: String) {
            lock.withLock { _all.append("\(signal) \(instanceId)") }
        }
    }

    private let store = FakeTokenStore()
    private let reported = Reported()

    /// Sends one activity's token, content and dismissal through the observer. `Attributes` is known only
    /// as `ActivityAttributes` here, as in an app that registers its types through a generic helper.
    @available(iOS 16.2, *)
    private func observe<Attributes: ActivityAttributes>(
        _ attributes: Attributes,
        _ state: Attributes.ContentState,
        afterToken: () -> Void = {}
    ) throws {
        let identity = LiveActivityIdentity(storedDeviceToken: { "dev" })
        identity.userId = "user-1"
        let reporter = LiveActivityReporter(
            track: { [reported] _, props in reported.add("token", props[LiveActivityContract.Key.cioInstanceId] as? String ?? "") },
            isUserIdentified: { true },
            deviceToken: { "dev" },
            logger: NoopLogger()
        )
        var sinks: LiveActivityObservationSinks?
        let observer = LiveActivityObserver(
            registrations: [
                ActivityTypeRegistration(
                    activityIdentifier: "io.test.order",
                    attributesTypeName: "OrderAttributes",
                    startObserving: { sinks = $0
                        return Task {}
                    },
                    endAllActivities: { _ in }
                )
            ],
            registrar: LiveActivityRegistrar(identity: identity, store: store, reporter: reporter),
            localEndTracker: LiveActivityLocalEndTracker(),
            store: store,
            onUserDismissed: { [reported] _, instanceId in reported.add("end", instanceId) },
            onContentMetadata: { [reported] _, instanceId, _ in reported.add("delivered", instanceId) },
            onActivityEnded: { _ in }
        )
        observer.start()

        let signals = try LiveActivitySignals(activityId: "a1", attributes: attributes, sinks: #require(sinks))
        signals.handleToken(Data([0xAA]))
        afterToken()
        signals.handleContent(state)
        signals.handleFirstTerminal(isDismissed: true)
    }

    @Test func serverStartedActivity_registeredThroughGenericHelper_isReportedUnderServerId() throws {
        guard #available(iOS 16.2, *) else { return }

        try observe(OrderAttributes(cioInstanceId: "server-id"), .init())

        #expect(reported.all == ["token server-id", "delivered server-id", "end server-id"])
    }

    @Test func appCreatedActivity_neverHandedOver_isNotReported() throws {
        guard #available(iOS 16.2, *) else { return }

        try observe(OrderAttributes(), .init())

        #expect(reported.all.isEmpty)
    }

    /// The observer sees an activity before the app adopts it, and must not settle on ignoring it.
    @Test func appCreatedActivity_adoptedAfterItWasObserved_isReportedFromThenOn() throws {
        guard #available(iOS 16.2, *) else { return }

        try observe(OrderAttributes(), .init(), afterToken: {
            _ = store.resolveInstanceId(forActivityId: "a1") { "adopted-id" }
        })

        #expect(reported.all == ["delivered adopted-id", "end adopted-id"])
    }
}
#endif
