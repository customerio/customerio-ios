@testable import CioInternalCommon
import SharedTests
import XCTest

private final class LegacyThreadUtil: ThreadUtil {
    private(set) var runBackgroundCallsCount = 0

    func runBackground(_ block: @escaping () -> Void) {
        runBackgroundCallsCount += 1
        block()
    }

    func runMain(_ block: @escaping () -> Void) {
        block()
    }
}

private final class RecordingThreadUtil: CioThreadUtil {
    private(set) var dispatched: [(qos: DispatchQoS.QoSClass, block: () -> Void)] = []

    override func dispatchToGlobalQueue(_ qos: DispatchQoS.QoSClass, _ block: @escaping () -> Void) {
        dispatched.append((qos, block))
    }
}

class ThreadUtilTest: UnitTest {
    /// Only the main-actor tests wait, because they need a real hop to the main thread. Shared CI
    /// runners can delay that hop when the full test suite is running concurrently.
    private let queueSchedulingTimeout: TimeInterval = 10

    func test_runMainActor_expectBlockRunsOnMainThread() {
        let blockExecuted = expectation(description: "main-actor block executed")

        CioThreadUtil().runMainActor {
            XCTAssertTrue(Thread.isMainThread)
            blockExecuted.fulfill()
        }

        wait(for: [blockExecuted], timeout: queueSchedulingTimeout)
    }

    func test_runUtility_expectBlockDispatchedToUtilityQueue() {
        var blockExecuted = false
        let threadUtil = RecordingThreadUtil()

        threadUtil.runUtility { blockExecuted = true }

        XCTAssertEqual(threadUtil.dispatched.map(\.qos), [.utility])
        XCTAssertFalse(blockExecuted)
        threadUtil.dispatched.forEach { $0.block() }
        XCTAssertTrue(blockExecuted)
    }

    func test_runBackground_expectBlockDispatchedToBackgroundQueue() {
        var blockExecuted = false
        let threadUtil = RecordingThreadUtil()

        threadUtil.runBackground { blockExecuted = true }

        XCTAssertEqual(threadUtil.dispatched.map(\.qos), [.background])
        XCTAssertFalse(blockExecuted)
        threadUtil.dispatched.forEach { $0.block() }
        XCTAssertTrue(blockExecuted)
    }

    func test_defaultScheduling_givenLegacyConformer_expectNewSeamsRemainUsable() {
        let threadUtil = LegacyThreadUtil()
        let mainActorBlockExecuted = expectation(description: "default main-actor block executed")

        threadUtil.runUtility {}
        DispatchQueue.global().async {
            threadUtil.runMainActor {
                XCTAssertTrue(Thread.isMainThread)
                mainActorBlockExecuted.fulfill()
            }
        }

        wait(for: [mainActorBlockExecuted], timeout: queueSchedulingTimeout)
        XCTAssertEqual(threadUtil.runBackgroundCallsCount, 1)
    }
}
