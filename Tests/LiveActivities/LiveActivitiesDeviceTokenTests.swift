import CioInternalCommon
import Foundation
import Testing

@testable import CioLiveActivities

/// MBL-3032: the device id on a Live Activity event comes from the token DataPipeline has stored. The
/// module's own copy follows the event bus, which delivers asynchronously and not always in order.
struct LiveActivitiesDeviceTokenTests {
    /// The module's wiring: the reporter reads the stored token through the identity, and the observers
    /// feed the identity. `stored` stands in for `CustomerIO.shared.registeredDeviceToken`.
    private final class Wiring: @unchecked Sendable {
        let identity = LiveActivityIdentity()
        let capture = TrackCapture()
        private let lock = NSLock()
        private var _stored: String?
        var stored: String? {
            get { lock.withLock { _stored } }
            set { lock.withLock { _stored = newValue } }
        }

        init() {
            capture.userId = "user"
        }

        func makeReporter() -> LiveActivityReporter {
            LiveActivityReporter(
                track: { [capture] name, props in capture.record(name, props) },
                isUserIdentified: { true },
                deviceToken: { [identity] in identity.reportingDeviceToken(storedToken: self.stored) },
                logger: NoopLogger()
            )
        }

        /// What the module's RegisterDeviceTokenEvent observer does.
        func deliver(_ event: RegisterDeviceTokenEvent) {
            identity.registerDeviceToken(from: event, storedToken: stored)
        }

        func reportToken() -> String? {
            let before = capture.count
            makeReporter().sendPushToStartToken(notificationType: "n", attributesType: "t", pushToStartToken: "p")
            return capture.count > before ? capture.string(capture.count - 1, LiveActivityContract.Key.deviceId) : nil
        }
    }

    private func directEvent(_ token: String) -> RegisterDeviceTokenEvent {
        RegisterDeviceTokenEvent(token: token, params: RegisterDeviceTokenEvent.storedByDataPipeline)
    }

    @Test func firstRegistration_reportsStoredTokenBeforeEventIsDelivered() {
        let wiring = Wiring()
        wiring.stored = "token-a" // registerDeviceToken returned; its event is still on the bus

        #expect(wiring.reportToken() == "token-a")
    }

    @Test func rotation_reportsNewStoredTokenBeforeEventIsDelivered() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.deliver(directEvent("token-a"))
        wiring.stored = "token-b"

        #expect(wiring.reportToken() == "token-b")
    }

    @Test func rotation_lateEventForOlderToken_doesNotReplaceNewerStoredToken() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.stored = "token-b" // registered again before the first event is delivered
        wiring.deliver(directEvent("token-b"))
        wiring.deliver(directEvent("token-a")) // the older event arrives last

        #expect(wiring.identity.deviceToken == "token-b")
        #expect(wiring.reportToken() == "token-b")
    }

    @Test func pushModuleEvent_setsTokenFromTheEvent() {
        let wiring = Wiring()
        wiring.stored = "token-a" // DataPipeline's own observer has not stored the new token yet

        wiring.deliver(RegisterDeviceTokenEvent(token: "token-b"))

        #expect(wiring.identity.deviceToken == "token-b")
    }

    @Test func deletedToken_isNotReportedWhileItStaysStored() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.deliver(directEvent("token-a"))

        wiring.identity.deleteDeviceToken() // DeleteDeviceTokenEvent: the token stays stored for later identifications

        #expect(wiring.reportToken() == nil)
    }

    @Test func deletedToken_isReportedAgainOnceRegistered() {
        let wiring = Wiring()
        wiring.stored = "token-a"
        wiring.identity.deleteDeviceToken()

        wiring.stored = "token-b"
        wiring.deliver(directEvent("token-b"))

        #expect(wiring.reportToken() == "token-b")
    }

    @Test func noStoredToken_fallsBackToTheEventToken() {
        let wiring = Wiring()
        wiring.deliver(RegisterDeviceTokenEvent(token: "token-a"))

        #expect(wiring.reportToken() == "token-a")
    }
}
