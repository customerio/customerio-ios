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

        for action in ["gist://close", "https://customer.io", "myapp://home"] {
            XCTAssertFalse(router.route(action: action, message: message) { recordedTaps += 1 }, action)
        }

        XCTAssertEqual(recordedTaps, 0)
        XCTAssertTrue(performer.performed.isEmpty)
        XCTAssertTrue(dismissed.isEmpty)
    }

    func test_route_givenReservedAction_expectTapRecordedActionRunAndMessageDismissed() {
        var recordedTaps = 0

        let handled = router.route(action: "customerio://request-push-permission", message: message) { recordedTaps += 1 }

        XCTAssertTrue(handled)
        XCTAssertEqual(recordedTaps, 1)
        XCTAssertEqual(performer.performed, [.requestPushPermission])
        XCTAssertEqual(dismissed, [message])
    }

    func test_route_givenLoadPageWrappedReservedAction_expectRun() {
        let handled = router.route(action: "gist://loadPage?url=customerio://open-notification-settings", message: message) {}

        XCTAssertTrue(handled)
        XCTAssertEqual(performer.performed, [.openNotificationSettings])
    }

    func test_route_givenRepeatTaps_expectOnlyFirstRecordedAndRun() {
        var recordedTaps = 0

        XCTAssertTrue(router.route(action: "customerio://request-push-permission", message: message) { recordedTaps += 1 })
        XCTAssertTrue(router.route(action: "customerio://request-push-permission", message: message) { recordedTaps += 1 })
        XCTAssertTrue(router.route(action: "customerio://open-notification-settings", message: message) { recordedTaps += 1 })

        XCTAssertEqual(recordedTaps, 1)
        XCTAssertEqual(performer.performed, [.requestPushPermission])
        XCTAssertEqual(dismissed.count, 1)
    }

    func test_route_givenNonReservedActionAfterReservedAction_expectStillNotHandled() {
        _ = router.route(action: "customerio://request-push-permission", message: message) {}

        XCTAssertFalse(router.route(action: "gist://close", message: message) {})
    }

    func test_route_givenConcurrentRepeatTaps_expectRunOnce() {
        DispatchQueue.concurrentPerform(iterations: 50) { _ in
            _ = router.route(action: "customerio://request-push-permission", message: message) {}
        }

        XCTAssertEqual(performer.performed.count, 1)
    }

    func test_policy_expectMessageDismissedAfterReservedAction() {
        XCTAssertTrue(ReservedActionPolicy.dismissesMessageAfterAction)
    }
}

final class ReservedActionPerformerSpy: ReservedActionPerforming {
    private let lock = NSLock()
    private var _performed: [ReservedAction] = []
    var performed: [ReservedAction] {
        lock.lock()
        defer { lock.unlock() }
        return _performed
    }

    func perform(_ action: ReservedAction, message: Message) {
        lock.lock()
        _performed.append(action)
        lock.unlock()
    }
}
