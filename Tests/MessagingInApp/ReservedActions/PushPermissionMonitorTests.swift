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
    private let queuedMessage = Message(messageId: "primer", queueId: "primer")

    override func setUp() {
        super.setUp()
        PushPermissionCache.lastKnown = nil
        system = PushPermissionSystemFake()
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.fetchStateClosure = { [queuedMessage] completion in
            completion(InAppMessageState(messagesInQueue: [queuedMessage]))
            return Task { InAppMessageState() }
        }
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
        super.tearDown()
    }

    func test_start_expectPermissionReadAndQueueCheckedAgain() {
        system.state = .notDetermined

        monitor.start()

        XCTAssertEqual(PushPermissionCache.lastKnown, .notDetermined)
        XCTAssertEqual(processedQueues, [["primer"]])
    }

    func test_didBecomeActive_givenPermissionChanged_expectCacheUpdatedAndQueueCheckedAgain() {
        system.state = .notDetermined
        monitor.start()

        system.state = .granted
        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        XCTAssertEqual(system.fetchCount, 2)
        XCTAssertEqual(PushPermissionCache.lastKnown, .granted)
        XCTAssertEqual(processedQueues.count, 2)
    }

    func test_didBecomeActive_givenPermissionUnchanged_expectQueueNotCheckedAgain() {
        system.state = .denied
        monitor.start()

        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        XCTAssertEqual(system.fetchCount, 2)
        XCTAssertEqual(processedQueues.count, 1)
    }

    func test_start_givenCalledTwice_expectSecondStartIgnored() {
        monitor.start()
        monitor.start()

        notificationCenter.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        XCTAssertEqual(system.fetchCount, 2, "the first start reads once and observes once; the second start does nothing")
    }

    private var processedQueues: [[String?]] {
        inAppMessageManagerMock.dispatchReceivedInvocations.compactMap {
            if case .processMessageQueue(let messages, _) = $0.action { return messages.map(\.queueId) }
            return nil
        }
    }
}
