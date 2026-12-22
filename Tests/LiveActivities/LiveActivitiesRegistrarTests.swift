import Foundation
import Testing

@testable import CioLiveActivities

struct LiveActivityRegistrarTests {
    /// Stands in for the token DataPipeline has stored.
    private final class StoredToken: @unchecked Sendable {
        private let lock = NSLock()
        private var _value: String?
        var value: String? {
            get { lock.withLock { _value } }
            set { lock.withLock { _value = newValue } }
        }
    }

    private struct Harness {
        let cap: TrackCapture
        let store: FakeTokenStore
        let stored: StoredToken
        let identity: LiveActivityIdentity
        let registrar: LiveActivityRegistrar
    }

    private func makeHarness() -> Harness {
        let cap = TrackCapture()
        let store = FakeTokenStore()
        let stored = StoredToken()
        let identity = LiveActivityIdentity(storedDeviceToken: { stored.value })
        let reporter = LiveActivityReporter(
            track: { name, props in cap.record(name, props) },
            isUserIdentified: { identity.userId != nil },
            deviceToken: { identity.deviceToken },
            logger: NoopLogger()
        )
        let registrar = LiveActivityRegistrar(identity: identity, store: store, reporter: reporter)
        return Harness(cap: cap, store: store, stored: stored, identity: identity, registrar: registrar)
    }

    // token = Data([0xaa, 0xbb]) → "aabb"
    private let token = Data([0xAA, 0xBB])

    @Test func pushToStart_whileAnonymous_isDeferred_valuePersisted_noDedupSignature() {
        let h = makeHarness()
        h.stored.value = "dev"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.cap.isEmpty)
        // No dedup signature yet (so it will register on identify) …
        #expect(h.store.signatures["t"] == nil)
        // … but the token value IS persisted, so a future launch can re-seed and register it.
        #expect(h.store.signatures["ptsvalue:t"] == "A|aabb")
    }

    @Test func pushToStart_refires_onIdentify() {
        let h = makeHarness()
        h.stored.value = "dev"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.cap.isEmpty)

        h.identity.userId = "user-1"
        h.registrar.reevaluate()
        #expect(h.cap.count == 1)
        #expect(h.store.signatures["t"] == "dev|aabb|user-1")
    }

    @Test func pushToStart_deferred_untilDeviceTokenArrives() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.cap.isEmpty)

        h.stored.value = "dev"
        h.registrar.reevaluate()
        #expect(h.cap.count == 1)
    }

    @Test func pushToStart_sameTokenAndUser_isNotResent() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.cap.count == 1)

        h.registrar.reevaluate()
        h.registrar.reevaluate()
        #expect(h.cap.count == 1)
    }

    @Test func pushToStart_newUser_reRegisters() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.cap.count == 1)

        h.identity.userId = "user-2"
        h.registrar.reevaluate()
        #expect(h.cap.count == 2)
        #expect(h.store.signatures["t"] == "dev|aabb|user-2")
    }

    @Test func pushToStart_deviceTokenRotation_reRegisters() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.cap.count == 1)

        // Device token rotates (same push-to-start token + user): must re-register against the
        // new device rather than dedup as unchanged.
        h.stored.value = "dev2"
        h.registrar.reevaluate()
        #expect(h.cap.count == 2)
        #expect(h.store.signatures["t"] == "dev2|aabb|user-1")
    }

    @Test func instanceToken_dedupsByToken_reSendsOnChange() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"

        h.registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: Data([0x01]))
        #expect(h.cap.count == 1)

        // Same token again — deduped.
        h.registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: Data([0x01]))
        #expect(h.cap.count == 1)

        // Rotated token — re-sent.
        h.registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: Data([0x02]))
        #expect(h.cap.count == 2)
    }

    @Test func instanceToken_concurrentSameToken_sendsExactlyOnce() async {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        let registrar = h.registrar
        let token = Data([0x0A, 0x0B])

        // Many concurrent observers reporting the same instance token must not each send.
        await withTaskGroup(of: Void.self) { group in
            for _ in 0 ..< 100 {
                group.addTask {
                    registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: token)
                }
            }
        }
        #expect(h.cap.count == 1)
    }

    @Test func instanceToken_notResent_onRelaunch_withPersistedStore() {
        // Shared store simulates persistence across launches; each registrar is a fresh process.
        let sharedStore = FakeTokenStore()
        // Each call is a fresh "process": new in-memory registrar/identity (identified, with a
        // device token) over the SAME persisted store.
        func makeRegistrar() -> (LiveActivityRegistrar, TrackCapture) {
            let cap = TrackCapture()
            let identity = LiveActivityIdentity(storedDeviceToken: { "dev" })
            identity.userId = "user-1"
            let reporter = LiveActivityReporter(
                track: { name, props in cap.record(name, props) },
                isUserIdentified: { identity.userId != nil },
                deviceToken: { identity.deviceToken },
                logger: NoopLogger()
            )
            return (LiveActivityRegistrar(identity: identity, store: sharedStore, reporter: reporter), cap)
        }

        // Launch 1: observe instance token → sends once.
        let (r1, cap1) = makeRegistrar()
        r1.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: token)
        #expect(cap1.count == 1)

        // Relaunch: fresh in-memory registrar, SAME persisted store, re-observe the same token.
        let (r2, cap2) = makeRegistrar()
        r2.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: token)
        #expect(cap2.isEmpty) // persisted signature ⇒ no re-send
    }

    @Test func instanceToken_reSent_afterEnded() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: token)
        #expect(h.cap.count == 1)

        // Ending clears the persisted instance signature, so the same token re-registers after.
        h.registrar.handleActivityEnded(instanceUUID: "i1")
        h.registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: token)
        #expect(h.cap.count == 2)
    }

    /// Customer.io rejected the token it got without a start, so it has to go out again after one.
    @Test func reportStart_givenTokenAlreadySent_expectStartOnceThenTokenAgain() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: token)

        h.registrar.reportStart(instanceUUID: "i1", notificationType: "t", attributes: nil, contentState: nil)
        h.registrar.reportStart(instanceUUID: "i1", notificationType: "t", attributes: nil, contentState: nil)

        #expect(h.cap.events.map(\.name) == [
            LiveActivityContract.Event.token,
            LiveActivityContract.Event.lifecycle,
            LiveActivityContract.Event.token
        ])
    }

    @Test func handleActivityEnded_expectNothingLeftStoredForTheActivity() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.reportStart(instanceUUID: "i1", notificationType: "t", attributes: nil, contentState: nil)
        h.registrar.handleInstanceToken(notificationType: "t", instanceUUID: "i1", token: token)
        #expect(!h.store.signatures.isEmpty)

        h.registrar.handleActivityEnded(instanceUUID: "i1")

        #expect(h.store.signatures.isEmpty)
    }

    @Test func handleReset_clearsDedupSignatures_keepsPersistedPushToStartTokens() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.store.signatures["t"] == "dev|aabb|user-1")
        #expect(h.store.signatures["ptsvalue:t"] == "A|aabb")

        h.registrar.handleReset()
        // Dedup signature cleared (forces re-register next session) …
        #expect(h.store.signatures["t"] == nil)
        // … but the persisted per-app token value survives logout.
        #expect(h.store.signatures["ptsvalue:t"] == "A|aabb")
    }

    @Test func seedFromStore_registersPersistedToken_onLaunch_withoutActivityKitReemission() {
        // A previous launch persisted the token value while identified (dedup signature present):
        // a fresh "process" with a cleared dedup signature must re-register from the persisted
        // value alone — no `handlePushToStartToken` call (ActivityKit didn't re-yield).
        let sharedStore = FakeTokenStore()
        sharedStore.setRegistrationSignature(activityType: "ptsvalue:t", signature: "A|aabb")

        let cap = TrackCapture()
        let identity = LiveActivityIdentity(storedDeviceToken: { "dev" })
        identity.userId = "user-1"
        let reporter = LiveActivityReporter(
            track: { name, props in cap.record(name, props) },
            isUserIdentified: { identity.userId != nil },
            deviceToken: { identity.deviceToken },
            logger: NoopLogger()
        )
        let registrar = LiveActivityRegistrar(identity: identity, store: sharedStore, reporter: reporter)

        registrar.seedPendingPushToStartFromStore()
        #expect(cap.count == 1)
        #expect(cap.string(0, "pushToStartToken") == "aabb")
        #expect(cap.string(0, "attributesType") == "A")
        #expect(sharedStore.signatures["t"] == "dev|aabb|user-1")
    }

    @Test func seedFromStore_deferred_whileAnonymous_thenRegistersOnIdentify() {
        let sharedStore = FakeTokenStore()
        sharedStore.setRegistrationSignature(activityType: "ptsvalue:t", signature: "A|aabb")

        let cap = TrackCapture()
        let identity = LiveActivityIdentity(storedDeviceToken: { "dev" })
        let reporter = LiveActivityReporter(
            track: { name, props in cap.record(name, props) },
            isUserIdentified: { identity.userId != nil },
            deviceToken: { identity.deviceToken },
            logger: NoopLogger()
        )
        let registrar = LiveActivityRegistrar(identity: identity, store: sharedStore, reporter: reporter)

        registrar.seedPendingPushToStartFromStore()
        #expect(cap.isEmpty) // gated off while anonymous

        identity.userId = "user-1"
        registrar.reevaluate()
        #expect(cap.count == 1) // seeded token registers on identify
    }

    @Test func pushToStart_reRegisters_afterResetThenReidentify() {
        let h = makeHarness()
        h.identity.userId = "user-1"
        h.stored.value = "dev"
        h.registrar.handlePushToStartToken(notificationType: "t", attributesType: "A", token: token)
        #expect(h.cap.count == 1)

        // Logout: reset clears signatures but keeps the per-app push-to-start token pending.
        h.identity.userId = nil
        h.registrar.handleReset()

        // Re-login: the retained token + cleared signature must re-register (the device bug we hit).
        h.identity.userId = "user-1"
        h.registrar.reevaluate()
        #expect(h.cap.count == 2)
        #expect(h.store.signatures["t"] == "dev|aabb|user-1")
    }
}
