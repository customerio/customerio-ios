@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInAppMocks
@testable import CioMessagingInApp
import Foundation
import SharedTests
import XCTest

/// Tests for `SseConnectionManager` actor.
class SseConnectionManagerTest: XCTestCase {
    private var loggerMock: LoggerMock!
    private var inAppMessageManagerMock: InAppMessageManagerMock!
    private var sseServiceMock: SseServiceProtocolMock!
    private var retryHelperMock: SseRetryHelperProtocolMock!
    private var heartbeatTimerMock: HeartbeatTimerProtocolMock!
    private var queueStore: InMemorySharedKeyValueStorage!
    private var queueManager: QueueManager!

    private var sut: SseConnectionManager!

    override func setUp() {
        super.setUp()
        loggerMock = LoggerMock()
        inAppMessageManagerMock = InAppMessageManagerMock()
        sseServiceMock = SseServiceProtocolMock()
        retryHelperMock = SseRetryHelperProtocolMock()
        heartbeatTimerMock = HeartbeatTimerProtocolMock()
        queueStore = InMemorySharedKeyValueStorage()
        queueManager = QueueManager(
            keyValueStore: queueStore,
            gistQueueNetwork: GistQueueNetworkMock(),
            inAppMessageManager: inAppMessageManagerMock,
            anonymousMessageManager: AnonymousMessageManagerMock(),
            inboxMessageCache: InboxMessageCacheManager(keyValueStore: queueStore, logger: loggerMock),
            visualInboxRepository: VisualInboxRepositoryFake(),
            logger: loggerMock
        )

        // Setup default mock state
        inAppMessageManagerMock.underlyingState = InAppMessageState(
            siteId: "test-site-id",
            dataCenter: "us",
            environment: .production,
            userId: "test-user"
        )
        // The last queue response cached for this user, before SSE delivers anything.
        queueStore.setData(Data(#"{"inAppMessages":[],"inboxMessages":[]}"#.utf8), forKey: .inAppUserQueueFetchCachedResponse)
        queueStore.setString(QueueFetchKey(state: inAppMessageManagerMock.underlyingState)?.cacheOwner, forKey: .inAppUserQueueFetchCachedResponseOwner)

        // Setup empty retry decision stream
        let (stream, _) = AsyncStreamBackport.makeStream(of: (RetryDecision, UInt64).self)
        retryHelperMock.createNewRetryStreamReturnValue = stream

        sut = SseConnectionManager(
            logger: loggerMock,
            inAppMessageManager: inAppMessageManagerMock,
            queueManager: queueManager,
            sseService: sseServiceMock,
            retryHelper: retryHelperMock,
            heartbeatTimer: heartbeatTimerMock
        )
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    /// Long enough that a loaded runner never trips it. A passing test returns as soon as the call it
    /// waits for happens, so this only bounds how long a broken test takes to fail.
    private let signalTimeout: TimeInterval = 10

    /// An expectation a mock hook fulfills when the call the test is waiting for happens.
    private func signal(_ description: String) -> XCTestExpectation {
        let signal = expectation(description: description)
        signal.assertForOverFulfill = false
        return signal
    }

    /// Makes `connect` return `stream` and runs `onConnect` on every call.
    private func stubConnect(returning stream: AsyncStream<SseEvent>, onConnect: @escaping () -> Void = {}) {
        sseServiceMock.connectClosure = { _, _ in
            onConnect()
            return stream
        }
    }

    /// Makes the in-app manager record dispatches like the real one and runs `onDispatch` on every call.
    private func stubDispatch(onDispatch: @escaping (InAppMessageAction) -> Void = { _ in }) {
        inAppMessageManagerMock.dispatchClosure = { action, _ in
            onDispatch(action)
            return Task {}
        }
    }

    private func isSseDisabled(_ action: InAppMessageAction) -> Bool {
        if case .setSseEnabled(enabled: false) = action { return true }
        return false
    }

    private var sseDisabledDispatchCount: Int {
        inAppMessageManagerMock.dispatchReceivedInvocations.filter { isSseDisabled($0.action) }.count
    }

    // MARK: - Start Connection Tests

    func test_startConnection_expectSseServiceConnectCalled() async {
        // Setup: SSE service returns a stream that completes immediately
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let connected = signal("the SSE service to connect")
        stubConnect(returning: stream) { connected.fulfill() }
        continuation.finish()

        // Action
        await sut.startConnection()

        await fulfillment(of: [connected], timeout: signalTimeout)

        // Assert
        XCTAssertTrue(sseServiceMock.connectCalled)
        XCTAssertEqual(sseServiceMock.connectCallsCount, 1)
    }

    func test_startConnection_givenAlreadyConnecting_expectNoSecondConnect() async {
        // Setup: SSE service returns a stream that doesn't complete (simulating ongoing connection)
        let (stream, _) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let firstConnect = signal("the first SSE connection")
        stubConnect(returning: stream) { firstConnect.fulfill() }

        // Action: Start connection twice
        await sut.startConnection()

        await fulfillment(of: [firstConnect], timeout: signalTimeout)

        await sut.startConnection()

        // Assert: A second start that took the early return never reaches `setActiveGeneration`,
        // which every real start calls before it spawns a connection task.
        XCTAssertEqual(retryHelperMock.setActiveGenerationCallsCount, 1)
        XCTAssertEqual(sseServiceMock.connectCallsCount, 1)
    }

    func test_startConnection_expectHeartbeatCallbackSet() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream
        continuation.finish()

        // Action: the callback is set inside `startConnection()`, so it is set once that returns.
        await sut.startConnection()

        // Assert
        XCTAssertTrue(heartbeatTimerMock.setCallbackCalled)
    }

    // MARK: - Stop Connection Tests

    func test_stopConnection_expectSseServiceDisconnectCalled() async {
        // Setup: Start a connection first
        let (stream, _) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let connected = signal("the SSE service to connect")
        stubConnect(returning: stream) { connected.fulfill() }

        await sut.startConnection()
        await fulfillment(of: [connected], timeout: signalTimeout)

        // Action
        await sut.stopConnection()

        // Assert
        XCTAssertTrue(sseServiceMock.disconnectCalled)
    }

    func test_stopConnection_expectRetryStateReset() async {
        // Setup
        let (stream, _) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let connected = signal("the SSE service to connect")
        stubConnect(returning: stream) { connected.fulfill() }

        await sut.startConnection()
        await fulfillment(of: [connected], timeout: signalTimeout)

        // Action
        await sut.stopConnection()

        // Assert
        XCTAssertTrue(retryHelperMock.resetRetryStateCalled)
    }

    func test_stopConnection_expectHeartbeatTimerReset() async {
        // Setup
        let (stream, _) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let connected = signal("the SSE service to connect")
        stubConnect(returning: stream) { connected.fulfill() }

        await sut.startConnection()
        await fulfillment(of: [connected], timeout: signalTimeout)

        // Action
        await sut.stopConnection()

        // Assert
        XCTAssertTrue(heartbeatTimerMock.resetCalled)
    }

    // MARK: - Connection Events Tests

    func test_connectionOpen_expectHeartbeatTimerStarted() async {
        // Setup: SSE service returns connectionOpen event
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let timerStarted = signal("the heartbeat timer to start")
        heartbeatTimerMock.startTimerClosure = { _, _ in timerStarted.fulfill() }

        // Action
        await sut.startConnection()

        // Send connectionOpen event
        continuation.yield(.connectionOpen)
        await fulfillment(of: [timerStarted], timeout: signalTimeout)

        // Clean up
        continuation.finish()

        // Assert
        XCTAssertTrue(heartbeatTimerMock.startTimerCalled)
    }

    // The hook must fire on the SERVER's `connected` event only. setupSuccessfulConnection also runs
    // for the transport `.connectionOpen`, which arrives first, so hooking it there would fire twice
    // and start the first backfill before the server had confirmed anything.
    func test_openThenConnected_expectConnectionConfirmedExactlyOnce() async {
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let counter = ConfirmationCounter()
        await sut.setOnConnectionConfirmed { counter.increment() }
        let streamEnded = signal("the event stream to finish")
        heartbeatTimerMock.resetClosure = { _ in streamEnded.fulfill() }

        await sut.startConnection()
        continuation.yield(.connectionOpen)
        continuation.yield(.serverEvent(ServerEvent(id: nil, type: "connected", data: "")))
        continuation.finish()
        await fulfillment(of: [streamEnded], timeout: signalTimeout)

        XCTAssertEqual(counter.value, 1)
    }

    func test_transportOpenOnly_expectNoConnectionConfirmed() async {
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let counter = ConfirmationCounter()
        await sut.setOnConnectionConfirmed { counter.increment() }
        let streamEnded = signal("the event stream to finish")
        heartbeatTimerMock.resetClosure = { _ in streamEnded.fulfill() }

        await sut.startConnection()
        continuation.yield(.connectionOpen)
        continuation.finish()
        await fulfillment(of: [streamEnded], timeout: signalTimeout)

        // Transport open alone is not confirmation: nothing should be backfilled yet.
        XCTAssertEqual(counter.value, 0)
    }

    func test_connectionOpen_expectRetryStateReset() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let retryStateReset = signal("the retry state to reset")
        retryHelperMock.resetRetryStateClosure = { _ in retryStateReset.fulfill() }

        // Action
        await sut.startConnection()
        continuation.yield(.connectionOpen)
        await fulfillment(of: [retryStateReset], timeout: signalTimeout)
        continuation.finish()

        // Assert
        XCTAssertTrue(retryHelperMock.resetRetryStateCalled)
    }

    func test_connectionFailed_givenRetryableError_expectRetryScheduled() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let retryScheduled = signal("the retry to be scheduled")
        retryHelperMock.scheduleRetryClosure = { _, _ in retryScheduled.fulfill() }

        // Action
        await sut.startConnection()

        let error = SseError.networkError(message: "Connection failed", underlyingError: nil)
        continuation.yield(.connectionFailed(error))
        await fulfillment(of: [retryScheduled], timeout: signalTimeout)
        continuation.finish()

        // Assert
        XCTAssertTrue(retryHelperMock.scheduleRetryCalled)
        XCTAssertEqual(retryHelperMock.scheduleRetryReceivedArguments?.error, error)
    }

    func test_connectionFailed_expectHeartbeatTimerReset() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let timerReset = signal("the heartbeat timer to reset")
        heartbeatTimerMock.resetClosure = { _ in timerReset.fulfill() }

        // Action
        await sut.startConnection()
        continuation.yield(.connectionFailed(.networkError(message: "Error", underlyingError: nil)))
        await fulfillment(of: [timerReset], timeout: signalTimeout)
        continuation.finish()

        // Assert
        XCTAssertTrue(heartbeatTimerMock.resetCalled)
    }

    func test_connectionClosed_expectHeartbeatTimerReset() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let timerReset = signal("the heartbeat timer to reset")
        heartbeatTimerMock.resetClosure = { _ in timerReset.fulfill() }

        // Action
        await sut.startConnection()
        continuation.yield(.connectionClosed)
        await fulfillment(of: [timerReset], timeout: signalTimeout)
        continuation.finish()

        // Assert
        XCTAssertTrue(heartbeatTimerMock.resetCalled)
    }

    // A stream that fails while open, such as from a network error, reports `.connectionFailed` and then
    // `.connectionClosed`. The failure schedules a retry. If the retry starts the
    // replacement connection while the close is still being handled, the close must not mark the replacement
    // disconnected, or a failure of the replacement is ignored and never retried.
    func test_connectionClosedAfterFailure_givenRetryStartsDuringClose_expectReplacementFailureRetried() async {
        let (retryStream, retryContinuation) = AsyncStreamBackport.makeStream(of: (RetryDecision, UInt64).self)
        retryHelperMock.createNewRetryStreamReturnValue = retryStream
        let heartbeatTimer = HoldableHeartbeatTimer()

        let (firstStream, firstContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let (replacementStream, replacementContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let replacementConnected = signal("the replacement connection to start")
        // The mocks are captured weakly: each one stores the closure, so capturing the test case or the mock
        // itself would keep it alive after the test.
        let sseService: SseServiceProtocolMock = sseServiceMock
        sseServiceMock.connectClosure = { [weak sseService] _, _ in
            guard let sseService = sseService, sseService.connectCallsCount > 1 else { return firstStream }
            replacementConnected.fulfill()
            return replacementStream
        }
        let firstStreamEnded = signal("the first stream to end")
        firstContinuation.onTermination = { _ in firstStreamEnded.fulfill() }

        let firstFailureScheduled = signal("a retry for the first failure")
        let replacementFailureScheduled = signal("a retry for the replacement's failure")
        let retryHelper: SseRetryHelperProtocolMock = retryHelperMock
        retryHelperMock.scheduleRetryClosure = { [weak retryHelper] _, _ in
            guard let retryHelper = retryHelper else { return }
            if retryHelper.scheduleRetryCallsCount == 1 { firstFailureScheduled.fulfill() }
            if retryHelper.scheduleRetryCallsCount == 2 { replacementFailureScheduled.fulfill() }
        }

        sut = SseConnectionManager(
            logger: loggerMock,
            inAppMessageManager: inAppMessageManagerMock,
            queueManager: queueManager,
            sseService: sseServiceMock,
            retryHelper: retryHelperMock,
            heartbeatTimer: heartbeatTimer
        )

        await sut.startConnection()
        firstContinuation.yield(.connectionOpen)
        firstContinuation.yield(.connectionFailed(.networkError(message: "Connection lost", underlyingError: nil)))
        await fulfillment(of: [firstFailureScheduled], timeout: signalTimeout)

        // Hold the manager in the next heartbeat reset, if handling the close awaits one. A heartbeat event
        // after the close shows the close was handled without one.
        let closeHandled = signal("the close to be handled or held")
        await heartbeatTimer.holdNextReset(onHeld: { closeHandled.fulfill() })
        await heartbeatTimer.setOnStartTimer { closeHandled.fulfill() }
        firstContinuation.yield(.connectionClosed)
        firstContinuation.yield(.serverEvent(ServerEvent(id: nil, type: "heartbeat", data: "{\"heartbeat\": 30}")))
        await fulfillment(of: [closeHandled], timeout: signalTimeout)

        // The retry starts the replacement while the close is held, then the close finishes.
        retryContinuation.yield((.retryNow(attemptCount: 1), 1))
        await fulfillment(of: [replacementConnected], timeout: signalTimeout)
        await heartbeatTimer.releaseHeldReset()
        await fulfillment(of: [firstStreamEnded], timeout: signalTimeout)

        replacementContinuation.yield(.connectionFailed(.serverError(message: "Unavailable", responseCode: 503, shouldRetry: true)))
        await fulfillment(of: [replacementFailureScheduled], timeout: signalTimeout)

        XCTAssertEqual(retryHelperMock.scheduleRetryCallsCount, 2)
        replacementContinuation.finish()
        retryContinuation.finish()
    }

    // A stop can run while a start awaits its retry setup. That start must not connect once it resumes.
    func test_startConnection_givenStopDuringSetup_expectNoConnect() async {
        let retryHelper = HoldableRetryHelper()
        let manager = makeManager(retryHelper: retryHelper)
        // Inverted: the connection would start in a task of its own, after the start returns.
        let connected = expectation(description: "a connection to start")
        connected.isInverted = true
        stubConnect(returning: AsyncStreamBackport.makeStream(of: SseEvent.self).stream) { connected.fulfill() }

        let startHeld = signal("the start to wait in its retry setup")
        await retryHelper.holdNextSetActiveGeneration(onHeld: { startHeld.fulfill() })
        let start = Task { await manager.startConnection() }
        await fulfillment(of: [startHeld], timeout: signalTimeout)

        await manager.stopConnection()
        await retryHelper.releaseHeldCall()
        await start.value

        await fulfillment(of: [connected], timeout: 1)
    }

    // A stop and a second start can run while the first start awaits its retry setup. The first start must not
    // replace the second start's stream task once it resumes, or a later stop leaves the running connection going.
    func test_stopConnection_givenOverlappingStarts_expectRunningConnectionStopped() async {
        let retryHelper = HoldableRetryHelper()
        let manager = makeManager(retryHelper: retryHelper)
        let (runningStream, runningContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let runningStreamEnded = signal("the running connection's stream to end")
        runningContinuation.onTermination = { _ in runningStreamEnded.fulfill() }
        let connected = signal("the second start to connect")
        stubConnect(returning: runningStream) { connected.fulfill() }

        let firstStartHeld = signal("the first start to wait in its retry setup")
        await retryHelper.holdNextSetActiveGeneration(onHeld: { firstStartHeld.fulfill() })
        let firstStart = Task { await manager.startConnection() }
        await fulfillment(of: [firstStartHeld], timeout: signalTimeout)

        await manager.stopConnection()
        await manager.startConnection()
        await fulfillment(of: [connected], timeout: signalTimeout)
        await retryHelper.releaseHeldCall()
        await firstStart.value

        await manager.stopConnection()
        await fulfillment(of: [runningStreamEnded], timeout: signalTimeout)
    }

    private func makeManager(retryHelper: SseRetryHelperProtocol) -> SseConnectionManager {
        let manager = SseConnectionManager(
            logger: loggerMock,
            inAppMessageManager: inAppMessageManagerMock,
            queueManager: queueManager,
            sseService: sseServiceMock,
            retryHelper: retryHelper,
            heartbeatTimer: heartbeatTimerMock
        )
        sut = manager
        return manager
    }

    // MARK: - Server Event Tests

    func test_serverEvent_givenConnectedEvent_expectHeartbeatTimerStarted() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        let timerStarted = signal("the heartbeat timer to start")
        heartbeatTimerMock.startTimerClosure = { _, _ in timerStarted.fulfill() }

        // Action
        await sut.startConnection()

        let serverEvent = ServerEvent(id: nil, type: "connected", data: "{}")
        continuation.yield(.serverEvent(serverEvent))
        await fulfillment(of: [timerStarted], timeout: signalTimeout)
        continuation.finish()

        // Assert
        XCTAssertTrue(heartbeatTimerMock.startTimerCalled)
    }

    func test_serverEvent_givenHeartbeatEvent_expectHeartbeatTimerRestarted() async {
        // Setup
        let (stream, streamContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        // Set the closure before starting the connection to avoid a race condition where
        // startTimerCallsCount reaches 2 before the closure is assigned.
        let heartbeatTimerStartedTwice = XCTestExpectation(description: "Heartbeat timer started at least twice")
        heartbeatTimerMock.startTimerClosure = { [weak heartbeatTimerMock] _, _ in
            guard let mock = heartbeatTimerMock, mock.startTimerCallsCount == 2 else { return }
            heartbeatTimerStartedTwice.fulfill()
        }

        // Action
        await sut.startConnection()
        streamContinuation.yield(.connectionOpen)
        streamContinuation.yield(.serverEvent(ServerEvent(id: nil, type: "heartbeat", data: "{\"heartbeat\": 30}")))
        streamContinuation.finish()

        await fulfillment(of: [heartbeatTimerStartedTwice], timeout: signalTimeout)

        // Assert: Timer started for connection open and again for heartbeat
        XCTAssertGreaterThanOrEqual(heartbeatTimerMock.startTimerCallsCount, 2)
    }

    func test_serverEvent_givenMessagesEvent_expectMessagesDispatched() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        stubDispatch()
        let streamEnded = signal("the event stream to finish")
        heartbeatTimerMock.resetClosure = { _ in streamEnded.fulfill() }

        // Action
        await sut.startConnection()

        // Create a valid messages event with proper JSON
        let messagesJson = """
        [{"queueId": "q1", "priority": 1, "messageId": "m1"}]
        """
        let messagesEvent = ServerEvent(id: nil, type: "messages", data: messagesJson)
        continuation.yield(.serverEvent(messagesEvent))
        continuation.finish()
        await fulfillment(of: [streamEnded], timeout: signalTimeout)

        // Assert: Check if processMessageQueue action was dispatched
        let processActions = inAppMessageManagerMock.dispatchReceivedInvocations.filter {
            if case .processMessageQueue = $0.action { return true }
            return false
        }
        XCTAssertEqual(processActions.count, 1)
        XCTAssertEqual(cachedQueueIds(.inApp), ["q1"])
    }

    func test_serverEvent_givenInboxMessagesEvent_expectInboxMessagesDispatchedAndCached() async {
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        stubDispatch()
        let streamEnded = signal("the event stream to finish")
        heartbeatTimerMock.resetClosure = { _ in streamEnded.fulfill() }

        await sut.startConnection()

        let inboxJson = #"[{"queueId":"q-inbox","sentAt":"2026-11-25T07:07:31.000Z","topics":["cio_inbox"]}]"#
        continuation.yield(.serverEvent(ServerEvent(id: nil, type: "inbox_messages", data: inboxJson)))
        continuation.finish()
        await fulfillment(of: [streamEnded], timeout: signalTimeout)

        let inboxActions = inAppMessageManagerMock.dispatchReceivedInvocations.filter {
            if case .processInboxMessages = $0.action { return true }
            return false
        }
        XCTAssertEqual(inboxActions.count, 1)
        XCTAssertEqual(cachedQueueIds(.inbox), ["q-inbox"])
        XCTAssertEqual(cachedQueueIds(.inApp), [])
    }

    // An event from the previous user's stream, handled after another user identified, belongs to the previous user.
    func test_serverEvent_givenUserChangedWhileStreamOpen_expectNewUsersCachedBodyUnchanged() async {
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let connected = signal("the SSE service to connect")
        stubConnect(returning: stream) { connected.fulfill() }
        stubDispatch()
        let streamEnded = signal("the event stream to finish")
        heartbeatTimerMock.resetClosure = { _ in streamEnded.fulfill() }

        await sut.startConnection()
        await fulfillment(of: [connected], timeout: signalTimeout)

        let newUser = InAppMessageState(siteId: "test-site-id", dataCenter: "us", environment: .production, userId: "user-b")
        inAppMessageManagerMock.underlyingState = newUser
        let newUsersBody = Data(#"{"inAppMessages":[],"inboxMessages":[{"queueId":"q-b","sentAt":"2026-11-25T07:07:31.000Z","topics":["cio_inbox"]}]}"#.utf8)
        queueStore.setData(newUsersBody, forKey: .inAppUserQueueFetchCachedResponse)
        queueStore.setString(QueueFetchKey(state: newUser)?.cacheOwner, forKey: .inAppUserQueueFetchCachedResponseOwner)

        let inboxJson = #"[{"queueId":"q-a","sentAt":"2026-11-25T07:07:31.000Z","topics":["cio_inbox"]}]"#
        continuation.yield(.serverEvent(ServerEvent(id: nil, type: "inbox_messages", data: inboxJson)))
        continuation.finish()
        await fulfillment(of: [streamEnded], timeout: signalTimeout)

        XCTAssertEqual(cachedQueueIds(.inbox), ["q-b"])
        XCTAssertEqual(queueStore.string(.inAppUserQueueFetchCachedResponseOwner), "identified:user-b")
    }

    /// Queue ids in `list` of the cached queue body, the one the next 304 replays.
    private func cachedQueueIds(_ list: QueueMessageList) -> [String]? {
        guard let data = queueStore.data(.inAppUserQueueFetchCachedResponse),
              let body = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let messages = body[list.rawValue] as? [[String: Any]]
        else { return nil }
        return messages.compactMap { $0["queueId"] as? String }
    }

    // MARK: - Retry Decision Tests

    func test_retryDecision_givenMaxRetriesReached_expectFallbackToPolling() async {
        // Setup: Create a stream we can emit retry decisions on
        let (retryStream, retryContinuation) = AsyncStreamBackport.makeStream(of: (RetryDecision, UInt64).self)
        retryHelperMock.createNewRetryStreamReturnValue = retryStream

        let (sseStream, sseContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let sentinelConnect = signal("the connection started by the sentinel retry decision")
        stubConnect(returning: sseStream) { [self] in
            if sseServiceMock.connectCallsCount == 2 { sentinelConnect.fulfill() }
        }

        let sseDisabled = signal("SSE to be disabled")
        stubDispatch { [self] action in
            if isSseDisabled(action) { sseDisabled.fulfill() }
        }

        // Create a fresh SUT with the mocked retry stream
        sut = SseConnectionManager(
            logger: loggerMock,
            inAppMessageManager: inAppMessageManagerMock,
            queueManager: queueManager,
            sseService: sseServiceMock,
            retryHelper: retryHelperMock,
            heartbeatTimer: heartbeatTimerMock
        )

        // Action
        await sut.startConnection()

        // Emit maxRetriesReached decision (with generation 1)
        retryContinuation.yield((.maxRetriesReached, 1))
        await fulfillment(of: [sseDisabled], timeout: signalTimeout)

        // Decisions are handled one at a time, in order. Once this sentinel decision has started a new
        // connection, a duplicate dispatch from the decision above would already have happened.
        // This relies on the manager still acting on retry decisions after a full failure; if that
        // changes, this wait times out on the sentinel connect instead of failing on the count.
        retryContinuation.yield((.retryNow(attemptCount: 1), 1))
        await fulfillment(of: [sentinelConnect], timeout: signalTimeout)

        // Clean up
        sseContinuation.finish()
        retryContinuation.finish()

        // Assert: Check that SSE was disabled (fallback to polling)
        XCTAssertEqual(sseDisabledDispatchCount, 1)
    }

    func test_retryDecision_givenRetryNotPossible_expectFallbackToPolling() async {
        // Setup
        let (retryStream, retryContinuation) = AsyncStreamBackport.makeStream(of: (RetryDecision, UInt64).self)
        retryHelperMock.createNewRetryStreamReturnValue = retryStream

        let (sseStream, sseContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let sentinelConnect = signal("the connection started by the sentinel retry decision")
        stubConnect(returning: sseStream) { [self] in
            if sseServiceMock.connectCallsCount == 2 { sentinelConnect.fulfill() }
        }

        let sseDisabled = signal("SSE to be disabled")
        stubDispatch { [self] action in
            if isSseDisabled(action) { sseDisabled.fulfill() }
        }

        sut = SseConnectionManager(
            logger: loggerMock,
            inAppMessageManager: inAppMessageManagerMock,
            queueManager: queueManager,
            sseService: sseServiceMock,
            retryHelper: retryHelperMock,
            heartbeatTimer: heartbeatTimerMock
        )

        // Action
        await sut.startConnection()

        retryContinuation.yield((.retryNotPossible, 1))
        await fulfillment(of: [sseDisabled], timeout: signalTimeout)

        // Decisions are handled one at a time, in order. Once this sentinel decision has started a new
        // connection, a duplicate dispatch from the decision above would already have happened.
        // This relies on the manager still acting on retry decisions after a full failure; if that
        // changes, this wait times out on the sentinel connect instead of failing on the count.
        retryContinuation.yield((.retryNow(attemptCount: 1), 1))
        await fulfillment(of: [sentinelConnect], timeout: signalTimeout)

        sseContinuation.finish()
        retryContinuation.finish()

        // Assert
        XCTAssertEqual(sseDisabledDispatchCount, 1)
    }
}

/// Counts hook invocations from a `@Sendable` closure. A plain captured `var` is not usable there.
private final class ConfirmationCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    func increment() {
        lock.lock()
        defer { lock.unlock() }
        count += 1
    }
}

/// Retry helper that can hold `setActiveGeneration` open, so a test controls what happens while a start awaits it.
private actor HoldableRetryHelper: SseRetryHelperProtocol {
    private var holdsNextSetActiveGeneration = false
    private var onHeld: (() -> Void)?
    private var heldCall: CheckedContinuation<Void, Never>?

    /// Holds the next `setActiveGeneration` until `releaseHeldCall()`, calling `onHeld` once it is held.
    func holdNextSetActiveGeneration(onHeld: @escaping () -> Void) {
        holdsNextSetActiveGeneration = true
        self.onHeld = onHeld
    }

    func releaseHeldCall() {
        heldCall?.resume()
        heldCall = nil
    }

    func createNewRetryStream() -> AsyncStream<(RetryDecision, UInt64)> {
        AsyncStreamBackport.makeStream(of: (RetryDecision, UInt64).self).stream
    }

    func setActiveGeneration(_ generation: UInt64) async {
        guard holdsNextSetActiveGeneration else { return }
        holdsNextSetActiveGeneration = false
        await withCheckedContinuation { continuation in
            heldCall = continuation
            onHeld?()
        }
    }

    func scheduleRetry(error: SseError, generation: UInt64) {}

    func resetRetryState(generation: UInt64) {}
}

/// Heartbeat timer that can hold a reset open, so a test controls what happens while the manager awaits it.
private actor HoldableHeartbeatTimer: HeartbeatTimerProtocol {
    private var holdsNextReset = false
    private var onHeld: (() -> Void)?
    private var heldReset: CheckedContinuation<Void, Never>?
    private var onStartTimer: (() -> Void)?

    /// Holds the next reset until `releaseHeldReset()`, calling `onHeld` once it is held.
    func holdNextReset(onHeld: @escaping () -> Void) {
        holdsNextReset = true
        self.onHeld = onHeld
    }

    /// Lets a held reset finish, or stops holding the next one if none was held.
    func releaseHeldReset() {
        holdsNextReset = false
        heldReset?.resume()
        heldReset = nil
    }

    func setOnStartTimer(_ handler: @escaping () -> Void) {
        onStartTimer = handler
    }

    func setCallback(_ callback: @escaping (UInt64) async -> Void) {}

    func startTimer(timeoutSeconds: TimeInterval, generation: UInt64) {
        onStartTimer?()
    }

    func reset(generation: UInt64) async {
        guard holdsNextReset else { return }
        holdsNextReset = false
        await withCheckedContinuation { continuation in
            heldReset = continuation
            onHeld?()
        }
    }
}
