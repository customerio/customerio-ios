@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import Foundation
import SharedTests
import XCTest

/// Every 200 or 304 the SDK accepts replaces the stored waits with its `X-CIO-Priority-Waits`
/// header, and one without the header means no waits. Errors, a 200 whose body isn't JSON, a 204
/// and a response QueueManager discards for a previous identity change nothing.
class QueueManagerPriorityWaitsTest: UnitTest {
    private var gistQueueNetworkMock: GistQueueNetworkMock!
    private var inAppMessageManagerMock: InAppMessageManagerMock!
    private var priorityWaitStore: PriorityWaitStoreImpl!
    private var queueManager: QueueManager!

    private let user = InAppMessageState(userId: "user-a")
    private let storedWaits = PriorityWaits(high: 60, medium: 600, low: 6000)
    private let body = #"{"inAppMessages":[{"queueId":"q1","priority":10,"messageId":"m1"}],"inboxMessages":[]}"#.data(using: .utf8)!

    override func setUp() {
        super.setUp()

        let keyValueStore = diGraphShared.sharedKeyValueStorage
        gistQueueNetworkMock = GistQueueNetworkMock()
        inAppMessageManagerMock = InAppMessageManagerMock()
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.underlyingState = InAppMessageState()
        // QueueManager checks the response still belongs to the current identity before using it.
        let manager: InAppMessageManagerMock = inAppMessageManagerMock
        inAppMessageManagerMock.fetchStateClosure = { [weak manager] completion in
            let state = manager?.underlyingState ?? InAppMessageState()
            completion(state)
            return Task { state }
        }

        let anonymousMessageManagerMock = AnonymousMessageManagerMock()
        anonymousMessageManagerMock.getEligibleMessagesReturnValue = []

        priorityWaitStore = PriorityWaitStoreImpl(keyValueStorage: keyValueStore, logger: log)
        queueManager = QueueManager(
            keyValueStore: keyValueStore,
            gistQueueNetwork: gistQueueNetworkMock,
            inAppMessageManager: inAppMessageManagerMock,
            anonymousMessageManager: anonymousMessageManagerMock,
            inboxMessageCache: InboxMessageCacheManager(keyValueStore: keyValueStore, logger: log),
            visualInboxRepository: VisualInboxRepositoryFake(),
            priorityWaitStore: priorityWaitStore,
            logger: log
        )
    }

    func testFetchUserQueue_whenFreshResponseCarriesHeader_thenStoresItsWaits() async {
        stubResponse(statusCode: 200, body: body, headers: [PriorityWaits.headerName: #"{"high":0,"medium":1800,"low":3600}"#])

        _ = await fetchUserQueue()

        XCTAssertEqual(priorityWaitStore.state.waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testFetchUserQueue_whenNotModifiedReplaysCachedBody_thenStoresItsWaits() async {
        stubResponse(statusCode: 200, body: body, headers: [PriorityWaits.headerName: #"{"high":0,"medium":1800,"low":3600}"#])
        _ = await fetchUserQueue()

        stubResponse(statusCode: 304, body: Data(), headers: [PriorityWaits.headerName: #"{"high":0,"medium":900,"low":7200}"#])
        let result = await fetchUserQueue()

        XCTAssertEqual(try? result.get()?.map(\.queueId), ["q1"], "the 304 replays the cached body")
        XCTAssertEqual(priorityWaitStore.state.waits, PriorityWaits(high: 0, medium: 900, low: 7200))
    }

    func testFetchUserQueue_whenNotModifiedWithNoCachedBody_thenStoresItsWaits() async {
        stubResponse(statusCode: 304, body: Data(), headers: [PriorityWaits.headerName: #"{"high":0,"medium":1800,"low":3600}"#])

        let result = await fetchUserQueue()

        guard case .success(let messages) = result else {
            return XCTFail("expected success, got \(result)")
        }
        XCTAssertNil(messages, "no cached body, so no queue")
        XCTAssertEqual(priorityWaitStore.state.waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testFetchUserQueue_whenHeaderNameInMixedCase_thenStoresItsWaits() async {
        stubResponse(statusCode: 200, body: body, headers: ["x-Cio-PRIORITY-waits": #"{"high":0,"medium":1800,"low":3600}"#])

        _ = await fetchUserQueue()

        XCTAssertEqual(priorityWaitStore.state.waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testFetchUserQueue_whenFreshResponseHasNoHeader_thenStoresNoWaits() async {
        priorityWaitStore.setWaits(storedWaits)
        stubResponse(statusCode: 200, body: body, headers: ["x-gist-queue-polling-interval": "600"])

        _ = await fetchUserQueue()

        XCTAssertEqual(priorityWaitStore.state.waits, .none)
    }

    func testFetchUserQueue_whenNotModifiedHasNoHeader_thenStoresNoWaits() async {
        priorityWaitStore.setWaits(storedWaits)
        stubResponse(statusCode: 304, body: Data(), headers: [:])

        _ = await fetchUserQueue()

        XCTAssertEqual(priorityWaitStore.state.waits, .none)
    }

    func testFetchUserQueue_whenRequestFails_thenKeepsStoredWaits() async {
        priorityWaitStore.setWaits(storedWaits)
        gistQueueNetworkMock.requestClosure = { _, _, completion in
            completion(.failure(GistNetworkError.serverError))
        }

        let result = await fetchUserQueue()

        XCTAssertThrowsError(try result.get())
        XCTAssertEqual(priorityWaitStore.state.waits, storedWaits)
    }

    // A 200 whose body isn't JSON, such as a proxy's HTML page, is an error for the queue and for the waits.
    func testFetchUserQueue_whenFreshResponseBodyUnreadable_thenKeepsStoredWaits() async {
        priorityWaitStore.setWaits(storedWaits)
        stubResponse(statusCode: 200, body: Data("<html>blocked</html>".utf8), headers: [PriorityWaits.headerName: #"{"high":0,"medium":1800,"low":3600}"#])

        let result = await fetchUserQueue()

        XCTAssertThrowsError(try result.get())
        XCTAssertEqual(priorityWaitStore.state.waits, storedWaits)
    }

    func testFetchUserQueue_whenIdentityChangesInFlight_thenKeepsStoredWaits() async {
        priorityWaitStore.setWaits(storedWaits)
        stubResponse(
            statusCode: 200,
            body: body,
            headers: [PriorityWaits.headerName: #"{"high":0,"medium":1800,"low":3600}"#],
            switchingTo: InAppMessageState(userId: "user-b")
        )

        let result = await fetchUserQueue()

        XCTAssertThrowsError(try result.get()) { error in
            XCTAssertTrue(error is QueueFetchError, "expected the response to be discarded, got \(error)")
        }
        XCTAssertEqual(priorityWaitStore.state.waits, storedWaits)
    }

    func testFetchUserQueue_whenNoContent_thenKeepsStoredWaits() async {
        priorityWaitStore.setWaits(storedWaits)
        stubResponse(statusCode: 204, body: Data(), headers: [:])

        _ = await fetchUserQueue()

        XCTAssertEqual(priorityWaitStore.state.waits, storedWaits)
    }

    // The completion hands the messages on to be processed, so the waits must already be stored.
    func testFetchUserQueue_whenCompletionRuns_thenThatResponsesWaitsAlreadyStored() async {
        priorityWaitStore.setWaits(storedWaits)
        stubResponse(statusCode: 200, body: body, headers: [PriorityWaits.headerName: #"{"high":0,"medium":1800,"low":3600}"#])
        let store: PriorityWaitStoreImpl = priorityWaitStore
        inAppMessageManagerMock.underlyingState = user

        let waitsWhenMessagesArrive = await withCheckedContinuation { continuation in
            queueManager.fetchUserQueue(state: user) { _ in
                continuation.resume(returning: store.state.waits)
            }
        }

        XCTAssertEqual(waitsWhenMessagesArrive, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    // MARK: - Helpers

    /// - Parameter switchingTo: An identity that becomes current while the request is in flight.
    private func stubResponse(statusCode: Int, body: Data, headers: [String: String], switchingTo: InAppMessageState? = nil) {
        let manager: InAppMessageManagerMock = inAppMessageManagerMock
        gistQueueNetworkMock.requestClosure = { _, _, completion in
            if let switchingTo {
                manager.underlyingState = switchingTo
            }
            let response = HTTPURLResponse(
                url: URL(string: "https://example.com/api/v4/users")!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: headers
            )!
            completion(.success((body, response)))
        }
    }

    /// Requests the queue for `user`, who is the current identity when the request starts.
    private func fetchUserQueue() async -> Result<[Message]?, Error> {
        inAppMessageManagerMock.underlyingState = user
        return await withCheckedContinuation { continuation in
            queueManager.fetchUserQueue(state: user) { result in
                continuation.resume(returning: result)
            }
        }
    }
}
