@testable import CioInternalCommon
@testable import CioMessagingInApp
import Foundation
import SharedTests
import XCTest

/// The store keeps the waits, both clocks and the started showings in the shared UserDefaults
/// suite, where they survive a relaunch and the in-app reset.
class PriorityWaitStoreTest: UnitTest {
    private var keyValueStorage: SharedKeyValueStorage!
    private var store: PriorityWaitStoreImpl!

    override func setUp() {
        super.setUp()

        keyValueStorage = diGraphShared.sharedKeyValueStorage
        store = PriorityWaitStoreImpl(keyValueStorage: keyValueStorage, logger: log)
    }

    func testState_whenNothingStored_thenNoWaitsNoClocksAndNoShowings() {
        XCTAssertEqual(store.state, PriorityWaitState(waits: .none, anonymousClock: nil, identifiedClock: nil, startedShowingQueueIds: []))
    }

    func testSetWaits_whenReadAfterRelaunch_thenSameWaitsWithZeroKept() {
        store.setWaits(PriorityWaits(high: 0, medium: 1800, low: 3600))

        XCTAssertEqual(storeAfterRelaunch().state.waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testSetWaits_whenLaterWaitsAreZero_thenZeroReplacesStoredWait() {
        store.setWaits(PriorityWaits(high: 60, medium: 1800, low: 3600))

        store.setWaits(PriorityWaits(high: 0, medium: 1800, low: 0))

        XCTAssertEqual(storeAfterRelaunch().state.waits, PriorityWaits(high: 0, medium: 1800, low: 0))
    }

    func testSetClock_whenIdentified_thenOnlyIdentifiedClockMoves() {
        let shownAt = Date(timeIntervalSince1970: 1794215400.123)

        store.setClock(shownAt, identified: true)

        XCTAssertEqual(store.state.identifiedClock, shownAt)
        XCTAssertNil(store.state.anonymousClock)
    }

    func testSetClock_whenAnonymous_thenOnlyAnonymousClockMoves() {
        let shownAt = Date(timeIntervalSince1970: 1794215400.123)

        store.setClock(shownAt, identified: false)

        XCTAssertEqual(store.state.anonymousClock, shownAt)
        XCTAssertNil(store.state.identifiedClock)
    }

    func testSetClock_whenReadAfterRelaunch_thenBothClocksExact() {
        // Fractions of a second matter: a wait met exactly has to compare equal after a relaunch.
        let anonymousShownAt = Date(timeIntervalSinceReferenceDate: 815908200.123_456_7)
        let identifiedShownAt = Date(timeIntervalSinceReferenceDate: 815911800.987_654_3)

        store.setClock(anonymousShownAt, identified: false)
        store.setClock(identifiedShownAt, identified: true)

        let state = storeAfterRelaunch().state
        XCTAssertEqual(state.anonymousClock, anonymousShownAt)
        XCTAssertEqual(state.identifiedClock, identifiedShownAt)
    }

    func testRecordShowingStarted_whenRecorded_thenKeptAfterRelaunch() {
        store.recordShowingStarted(queueId: "q1")
        store.recordShowingStarted(queueId: "q2")

        XCTAssertEqual(storeAfterRelaunch().state.startedShowingQueueIds, ["q1", "q2"])
    }

    func testRecordShowingStarted_whenQueueIdRecordedAgain_thenKeptOnceAsNewest() {
        store.recordShowingStarted(queueId: "q1")
        store.recordShowingStarted(queueId: "q2")

        store.recordShowingStarted(queueId: "q1")

        XCTAssertEqual(store.state.startedShowingQueueIds, ["q2", "q1"])
    }

    func testRecordShowingStarted_whenPastLimit_thenOldestDropped() {
        let limit = PriorityWaitState.maxStartedShowings
        for index in 0 ..< limit {
            store.recordShowingStarted(queueId: "q\(index)")
        }

        store.recordShowingStarted(queueId: "newest")

        let queueIds = store.state.startedShowingQueueIds
        XCTAssertEqual(queueIds.count, limit)
        XCTAssertEqual(queueIds.first, "q1")
        XCTAssertEqual(queueIds.last, "newest")
    }

    func testEndShowing_whenShowingRecorded_thenForgotten() {
        store.recordShowingStarted(queueId: "q1")
        store.recordShowingStarted(queueId: "q2")

        store.endShowing(queueId: "q1")

        XCTAssertEqual(storeAfterRelaunch().state.startedShowingQueueIds, ["q2"])
    }

    func testEndShowing_whenShowingNotRecorded_thenOthersKept() {
        store.recordShowingStarted(queueId: "q1")

        store.endShowing(queueId: "unknown")

        XCTAssertEqual(store.state.startedShowingQueueIds, ["q1"])
    }

    func testState_whenStoredValueUnreadable_thenStartsUnset() {
        keyValueStorage.setData(Data("not json".utf8), forKey: .inAppPriorityWaitState)

        XCTAssertEqual(store.state, PriorityWaitState())

        store.setWaits(PriorityWaits(high: 0, medium: 1800, low: 3600))
        XCTAssertEqual(storeAfterRelaunch().state.waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testWrites_whenConcurrent_thenNoneLost() {
        let iterations = 200

        DispatchQueue.concurrentPerform(iterations: iterations) { index in
            if index.isMultiple(of: 2) {
                store.recordShowingStarted(queueId: "q\(index)")
            } else {
                store.setClock(Date(timeIntervalSince1970: TimeInterval(index)), identified: index.isMultiple(of: 3))
            }
        }

        let state = store.state
        XCTAssertEqual(Set(state.startedShowingQueueIds), Set(stride(from: 0, to: iterations, by: 2).map { "q\($0)" }))
        XCTAssertNotNil(state.identifiedClock)
        XCTAssertNotNil(state.anonymousClock)
    }

    // `CustomerIO.reset()` reaches in-app as `resetState()`, which clears the cached queue by name.
    func testResetState_whenStateStored_thenWaitsClocksAndShowingsKept() {
        let store = diGraphShared.priorityWaitStore
        store.setWaits(PriorityWaits(high: 0, medium: 1800, low: 3600))
        store.setClock(Date(timeIntervalSince1970: 1794215400), identified: false)
        store.setClock(Date(timeIntervalSince1970: 1794219000), identified: true)
        store.recordShowingStarted(queueId: "q1")
        let stored = store.state

        diGraphShared.gistProvider.resetState()

        XCTAssertEqual(storeAfterRelaunch().state, stored)
    }

    /// A new store over the same storage, as the next launch builds.
    private func storeAfterRelaunch() -> PriorityWaitStoreImpl {
        PriorityWaitStoreImpl(keyValueStorage: diGraphShared.sharedKeyValueStorage, logger: log)
    }
}
