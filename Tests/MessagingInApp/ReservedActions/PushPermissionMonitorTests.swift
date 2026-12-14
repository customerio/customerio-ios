@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import UIKit
import XCTest

class PushPermissionMonitorTests: UnitTest {
    private var system: PushPermissionSystemFake!
    private let inAppMessageManagerMock = InAppMessageManagerMock()
    private let notificationCenter = NotificationCenter()
    private var monitor: PushPermissionMonitor!

    override func setUp() {
        super.setUp()
        PushPermissionCache.lastKnown = nil
        PushPermissionCache.isReading = false
        system = PushPermissionSystemFake()
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        monitor = PushPermissionMonitor(
            system: system,
            inAppMessageManager: inAppMessageManagerMock,
            logger: log,
            notificationCenter: notificationCenter
        )
    }

    override func tearDown() {
        monitor = nil
        PushPermissionCache.lastKnown = nil
        PushPermissionCache.isReading = false
        super.tearDown()
    }

    func test_start_expectPermissionReadAndQueueCheckedAgain() {
        system.state = .notDetermined

        monitor.start()

        XCTAssertEqual(PushPermissionCache.lastKnown, .notDetermined)
        XCTAssertEqual(reprocessCount, 1)
    }

    func test_didBecomeActive_givenPermissionChanged_expectCacheUpdatedAndQueueCheckedAgain() {
        system.state = .notDetermined
        monitor.start()

        system.state = .granted
        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        XCTAssertEqual(system.fetchCount, 2)
        XCTAssertEqual(PushPermissionCache.lastKnown, .granted)
        XCTAssertEqual(reprocessCount, 2)
    }

    func test_didBecomeActive_givenPermissionUnchanged_expectQueueStillCheckedForMessagesHeldDuringRead() {
        system.state = .denied
        monitor.start()

        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        XCTAssertEqual(system.fetchCount, 2)
        XCTAssertEqual(reprocessCount, 2)
    }

    func test_start_givenCalledTwice_expectSecondStartIgnored() {
        monitor.start()
        monitor.start()

        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        XCTAssertEqual(system.fetchCount, 2, "the first start reads once and observes once; the second start does nothing")
    }

    // MARK: - stale queue snapshots

    func test_refresh_expectPayloadLessReprocessNeverAQueueSnapshot() {
        inAppMessageManagerMock.underlyingState = InAppMessageState(messagesInQueue: [Message(messageId: "old", queueId: "old")])

        monitor.start()

        let actions = inAppMessageManagerMock.dispatchReceivedInvocations.map(\.action)
        XCTAssertEqual(actions, [.reprocessMessageQueue])
        XCTAssertFalse(inAppMessageManagerMock.fetchStateCalled, "no snapshot is read to dispatch later")
    }

    func test_reprocess_givenQueueReplacedAfterPermissionRead_expectCurrentQueueProcessed() {
        // The queue the store holds when the action runs, after a newer fetch (or a user switch) replaced it.
        var state = InAppMessageState(messagesInQueue: [Message(messageId: "current", queueId: "current")])
        state = state.copy(userId: "user-2")
        var processed: [String?] = []
        var loaded: [String?] = []
        let middleware = messageQueueProcessorMiddleware(logger: log)
        let dispatch: DispatchFunction = { action in
            if case .loadMessage(let message) = action { loaded.append(message.queueId) }
        }
        let next: DispatchFunction = { action in
            if case .processMessageQueue(let messages, _) = action { processed = messages.map(\.queueId) }
        }

        middleware(dispatch) { state }(next)(.reprocessMessageQueue)

        XCTAssertEqual(processed, ["current"])
        XCTAssertEqual(loaded, ["current"])
    }

    // MARK: - reads in flight

    func test_refresh_givenReadInFlight_expectPrimerAndWinBackHeldUntilItCompletes() {
        system.state = .denied
        monitor.start()
        XCTAssertTrue(PushPrimerSkipRule.shouldDisplay(winBack, logger: log), "denied: the win-back can show")

        system.defersReads = true
        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil) // back from Settings

        XCTAssertNil(PushPermissionCache.current)
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(winBack, logger: log), "held while the read is in flight")
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(primer, logger: log))

        system.completeRead(0, with: .granted)

        XCTAssertEqual(PushPermissionCache.current, .granted)
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(winBack, logger: log), "notifications are on now")
        XCTAssertEqual(reprocessCount, 2)
    }

    func test_refresh_givenOverlappingReadsCompletingOutOfOrder_expectOnlyNewestAccepted() {
        system.defersReads = true
        monitor.start()
        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        system.completeRead(1, with: .granted) // the newer read first
        system.completeRead(0, with: .denied) // then the older, slower one

        XCTAssertEqual(PushPermissionCache.lastKnown, .granted)
        XCTAssertEqual(PushPermissionCache.current, .granted)
        XCTAssertEqual(reprocessCount, 1, "the stale read changes nothing")
    }

    func test_refresh_givenOlderReadCompletesFirst_expectStillHeldUntilNewestCompletes() {
        system.defersReads = true
        monitor.start()
        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        system.completeRead(0, with: .denied)

        XCTAssertNil(PushPermissionCache.current, "a newer read is still in flight")
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(winBack, logger: log))

        system.completeRead(1, with: .granted)

        XCTAssertEqual(PushPermissionCache.current, .granted)
    }

    private var reprocessCount: Int {
        inAppMessageManagerMock.dispatchReceivedInvocations.filter { $0.action == .reprocessMessageQueue }.count
    }

    private var primer: Message {
        primerMessage(link: "customerio://request-push-permission", queueId: "primer")
    }

    private var winBack: Message {
        primerMessage(link: "customerio://open-notification-settings", queueId: "win-back")
    }
}
