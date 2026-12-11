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

        // Assert: A second start that took the early return never asks for a retry stream,
        // which every real start does before it spawns a connection task.
        XCTAssertEqual(retryHelperMock.createNewRetryStreamCallsCount, 1)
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

        // The first start is the connection attempt's.
        let timerStarted = signal("the heartbeat timer to start")
        heartbeatTimerMock.startTimerClosure = { [weak heartbeatTimerMock] _, _ in
            guard heartbeatTimerMock?.startTimerCallsCount == 2 else { return }
            timerStarted.fulfill()
        }

        // Action
        await sut.startConnection()

        // Send connectionOpen event
        continuation.yield(.connectionOpen)
        await fulfillment(of: [timerStarted], timeout: signalTimeout)

        // Clean up
        continuation.finish()

        // Assert
        XCTAssertEqual(heartbeatTimerMock.startTimerCallsCount, 2)
    }

    // An unanswered request times out on the heartbeat timer, and so does the retry's.
    func test_connectionAttempt_givenServerNeverAnswers_expectHeartbeatTimeoutSchedulesRetry() async {
        let (retryStream, retryContinuation) = AsyncStreamBackport.makeStream(of: (RetryDecision, UInt64).self)
        retryHelperMock.createNewRetryStreamReturnValue = retryStream
        let connections = StubConnections(onConnect: [])
        sseServiceMock.connectClosure = { _, connectionId in connections.connect(connectionId: connectionId) }

        let timerStarted = signal("the heartbeat timer to start")
        heartbeatTimerMock.startTimerClosure = { _, _ in timerStarted.fulfill() }
        let retryScheduled = signal("the retry to be scheduled")
        retryHelperMock.scheduleRetryClosure = { _, _ in retryScheduled.fulfill() }

        await sut.startConnection()
        await fulfillment(of: [timerStarted], timeout: signalTimeout)

        guard let timer = heartbeatTimerMock.startTimerReceivedArguments,
              let expire = heartbeatTimerMock.setCallbackReceivedArguments
        else {
            return XCTFail("Expected the heartbeat timer to be started with a callback set")
        }
        XCTAssertEqual(timer.timeoutSeconds, HeartbeatTimer.initialTimeoutSeconds)

        await expire(timer.generation)
        await fulfillment(of: [retryScheduled], timeout: signalTimeout)
        XCTAssertEqual(retryHelperMock.scheduleRetryReceivedArguments?.error, .timeoutError)

        let retryTimerStarted = signal("the retry's heartbeat timer to start")
        heartbeatTimerMock.startTimerClosure = { _, _ in retryTimerStarted.fulfill() }
        retryContinuation.yield((.retryNow(attemptCount: 1), timer.generation))
        await fulfillment(of: [retryTimerStarted], timeout: signalTimeout)

        XCTAssertEqual(heartbeatTimerMock.startTimerReceivedArguments?.timeoutSeconds, HeartbeatTimer.initialTimeoutSeconds)
        await sut.stopConnection()
        retryContinuation.finish()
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
        let retryHelper = HoldableRetryHelper(logger: loggerMock)
        let manager = makeManager(retryHelper: retryHelper)
        // Inverted: the connection would start in a task of its own, after the start returns.
        let connected = expectation(description: "a connection to start")
        connected.isInverted = true
        stubConnect(returning: AsyncStreamBackport.makeStream(of: SseEvent.self).stream) { connected.fulfill() }

        let startHeld = signal("the start to wait in its retry setup")
        await retryHelper.holdNextStreamRequest(onHeld: { startHeld.fulfill() })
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
        let retryHelper = HoldableRetryHelper(logger: loggerMock)
        let manager = makeManager(retryHelper: retryHelper)
        let (runningStream, runningContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        let runningStreamEnded = signal("the running connection's stream to end")
        runningContinuation.onTermination = { _ in runningStreamEnded.fulfill() }
        let connected = signal("the second start to connect")
        stubConnect(returning: runningStream) { connected.fulfill() }

        let firstStartHeld = signal("the first start to wait in its retry setup")
        await retryHelper.holdNextStreamRequest(onHeld: { firstStartHeld.fulfill() })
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

    // A stop can complete while a start awaits its heartbeat callback setup. The start must not connect once it
    // resumes, and the next start must connect.
    func test_startConnection_givenStopDuringHeartbeatSetup_expectOnlyNextStartConnects() async {
        let heartbeatTimer = HoldableHeartbeatTimer()
        let manager = makeManager(retryHelper: retryHelperMock, heartbeatTimer: heartbeatTimer)
        let connected = signal("a connection to start")
        let connections = StubConnections(onConnect: [connected])
        sseServiceMock.connectClosure = { _, connectionId in connections.connect(connectionId: connectionId) }

        let startHeld = signal("the start to wait in its heartbeat setup")
        await heartbeatTimer.holdNextSetCallback(onHeld: { startHeld.fulfill() })
        let stoppedStart = Task { await manager.startConnection() }
        await fulfillment(of: [startHeld], timeout: signalTimeout)
        await manager.stopConnection()
        await heartbeatTimer.releaseHeldSetCallback()
        await stoppedStart.value

        await manager.startConnection()
        await fulfillment(of: [connected], timeout: signalTimeout)

        XCTAssertEqual(connections.connectionIds, [2])
    }

    // A stop and a newer start can run while an older start is still setting up, as when identify restarts SSE. The
    // newer connection must keep reconnecting when the server closes its stream, both while the older start is past its
    // heartbeat setup but not done with its retry stream request, where it used to swap the retry collector, and after
    // the older start finishes.
    func test_serverClose_givenOlderStartStillSettingUp_expectNewerConnectionReconnects() async {
        let retryHelper = HoldableRetryHelper(logger: loggerMock)
        let heartbeatTimer = HoldableHeartbeatTimer()
        let manager = makeManager(retryHelper: retryHelper, heartbeatTimer: heartbeatTimer)
        let connects = (1 ... 3).map { signal("connect \($0)") }
        let connections = StubConnections(onConnect: connects)
        sseServiceMock.connectClosure = { _, connectionId in connections.connect(connectionId: connectionId) }

        let olderStartHeld = signal("the older start to wait in its heartbeat setup")
        await heartbeatTimer.holdNextSetCallback(onHeld: { olderStartHeld.fulfill() })
        let olderStart = Task { await manager.startConnection() }
        await fulfillment(of: [olderStartHeld], timeout: signalTimeout)
        await manager.stopConnection()
        await manager.startConnection()
        await fulfillment(of: [connects[0]], timeout: signalTimeout)

        let olderStartMovedOn = signal("the older start to wait before the retry helper, or give up")
        await retryHelper.holdNextStreamRequest(onHeld: { olderStartMovedOn.fulfill() })
        Task {
            await olderStart.value
            olderStartMovedOn.fulfill()
        }
        await heartbeatTimer.releaseHeldSetCallback()
        await fulfillment(of: [olderStartMovedOn], timeout: signalTimeout)
        connections.closeFromServer(1)
        await fulfillment(of: [connects[1]], timeout: signalTimeout)

        await retryHelper.releaseHeldCall()
        await olderStart.value
        connections.send(.connectionOpen, on: 2)
        connections.closeFromServer(2)
        await fulfillment(of: [connects[2]], timeout: signalTimeout)

        XCTAssertEqual(connections.connectionIds, [2, 2, 2])
    }

    // An older start can get its retry stream back from the helper after a stop and a newer start ran. It must leave
    // the newer connection's retry collector in place and owned by the manager: the newer connection's server close is
    // still retried, and a stop still cancels the collector, so a retry scheduled after the stop doesn't reconnect.
    func test_serverClose_givenOlderStartGetsRetryStreamLate_expectNewerConnectionRetriedUntilStopped() async {
        let retryHelper = HoldableRetryHelper(logger: loggerMock)
        let manager = makeManager(retryHelper: retryHelper)
        let connected = signal("the newer start to connect")
        let reconnected = signal("the newer connection to reconnect")
        // Inverted: a reconnect would start in a task of its own.
        let reconnectedAfterStop = expectation(description: "a reconnect after the stop")
        reconnectedAfterStop.isInverted = true
        let connections = StubConnections(onConnect: [connected, reconnected, reconnectedAfterStop])
        sseServiceMock.connectClosure = { _, connectionId in connections.connect(connectionId: connectionId) }

        let olderStartHeld = signal("the older start to wait for its retry stream")
        await retryHelper.holdNextStreamRequest(afterHelper: true, onHeld: { olderStartHeld.fulfill() })
        let olderStart = Task { await manager.startConnection() }
        await fulfillment(of: [olderStartHeld], timeout: signalTimeout)
        await manager.stopConnection()
        await manager.startConnection()
        await fulfillment(of: [connected], timeout: signalTimeout)
        await retryHelper.releaseHeldCall()
        await olderStart.value

        connections.closeFromServer(1)
        await fulfillment(of: [reconnected], timeout: signalTimeout)

        // The stop completes while the next close's retry is still on its way to the helper.
        let retryHeld = signal("the retry for the next close to wait before the retry helper")
        await retryHelper.holdNextScheduleRetry(onHeld: { retryHeld.fulfill() })
        connections.closeFromServer(2)
        await fulfillment(of: [retryHeld], timeout: signalTimeout)
        await manager.stopConnection()
        await retryHelper.releaseHeldCall()

        await fulfillment(of: [reconnectedAfterStop], timeout: 1)
    }

    private func makeManager(
        retryHelper: SseRetryHelperProtocol,
        heartbeatTimer: HeartbeatTimerProtocol? = nil
    ) -> SseConnectionManager {
        let manager = SseConnectionManager(
            logger: loggerMock,
            inAppMessageManager: inAppMessageManagerMock,
            queueManager: queueManager,
            sseService: sseServiceMock,
            retryHelper: retryHelper,
            heartbeatTimer: heartbeatTimer ?? heartbeatTimerMock
        )
        sut = manager
        // A connection left open keeps the manager and its tasks alive after the test.
        addTeardownBlock { await manager.stopConnection() }
        return manager
    }

    // MARK: - Server Event Tests

    func test_serverEvent_givenConnectedEvent_expectHeartbeatTimerStarted() async {
        // Setup
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        // The first start is the connection attempt's.
        let timerStarted = signal("the heartbeat timer to start")
        heartbeatTimerMock.startTimerClosure = { [weak heartbeatTimerMock] _, _ in
            guard heartbeatTimerMock?.startTimerCallsCount == 2 else { return }
            timerStarted.fulfill()
        }

        // Action
        await sut.startConnection()

        let serverEvent = ServerEvent(id: nil, type: "connected", data: "{}")
        continuation.yield(.serverEvent(serverEvent))
        await fulfillment(of: [timerStarted], timeout: signalTimeout)
        continuation.finish()

        // Assert
        XCTAssertEqual(heartbeatTimerMock.startTimerCallsCount, 2)
    }

    func test_serverEvent_givenHeartbeatEvent_expectHeartbeatTimerRestarted() async {
        // Setup
        let (stream, streamContinuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        sseServiceMock.connectReturnValue = stream

        // Set the closure before starting the connection to avoid a race condition where
        // startTimerCallsCount reaches 3 before the closure is assigned.
        let heartbeatTimerStartedThrice = XCTestExpectation(description: "Heartbeat timer started at least three times")
        heartbeatTimerMock.startTimerClosure = { [weak heartbeatTimerMock] _, _ in
            guard let mock = heartbeatTimerMock, mock.startTimerCallsCount == 3 else { return }
            heartbeatTimerStartedThrice.fulfill()
        }

        // Action
        await sut.startConnection()
        streamContinuation.yield(.connectionOpen)
        streamContinuation.yield(.serverEvent(ServerEvent(id: nil, type: "heartbeat", data: "{\"heartbeat\": 30}")))
        streamContinuation.finish()

        await fulfillment(of: [heartbeatTimerStartedThrice], timeout: signalTimeout)

        // Assert: Timer started for the connection attempt, connection open and again for heartbeat
        XCTAssertGreaterThanOrEqual(heartbeatTimerMock.startTimerCallsCount, 3)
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
        // The store drops the messages if another identity is current by the time they land.
        XCTAssertEqual(processActions.first?.action.streamKey, QueueFetchKey(state: inAppMessageManagerMock.underlyingState))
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
        XCTAssertEqual(inboxActions.first?.action.streamKey, QueueFetchKey(state: inAppMessageManagerMock.underlyingState))
        XCTAssertEqual(cachedQueueIds(.inbox), ["q-inbox"])
        XCTAssertEqual(cachedQueueIds(.inApp), [])
    }

    // An event from the previous user's stream, handled after another user identified, belongs to the previous user.
    func test_serverEvent_givenUserChangedWhileStreamOpen_expectNewUsersCachedBodyUnchanged() async {
        let streamKey = QueueFetchKey(state: inAppMessageManagerMock.underlyingState)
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
        // The dispatched inbox carries the stream's identity, not user-b's, so the store drops it too.
        let inboxStreamKeys = inAppMessageManagerMock.dispatchReceivedInvocations.compactMap { invocation -> QueueFetchKey? in
            if case .processInboxMessages = invocation.action { return invocation.action.streamKey }
            return nil
        }
        XCTAssertEqual(inboxStreamKeys, [streamKey].compactMap { $0 })
        XCTAssertNotEqual(streamKey, QueueFetchKey(state: newUser))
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

/// Forwards to a real `SseRetryHelper` and can hold a retry stream request or a scheduled retry open, so a test controls
/// what happens while the manager awaits it.
private actor HoldableRetryHelper: SseRetryHelperProtocol {
    private let helper: SseRetryHelper
    private var holdsNextStreamRequest = false
    private var holdsAfterHelper = false
    private var holdsNextScheduleRetry = false
    private var onHeld: (() -> Void)?
    private var heldCall: CheckedContinuation<Void, Never>?

    init(logger: Logger) {
        self.helper = SseRetryHelper(logger: logger)
    }

    /// Holds the next `createNewRetryStream(generation:)` until `releaseHeldCall()`, calling `onHeld` once it is held.
    /// It is held before it reaches the helper, or with `afterHelper`, after the helper has handled it.
    func holdNextStreamRequest(afterHelper: Bool = false, onHeld: @escaping () -> Void) {
        holdsNextStreamRequest = true
        holdsAfterHelper = afterHelper
        self.onHeld = onHeld
    }

    /// Holds the next `scheduleRetry` before it reaches the helper, until `releaseHeldCall()`.
    func holdNextScheduleRetry(onHeld: @escaping () -> Void) {
        holdsNextScheduleRetry = true
        self.onHeld = onHeld
    }

    /// Lets a held call finish, or stops holding the next one if none was held.
    func releaseHeldCall() {
        holdsNextStreamRequest = false
        holdsNextScheduleRetry = false
        heldCall?.resume()
        heldCall = nil
    }

    func createNewRetryStream(generation: UInt64) async -> AsyncStream<(RetryDecision, UInt64)>? {
        guard holdsNextStreamRequest else { return await helper.createNewRetryStream(generation: generation) }
        holdsNextStreamRequest = false
        if holdsAfterHelper {
            let stream = await helper.createNewRetryStream(generation: generation)
            await hold()
            return stream
        }
        await hold()
        return await helper.createNewRetryStream(generation: generation)
    }

    func scheduleRetry(error: SseError, generation: UInt64) async {
        if holdsNextScheduleRetry {
            holdsNextScheduleRetry = false
            await hold()
        }
        await helper.scheduleRetry(error: error, generation: generation)
    }

    func resetRetryState(generation: UInt64) async {
        await helper.resetRetryState(generation: generation)
    }

    private func hold() async {
        await withCheckedContinuation { continuation in
            heldCall = continuation
            onHeld?()
        }
    }
}

/// Hands out a new event stream for every connect, and keeps each one's continuation and connection ID for the test.
private final class StubConnections: @unchecked Sendable {
    private let lock = NSLock()
    private var continuations: [AsyncStream<SseEvent>.Continuation] = []
    private var ids: [UInt64] = []
    private let onConnect: [XCTestExpectation]

    /// `onConnect[n]` is fulfilled by the (n + 1)th connect.
    init(onConnect: [XCTestExpectation]) {
        self.onConnect = onConnect
    }

    var connectionIds: [UInt64] {
        lock.lock()
        defer { lock.unlock() }
        return ids
    }

    func connect(connectionId: UInt64) -> AsyncStream<SseEvent> {
        let (stream, continuation) = AsyncStreamBackport.makeStream(of: SseEvent.self)
        lock.lock()
        continuations.append(continuation)
        ids.append(connectionId)
        let count = ids.count
        lock.unlock()
        if count <= onConnect.count { onConnect[count - 1].fulfill() }
        return stream
    }

    /// The server ends the stream of the given connect (1-based) the way `SseService` reports it: a close, then the end.
    func closeFromServer(_ number: Int) {
        guard let continuation = continuation(number) else { return }
        continuation.yield(.connectionClosed)
        continuation.finish()
    }

    func send(_ event: SseEvent, on number: Int) {
        continuation(number)?.yield(event)
    }

    /// Fails the test instead of crashing the run when an earlier wait for that connect already failed.
    private func continuation(_ number: Int) -> AsyncStream<SseEvent>.Continuation? {
        lock.lock()
        defer { lock.unlock() }
        guard continuations.indices.contains(number - 1) else {
            XCTFail("There is no connect \(number)")
            return nil
        }
        return continuations[number - 1]
    }
}

/// Heartbeat timer that can hold a reset or the callback setup open, so a test controls what happens while the manager
/// awaits it.
private actor HoldableHeartbeatTimer: HeartbeatTimerProtocol {
    private var holdsNextReset = false
    private var onHeld: (() -> Void)?
    private var heldReset: CheckedContinuation<Void, Never>?
    private var onStartTimer: (() -> Void)?
    private var holdsNextSetCallback = false
    private var onSetCallbackHeld: (() -> Void)?
    private var heldSetCallback: CheckedContinuation<Void, Never>?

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

    /// Holds the next `setCallback` until `releaseHeldSetCallback()`, calling `onHeld` once it is held.
    func holdNextSetCallback(onHeld: @escaping () -> Void) {
        holdsNextSetCallback = true
        onSetCallbackHeld = onHeld
    }

    /// Lets a held `setCallback` finish, or stops holding the next one if none was held.
    func releaseHeldSetCallback() {
        holdsNextSetCallback = false
        heldSetCallback?.resume()
        heldSetCallback = nil
    }

    func setOnStartTimer(_ handler: @escaping () -> Void) {
        onStartTimer = handler
    }

    func setCallback(_ callback: @escaping (UInt64) async -> Void) async {
        guard holdsNextSetCallback else { return }
        holdsNextSetCallback = false
        await withCheckedContinuation { continuation in
            heldSetCallback = continuation
            onSetCallbackHeld?()
        }
    }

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
