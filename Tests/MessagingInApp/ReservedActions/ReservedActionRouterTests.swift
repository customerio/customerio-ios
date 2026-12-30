@testable import CioInternalCommon
@testable import CioMessagingInApp
import SharedTests
import XCTest

class ReservedActionRouterTests: UnitTest {
    private var performer: ReservedActionPerformerSpy!
    private var dismissed: [Message] = []
    private var router: ReservedActionRouter!
    private let message = Message(messageId: "message-1", queueId: "queue-1")

    override func setUp() {
        super.setUp()
        performer = ReservedActionPerformerSpy()
        dismissed = []
        router = ReservedActionRouter(performer: performer, logger: log, dismiss: { [weak self] in self?.dismissed.append($0) })
    }

    func test_route_givenNonReservedAction_expectNotHandledAndNothingRun() {
        var recordedTaps = 0

        for action in ["gist://close", "https://customer.io", "myapp://home", "customerio://unknown-action"] {
            XCTAssertFalse(router.route(action: action, message: message) { recordedTaps += 1 }, action)
        }

        XCTAssertEqual(recordedTaps, 0)
        XCTAssertTrue(performer.performed.isEmpty)
        XCTAssertTrue(dismissed.isEmpty)
    }

    func test_route_givenReservedAction_expectTapRecordedActionRunAndMessageDismissed() {
        var recordedTaps = 0

        let handled = router.route(action: "customerio://first-action", message: message) { recordedTaps += 1 }

        XCTAssertTrue(handled)
        XCTAssertEqual(recordedTaps, 1)
        XCTAssertEqual(performer.performed, [.firstAction])
        XCTAssertEqual(dismissed, [message])
    }

    func test_route_givenLoadPageWrappedReservedAction_expectRun() {
        let handled = router.route(action: "gist://loadPage?url=customerio://second-action", message: message) {}

        XCTAssertTrue(handled)
        XCTAssertEqual(performer.performed, [.secondAction])
    }

    func test_route_givenRepeatTaps_expectOnlyFirstRecordedAndRun() {
        var recordedTaps = 0

        XCTAssertTrue(router.route(action: "customerio://first-action", message: message) { recordedTaps += 1 })
        XCTAssertTrue(router.route(action: "customerio://first-action", message: message) { recordedTaps += 1 })
        XCTAssertTrue(router.route(action: "customerio://second-action", message: message) { recordedTaps += 1 })

        XCTAssertEqual(recordedTaps, 1)
        XCTAssertEqual(performer.performed, [.firstAction])
        XCTAssertEqual(dismissed.count, 1)
    }

    func test_route_givenNonReservedActionAfterReservedAction_expectStillNotHandled() {
        _ = router.route(action: "customerio://first-action", message: message) {}

        XCTAssertFalse(router.route(action: "gist://close", message: message) {})
    }

    func test_route_givenConcurrentRepeatTaps_expectRunOnce() {
        DispatchQueue.concurrentPerform(iterations: 50) { _ in
            _ = router.route(action: "customerio://first-action", message: message) {}
        }

        XCTAssertEqual(performer.performed.count, 1)
    }

    // Recording the tap calls the app's listener, which could identify another profile.
    func test_route_expectActionPreparedBeforeTapIsRecorded() {
        var steps: [String] = []
        performer.onPrepare = { _ in steps.append("prepared") }

        _ = router.route(action: "customerio://first-action", message: message) { steps.append("recorded") }

        XCTAssertEqual(steps, ["prepared", "recorded"])
    }

    func test_performer_givenUnknownAction_expectLeftToNormalHandling() {
        let pushPermissionActions = PushPermissionActions(system: PushPermissionSystemFake(), threadUtil: threadUtilStub, logger: log)
        let router = ReservedActionRouter(performer: ReservedActionPerformer(pushPermissionActions: pushPermissionActions), logger: log, dismiss: { _ in XCTFail("must not dismiss") })

        XCTAssertFalse(router.route(action: "customerio://anything", message: message) { XCTFail("must not record") })
    }

    func test_policy_expectMessageDismissedAfterReservedAction() {
        XCTAssertTrue(ReservedActionPolicy.dismissesMessageAfterAction)
    }

    func test_policyDismissal_expectCloseSemanticsSoPersistentMessageIsRecordedAsShown() {
        let persistent = Message(messageId: "primer", queueId: "primer-queue", properties: ["gist": ["persistent": true]])

        let dismissal = ReservedActionPolicy.dismissal(of: persistent)

        guard case .dismissMessage(let message, let shouldLog, let viaCloseAction) = dismissal else {
            return XCTFail("expected dismissMessage, got \(dismissal)")
        }
        XCTAssertEqual(message.queueId, "primer-queue")
        XCTAssertTrue(shouldLog, "logged like the close button, so an anonymous broadcast is marked dismissed")
        XCTAssertTrue(viaCloseAction)
        XCTAssertTrue(dismissal.shouldMarkMessageAsShown, "a persistent primer is marked shown and does not come back")
    }
}

/// Knows two made-up actions, so the router and the tap path are tested apart from what any real action does.
final class ReservedActionPerformerSpy: ReservedActionPerforming {
    private let lock = NSLock()
    private var _performed: [ReservedAction] = []
    var performed: [ReservedAction] {
        lock.lock()
        defer { lock.unlock() }
        return _performed
    }

    /// Called when an action is prepared, with the action.
    var onPrepare: ((ReservedAction) -> Void)?

    func prepare(_ action: ReservedAction, message: Message) -> (() -> Void)? {
        guard [ReservedAction.firstAction.host, ReservedAction.secondAction.host].contains(action.host) else { return nil }
        onPrepare?(action)
        return { [self] in
            lock.lock()
            _performed.append(action)
            lock.unlock()
        }
    }
}

extension ReservedAction {
    static let firstAction = ReservedAction(host: "first-action", query: [:])
    static let secondAction = ReservedAction(host: "second-action", query: [:])
}
