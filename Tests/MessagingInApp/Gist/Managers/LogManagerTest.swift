@testable import CioInternalCommon
@testable import CioMessagingInAppMocks
@testable import CioMessagingInApp
import Foundation
import SharedTests
import XCTest

class LogManagerTest: UnitTest {
    private var logManager: LogManager!
    private var gistQueueNetworkMock: GistQueueNetworkMock!
    private var inboxMessageCache: InboxMessageCacheManager!
    private var keyValueStorage: SharedKeyValueStorage!
    private var state: InAppMessageState!

    override func setUp() {
        super.setUp()

        keyValueStorage = diGraphShared.sharedKeyValueStorage
        gistQueueNetworkMock = GistQueueNetworkMock()
        inboxMessageCache = InboxMessageCacheManager(
            keyValueStore: keyValueStorage,
            logger: log
        )
        logManager = LogManager(
            gistQueueNetwork: gistQueueNetworkMock,
            inboxMessageCache: inboxMessageCache
        )
        state = InAppMessageState(siteId: "test-site", dataCenter: "US")
    }

    // MARK: - updateInboxMessageOpened Success Tests

    func test_updateInboxMessageOpened_givenSuccessResponse_expectCacheSaved() {
        let queueId = "queue-1"
        let opened = true
        let expectation = XCTestExpectation(description: "Update completes")

        // Mock successful response
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            completionHandler(.success((Data(), response)))
        }

        // When
        logManager.updateInboxMessageOpened(state: state, queueId: queueId, opened: opened) { result in
            switch result {
            case .success:
                // Then: Cache should be updated
                XCTAssertEqual(self.inboxMessageCache.getOpenedStatus(queueId: queueId), opened)
                expectation.fulfill()
            case .failure:
                XCTFail("Expected success")
            }
        }

        wait(for: [expectation], timeout: 1.0)
    }

    // MARK: - updateInboxMessageOpened Failure Tests

    func test_updateInboxMessageOpened_givenNon200Response_expectCacheNotSaved() {
        let queueId = "queue-1"
        let opened = true
        let expectation = XCTestExpectation(description: "Update fails")

        // Verify cache is empty initially
        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: queueId))

        // Mock failed response (non-200 status)
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!,
                statusCode: 400,
                httpVersion: nil,
                headerFields: nil
            )!
            completionHandler(.success((Data(), response)))
        }

        // When
        logManager.updateInboxMessageOpened(state: state, queueId: queueId, opened: opened) { result in
            switch result {
            case .success:
                XCTFail("Expected failure")
            case .failure:
                // Then: Cache should NOT be updated
                XCTAssertNil(self.inboxMessageCache.getOpenedStatus(queueId: queueId))
                expectation.fulfill()
            }
        }

        wait(for: [expectation], timeout: 1.0)
    }

    func test_updateInboxMessageOpened_givenNetworkError_expectCacheNotSaved() {
        let queueId = "queue-1"
        let opened = true
        let expectation = XCTestExpectation(description: "Update fails with error")

        // Verify cache is empty initially
        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: queueId))

        // Mock network error
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            completionHandler(.failure(GistNetworkError.requestFailed))
        }

        // When
        logManager.updateInboxMessageOpened(state: state, queueId: queueId, opened: opened) { result in
            switch result {
            case .success:
                XCTFail("Expected failure")
            case .failure:
                // Then: Cache should NOT be updated
                XCTAssertNil(self.inboxMessageCache.getOpenedStatus(queueId: queueId))
                expectation.fulfill()
            }
        }

        wait(for: [expectation], timeout: 1.0)
    }

    func test_updateInboxMessageOpened_givenFailureAfterPreviousSuccess_expectCacheNotChanged() {
        let queueId = "queue-1"
        let initialOpened = true
        let newOpened = false
        let expectation1 = XCTestExpectation(description: "First update succeeds")
        let expectation2 = XCTestExpectation(description: "Second update fails")

        // First update succeeds
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            completionHandler(.success((Data(), response)))
        }

        logManager.updateInboxMessageOpened(state: state, queueId: queueId, opened: initialOpened) { _ in
            XCTAssertEqual(self.inboxMessageCache.getOpenedStatus(queueId: queueId), initialOpened)
            expectation1.fulfill()
        }

        wait(for: [expectation1], timeout: 1.0)

        // Second update fails
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!,
                statusCode: 500,
                httpVersion: nil,
                headerFields: nil
            )!
            completionHandler(.success((Data(), response)))
        }

        logManager.updateInboxMessageOpened(state: state, queueId: queueId, opened: newOpened) { _ in
            // Cache should still have the old value
            XCTAssertEqual(self.inboxMessageCache.getOpenedStatus(queueId: queueId), initialOpened)
            expectation2.fulfill()
        }

        wait(for: [expectation2], timeout: 1.0)
    }

    // MARK: - Overlapping updateInboxMessageOpened requests

    func test_updateInboxMessageOpened_givenOpenAndUnopenBothFailInOrder_expectServerStatus() {
        holdUpdates([true, false])

        answerUpdate(succeeded: false)
        answerUpdate(succeeded: false)

        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: "queue-1"))
    }

    func test_updateInboxMessageOpened_givenOpenSucceedsWhileUnopenInFlight_expectUnopenedThroughout() {
        holdUpdates([true, false])

        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), false)
        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), false)
    }

    func test_updateInboxMessageOpened_givenOpenSucceedsAndUnopenFails_expectOpenedOnceSettled() {
        holdUpdates([true, false])

        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), false)
        answerUpdate(succeeded: false)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
    }

    func test_updateInboxMessageOpened_givenOpenFailsAndUnopenSucceeds_expectUnopened() {
        holdUpdates([true, false])

        answerUpdate(succeeded: false)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), false)
        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), false)
    }

    func test_updateInboxMessageOpened_givenEarlierRequestFailsWhileReopenInFlight_expectOpenedThroughout() {
        holdUpdates([true, false, true])

        answerUpdate(succeeded: false)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
    }

    func test_updateInboxMessageOpened_givenOlderSuccessArrivesLateAndNewestFails_expectNewestSuccess() {
        holdUpdates([true, false, true])

        answerUpdate(succeeded: true, skipping: 1)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
        answerUpdate(succeeded: false)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), false)
    }

    func test_updateInboxMessageOpened_givenFetchClearsStatusesWhileInFlightAndRequestFails_expectNoCachedStatus() {
        inboxMessageCache.saveOpenedStatus(queueId: "queue-1", opened: true)
        holdUpdates([false])
        inboxMessageCache.clearAll()

        answerUpdate(succeeded: false)

        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: "queue-1"))
    }

    func test_updateInboxMessageOpened_givenFetchClearsStatusesAndAnotherRequestStarts_expectNoCachedStatusOnceBothFail() {
        inboxMessageCache.saveOpenedStatus(queueId: "queue-1", opened: true)
        holdUpdates([false])
        inboxMessageCache.clearAll()
        holdUpdates([true])

        answerUpdate(succeeded: false)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
        answerUpdate(succeeded: false)
        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: "queue-1"))
    }

    func test_updateInboxMessageOpened_givenFetchClearsStatusesThenOlderSucceedsAndNewestFails_expectOlderSuccess() {
        inboxMessageCache.saveOpenedStatus(queueId: "queue-1", opened: true)
        holdUpdates([false, true])
        inboxMessageCache.clearAll()

        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
        answerUpdate(succeeded: false)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), false)
    }

    func test_updateInboxMessageOpened_givenFetchClearsStatusesThenSuccessOlderThanConfirmedArrivesAndNewestFails_expectNoCachedStatus() {
        holdUpdates([true, false, true])
        answerUpdate(succeeded: true, skipping: 1)
        inboxMessageCache.clearAll()

        answerUpdate(succeeded: true)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
        answerUpdate(succeeded: false)
        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: "queue-1"))
    }

    func test_updateInboxMessageOpened_givenMessageDeletedWhileInFlightAndRequestFails_expectNoCachedStatus() {
        inboxMessageCache.saveOpenedStatus(queueId: "queue-1", opened: true)
        holdUpdates([false])
        logManager.markInboxMessageDeleted(state: state, queueId: "queue-1") { _ in }

        answerUpdate(succeeded: true, skipping: 1)
        answerUpdate(succeeded: false)

        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: "queue-1"))
    }

    func test_updateInboxMessageOpened_givenFetchClearsStatusesWhileFailedRequestFinishes_expectNoCachedStatus() {
        let cache = useRacingCache()
        cache.saveOpenedStatus(queueId: "queue-1", opened: true)
        holdUpdates([false])

        cache.raceNextRead { cache.clearAll() }
        answerUpdate(succeeded: false)

        XCTAssertTrue(cache.awaitRace())
        XCTAssertNil(cache.getOpenedStatus(queueId: "queue-1"))
    }

    func test_updateInboxMessageOpened_givenFetchClearsStatusesWhileRequestStarts_expectNoCachedStatusOnceItFails() {
        let cache = useRacingCache()
        cache.saveOpenedStatus(queueId: "queue-1", opened: true)

        cache.raceNextRead { cache.clearAll() }
        holdUpdates([false])
        XCTAssertTrue(cache.awaitRace())
        answerUpdate(succeeded: false)

        XCTAssertNil(cache.getOpenedStatus(queueId: "queue-1"))
    }

    func test_updateInboxMessageOpened_givenMessageDeletedWhileFailedRequestFinishes_expectNoCachedStatus() {
        let cache = useRacingCache()
        cache.saveOpenedStatus(queueId: "queue-1", opened: true)
        holdUpdates([false])
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(url: URL(string: "https://test.com")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            completionHandler(.success((Data(), response)))
        }

        cache.raceNextRead { self.logManager.markInboxMessageDeleted(state: self.state, queueId: "queue-1") { _ in } }
        answerUpdate(succeeded: false)

        XCTAssertTrue(cache.awaitRace())
        XCTAssertNil(cache.getOpenedStatus(queueId: "queue-1"))
    }

    // Opens succeed and unopens fail, so the message ends opened whatever order the requests start and finish in.
    func test_updateInboxMessageOpened_givenManyRequestsFromSeveralThreads_expectOpenedOnceSettled() {
        let requestCount = 1000
        let settled = XCTestExpectation(description: "Every request finished")
        settled.expectedFulfillmentCount = requestCount
        gistQueueNetworkMock.requestClosure = { _, request, completionHandler in
            guard case .updateInboxMessageOpened(_, let opened)? = request as? LogEndpoint else { return }
            let response = HTTPURLResponse(url: URL(string: "https://test.com")!, statusCode: opened ? 200 : 500, httpVersion: nil, headerFields: nil)!
            DispatchQueue.global().async { completionHandler(.success((Data(), response))) }
        }

        DispatchQueue.concurrentPerform(iterations: requestCount) { index in
            self.logManager.updateInboxMessageOpened(state: self.state, queueId: "queue-1", opened: index.isMultiple(of: 2)) { _ in
                settled.fulfill()
            }
        }

        wait(for: [settled], timeout: 10.0)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "queue-1"), true)
    }

    private var heldUpdates: [(Result<GistNetworkResponse, Error>) -> Void] = []

    /// Sends one update per value for "queue-1", holding every request in flight.
    private func holdUpdates(_ values: [Bool]) {
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in self.heldUpdates.append(completionHandler) }
        for opened in values {
            logManager.updateInboxMessageOpened(state: state, queueId: "queue-1", opened: opened) { _ in }
        }
    }

    private func answerUpdate(succeeded: Bool, skipping: Int = 0) {
        let response = HTTPURLResponse(url: URL(string: "https://test.com")!, statusCode: succeeded ? 200 : 500, httpVersion: nil, headerFields: nil)!
        heldUpdates.remove(at: skipping)(.success((Data(), response)))
    }

    private func useRacingCache() -> RacingInboxMessageCache {
        let cache = RacingInboxMessageCache(keyValueStore: keyValueStorage, logger: log)
        inboxMessageCache = cache
        logManager = LogManager(gistQueueNetwork: gistQueueNetworkMock, inboxMessageCache: cache)
        return cache
    }

    // MARK: - markInboxMessageDeleted Success Tests

    func test_markInboxMessageDeleted_givenSuccessResponse_expectCacheCleared() {
        let queueId = "queue-1"
        let expectation = XCTestExpectation(description: "Delete completes")

        // Setup: Cache has an entry
        inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: true)
        XCTAssertNotNil(inboxMessageCache.getOpenedStatus(queueId: queueId))

        // Mock successful response
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            completionHandler(.success((Data(), response)))
        }

        // When
        logManager.markInboxMessageDeleted(state: state, queueId: queueId) { result in
            switch result {
            case .success:
                // Then: Cache should be cleared
                XCTAssertNil(self.inboxMessageCache.getOpenedStatus(queueId: queueId))
                expectation.fulfill()
            case .failure:
                XCTFail("Expected success")
            }
        }

        wait(for: [expectation], timeout: 1.0)
    }

    // MARK: - markInboxMessageDeleted Failure Tests

    func test_markInboxMessageDeleted_givenNon200Response_expectCacheNotCleared() {
        let queueId = "queue-1"
        let expectation = XCTestExpectation(description: "Delete fails")

        // Setup: Cache has an entry
        inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: true)
        XCTAssertNotNil(inboxMessageCache.getOpenedStatus(queueId: queueId))

        // Mock failed response (non-200 status)
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!,
                statusCode: 400,
                httpVersion: nil,
                headerFields: nil
            )!
            completionHandler(.success((Data(), response)))
        }

        // When
        logManager.markInboxMessageDeleted(state: state, queueId: queueId) { result in
            switch result {
            case .success:
                XCTFail("Expected failure")
            case .failure:
                // Then: Cache should NOT be cleared
                XCTAssertNotNil(self.inboxMessageCache.getOpenedStatus(queueId: queueId))
                XCTAssertEqual(self.inboxMessageCache.getOpenedStatus(queueId: queueId), true)
                expectation.fulfill()
            }
        }

        wait(for: [expectation], timeout: 1.0)
    }

    func test_markInboxMessageDeleted_givenNetworkError_expectCacheNotCleared() {
        let queueId = "queue-1"
        let expectation = XCTestExpectation(description: "Delete fails with error")

        // Setup: Cache has an entry
        inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: false)
        XCTAssertNotNil(inboxMessageCache.getOpenedStatus(queueId: queueId))

        // Mock network error
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            completionHandler(.failure(GistNetworkError.requestFailed))
        }

        // When
        logManager.markInboxMessageDeleted(state: state, queueId: queueId) { result in
            switch result {
            case .success:
                XCTFail("Expected failure")
            case .failure:
                // Then: Cache should NOT be cleared
                XCTAssertNotNil(self.inboxMessageCache.getOpenedStatus(queueId: queueId))
                XCTAssertEqual(self.inboxMessageCache.getOpenedStatus(queueId: queueId), false)
                expectation.fulfill()
            }
        }

        wait(for: [expectation], timeout: 1.0)
    }

    // MARK: - Multiple Messages Tests

    func test_markInboxMessageDeleted_givenMultipleCachedMessages_expectOnlyTargetCleared() {
        let queueId1 = "queue-1"
        let queueId2 = "queue-2"
        let expectation = XCTestExpectation(description: "Delete one message")

        // Setup: Cache has multiple entries
        inboxMessageCache.saveOpenedStatus(queueId: queueId1, opened: true)
        inboxMessageCache.saveOpenedStatus(queueId: queueId2, opened: false)

        // Mock successful response
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            completionHandler(.success((Data(), response)))
        }

        // When: Delete only queue-1
        logManager.markInboxMessageDeleted(state: state, queueId: queueId1) { result in
            switch result {
            case .success:
                // Then: Only queue-1 should be cleared
                XCTAssertNil(self.inboxMessageCache.getOpenedStatus(queueId: queueId1))
                XCTAssertEqual(self.inboxMessageCache.getOpenedStatus(queueId: queueId2), false)
                expectation.fulfill()
            case .failure:
                XCTFail("Expected success")
            }
        }

        wait(for: [expectation], timeout: 1.0)
    }
}

/// Runs a race on another thread right after the next opened-status read, and holds the reader until the race has
/// cleared a status, or for `raceWindow` while the cache keeps the clear out until the write that follows the read.
private final class RacingInboxMessageCache: InboxMessageCacheManager {
    private static let raceWindow: TimeInterval = 0.2
    private var race: (() -> Void)?
    private let raceCleared = DispatchSemaphore(value: 0)
    private let raceFinished = DispatchSemaphore(value: 0)

    func raceNextRead(_ race: @escaping () -> Void) {
        self.race = race
    }

    func awaitRace() -> Bool {
        raceFinished.wait(timeout: .now() + 5) == .success
    }

    override func getOpenedStatus(queueId: String) -> Bool? {
        let status = super.getOpenedStatus(queueId: queueId)
        runRace()
        return status
    }

    override func updateOpenedStatus(queueId: String, _ update: (Bool?) -> Bool?) {
        super.updateOpenedStatus(queueId: queueId) { cached in
            runRace()
            return update(cached)
        }
    }

    override func clearOpenedStatus(queueId: String) {
        super.clearOpenedStatus(queueId: queueId)
        signalIfRacing()
    }

    override func clearAll() {
        super.clearAll()
        signalIfRacing()
    }

    private func runRace() {
        guard let race = race else { return }
        self.race = nil
        Thread.detachNewThread {
            Thread.current.threadDictionary["racer"] = true
            race()
            self.raceFinished.signal()
        }
        _ = raceCleared.wait(timeout: .now() + Self.raceWindow)
    }

    private func signalIfRacing() {
        if Thread.current.threadDictionary["racer"] != nil { raceCleared.signal() }
    }
}
