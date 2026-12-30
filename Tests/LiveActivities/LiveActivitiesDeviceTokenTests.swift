import CioInternalCommon
import Foundation
import Testing

@testable import CioLiveActivities

/// MBL-3032: the device id on a Live Activity registration comes from one token, resolved by the identity.
/// The event bus delivers `RegisterDeviceTokenEvent` asynchronously and not always in order, so the identity
/// combines the event-fed copy with the token DataPipeline has stored.
struct LiveActivitiesDeviceTokenTests {
    /// The module's wiring: the identity reads the stored token, the observers feed it, and the registrar
    /// reports through the reporter. `stored` stands in for `CustomerIO.shared.registeredDeviceToken`.
    private final class Wiring: @unchecked Sendable {
        let capture = TrackCapture()
        let store = FakeTokenStore()
        private let lock = NSLock()
        private var _stored: String?
        var stored: String? {
            get { lock.withLock { _stored } }
            set { lock.withLock { _stored = newValue } }
        }

        private(set) lazy var identity = LiveActivityIdentity(storedDeviceToken: { [unowned self] in stored })
        private(set) lazy var registrar = LiveActivityRegistrar(
            identity: identity,
            store: store,
            reporter: LiveActivityReporter(
                track: { [capture] name, props in capture.record(name, props) },
                isUserIdentified: { true },
                deviceToken: { [identity] in identity.deviceToken },
                logger: NoopLogger()
            )
        )

        init() {
            identity.userId = "user"
        }

        /// What the module's RegisterDeviceTokenEvent observer does.
        func deliver(_ event: RegisterDeviceTokenEvent) {
            identity.deviceTokenRegistered()
            registrar.reevaluate()
        }

        func register() {
            registrar.handlePushToStartToken(notificationType: "t", attributesType: "T", token: Data([0x01]))
        }

        var deviceIds: [String] {
            (0 ..< capture.count).compactMap { capture.string($0, LiveActivityContract.Key.deviceId) }
        }
    }

    private func directEvent(_ token: String) -> RegisterDeviceTokenEvent {
        RegisterDeviceTokenEvent(token: token, params: RegisterDeviceTokenEvent.storedByDataPipeline)
    }

    @Test func firstRegistration_usesStoredTokenBeforeEventIsDelivered() {
        let wiring = Wiring()
        wiring.stored = "token-a" // registerDeviceToken returned; its event is still on the bus

        wiring.register()

        #expect(wiring.deviceIds == ["token-a"])
        #expect(wiring.store.signatures["t"] == "token-a|01|user")
    }

    @Test func pushModuleRotation_payloadAndSignatureUseTheSameToken() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.deliver(directEvent("token-a"))
        wiring.register()

        // The push module posts token-b and Live Activities gets it before DataPipeline has stored it.
        wiring.deliver(RegisterDeviceTokenEvent(token: "token-b"))
        wiring.stored = "token-b"
        wiring.registrar.reevaluate()

        #expect(wiring.deviceIds == ["token-a", "token-b"])
        #expect(wiring.store.signatures["t"] == "token-b|01|user")
    }

    @Test func directRotation_activityStartedBeforeAnnouncementIsHandled_usesTheNewStoredToken() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.deliver(directEvent("token-a"))

        wiring.stored = "token-b" // rotated directly; the announcement for token-b is still on the bus
        wiring.register()

        #expect(wiring.deviceIds == ["token-b"])
        #expect(wiring.store.signatures["t"] == "token-b|01|user")
    }

    @Test func lateEventForOlderToken_doesNotReplaceNewerStoredToken() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.stored = "token-b" // registered again before the first event is delivered
        wiring.deliver(directEvent("token-b"))
        wiring.deliver(directEvent("token-a")) // the older event arrives last

        #expect(wiring.identity.deviceToken == "token-b")
    }

    @Test func lateDirectEventOverwritesPushModuleToken_untilDataPipelineAnnouncesItsStoredToken() {
        let wiring = Wiring()
        wiring.stored = "token-b" // registered directly; its event is still on the bus
        wiring.deliver(RegisterDeviceTokenEvent(token: "token-c")) // push module token, not stored yet
        wiring.deliver(directEvent("token-b")) // the late event resolves to the stale stored token

        wiring.stored = "token-c" // DataPipeline stores the push module token, then announces it
        wiring.deliver(directEvent("token-c"))

        #expect(wiring.identity.deviceToken == "token-c")
        #expect(wiring.store.signatures["t"] == nil || wiring.store.signatures["t"] == "token-c|01|user")
    }

    @Test func deletedToken_isNotUsedWhileItStaysStored() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.deliver(directEvent("token-a"))

        wiring.identity.deleteDeviceToken() // DeleteDeviceTokenEvent: the token stays stored for later identifications
        wiring.register()

        #expect(wiring.identity.deviceToken == nil)
        #expect(wiring.deviceIds.isEmpty)
    }

    @Test func deletedToken_isUsedAgainOnceRegistered() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.identity.deleteDeviceToken()

        wiring.stored = "token-b"
        wiring.deliver(directEvent("token-b"))

        #expect(wiring.identity.deviceToken == "token-b")
    }

    @Test func noStoredToken_hasNoDeviceTokenWhateverTheEventCarries() {
        let wiring = Wiring()
        wiring.deliver(RegisterDeviceTokenEvent(token: "token-a"))

        #expect(wiring.identity.deviceToken == nil)
    }

    @Test func concurrentDeleteAndRegister_neverLeaveAClearedFlagWithoutAToken() async {
        // Whichever runs last wins: the stored token is shown again after the register, or hidden after the delete.
        for _ in 0 ..< 200 {
            let wiring = Wiring()
            wiring.stored = "token-a"
            wiring.deliver(directEvent("token-a"))
            await withTaskGroup(of: Void.self) { group in
                group.addTask { wiring.identity.deleteDeviceToken() }
                group.addTask { wiring.identity.deviceTokenRegistered() }
            }
            let token = wiring.identity.deviceToken
            #expect(token == nil || token == "token-a")
        }
    }
}
