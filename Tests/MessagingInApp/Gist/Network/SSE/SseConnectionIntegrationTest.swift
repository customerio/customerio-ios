@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import Foundation
import SharedTests
import XCTest

/// Runs the real `SseService` and LDSwiftEventSource, mostly through `SseConnectionManager`, with a stub server in
/// place of the network.
///
/// LDSwiftEventSource 3.4.0 changed how a server-closed stream is reported: 3.3.x only calls `onClosed`, 3.4.x calls
/// the connection error handler first. Package.swift allows both, so run these tests against each (pin the
/// resolved version) when changing the SSE path or the allowed range.
class SseConnectionIntegrationTest: UnitTest {
    /// Longer than LDSwiftEventSource's own first reconnect delay (1 to 2 seconds), so a reconnect the library
    /// makes by itself, instead of through `SseRetryHelper`, shows up as an extra request.
    private let libraryReconnectWindow: TimeInterval = 3
    private let signalTimeout: TimeInterval = 10

    private var server: StubSseServer.Handle!
    private var retryHelper: RecordingRetryHelper!
    private var heartbeatTimerMock: HeartbeatTimerProtocolMock!
    private var inAppMessageManagerMock: InAppMessageManagerMock!
    private var sut: SseConnectionManager!

    override func setUp() {
        super.setUp()

        // A user of its own per test, so a request left over from another test is never counted here.
        let userId = "sse-integration-\(UUID().uuidString)"
        server = StubSseServer.start(acceptingUserId: userId)

        inAppMessageManagerMock = InAppMessageManagerMock()
        inAppMessageManagerMock.underlyingState = InAppMessageState(
            siteId: "test-site-id",
            dataCenter: "us",
            environment: .production,
            userId: userId
        )
        inAppMessageManagerMock.dispatchClosure = { _, _ in Task {} }

        heartbeatTimerMock = HeartbeatTimerProtocolMock()
        retryHelper = RecordingRetryHelper(logger: log)
    }

    override func tearDown() async throws {
        await sut?.stopConnection()
        sut = nil
        StubSseServer.stop()
        try await super.tearDown()
    }

    private func makeSseService(logger: Logger? = nil) -> SseService {
        let sessionConfiguration = URLSessionConfiguration.ephemeral
        sessionConfiguration.protocolClasses = [StubSseServer.self]
        return SseService(logger: logger ?? log, urlSessionConfiguration: sessionConfiguration)
    }

    private func makeConnectionManager(logger: Logger? = nil) {
        let logger = logger ?? log
        let queueStore = InMemorySharedKeyValueStorage()
        let queueManager = QueueManager(
            keyValueStore: queueStore,
            gistQueueNetwork: GistQueueNetworkMock(),
            inAppMessageManager: inAppMessageManagerMock,
            anonymousMessageManager: AnonymousMessageManagerMock(),
            inboxMessageCache: InboxMessageCacheManager(keyValueStore: queueStore, logger: logger),
            visualInboxRepository: VisualInboxRepositoryFake(),
            logger: logger
        )
        sut = SseConnectionManager(
            logger: logger,
            inAppMessageManager: inAppMessageManagerMock,
            queueManager: queueManager,
            sseService: makeSseService(logger: logger),
            retryHelper: retryHelper,
            heartbeatTimer: heartbeatTimerMock
        )
    }

    private func signal(_ description: String) -> XCTestExpectation {
        let signal = expectation(description: description)
        signal.assertForOverFulfill = false
        return signal
    }

    /// The second timer start is the stream opening.
    private func signalOnStreamOpen() -> XCTestExpectation {
        let opened = signal("the connection to be established")
        heartbeatTimerMock.startTimerClosure = { [weak heartbeatTimerMock] _, _ in
            guard heartbeatTimerMock?.startTimerCallsCount == 2 else { return }
            opened.fulfill()
        }
        return opened
    }

    private func waitOutLibraryReconnectWindow() async throws {
        try await Task.sleep(nanoseconds: UInt64(libraryReconnectWindow * 1000000000))
    }

    // MARK: - Server close

    func test_serverClosesOpenStream_expectOneRetryThroughRetryHelper() async throws {
        makeConnectionManager()
        let connected = signalOnStreamOpen()

        await sut.startConnection()
        let firstConnection = try await server.waitForConnection(1, timeout: signalTimeout)
        firstConnection.open()
        await fulfillment(of: [connected], timeout: signalTimeout)

        // The server ends the stream cleanly: an end of stream with no error.
        firstConnection.close()

        let secondConnection = try await server.waitForConnection(2, timeout: signalTimeout)
        secondConnection.open()
        try await waitOutLibraryReconnectWindow()

        XCTAssertEqual(server.connectionCount, 2)
        let retries = await retryHelper.scheduledRetries
        XCTAssertEqual(retries.count, 1)
        XCTAssertEqual(retries.first?.shouldRetry, true)
    }

    func test_serverClosesOpenStream_expectNoErrorLogged() async throws {
        let loggerMock = LoggerMock()
        makeConnectionManager(logger: loggerMock)
        let connected = signalOnStreamOpen()

        await sut.startConnection()
        let firstConnection = try await server.waitForConnection(1, timeout: signalTimeout)
        firstConnection.open()
        await fulfillment(of: [connected], timeout: signalTimeout)

        firstConnection.close()

        let secondConnection = try await server.waitForConnection(2, timeout: signalTimeout)
        secondConnection.open()

        XCTAssertEqual(loggerMock.errorCallsCount, 0, "\(loggerMock.errorReceivedInvocations.map(\.message))")
    }

    // MARK: - Replacing a connection

    // A retry can start the replacement before the previous stream has ended. On LDSwiftEventSource 3.3.x,
    // `onClosed` hands the close to the manager before it finishes the stream, so the manager can handle the
    // close and connect again in between. The previous EventSource must still be stopped: otherwise its request
    // stays open, and 3.3.x reconnects it by itself once the server ends it.
    func test_connect_givenPreviousStreamNotEnded_expectPreviousEventSourceStopped() async throws {
        let sseService = makeSseService()
        addTeardownBlock { await sseService.disconnect(connectionId: 1) }
        let state = inAppMessageManagerMock.underlyingState!

        let firstStream = await sseService.connect(state: state, connectionId: 1)
        let firstOpened = signal("the first stream to open")
        // Holds the first stream open, the way the manager's stream task does while it handles an event.
        let firstStreamConsumer = Task {
            for await event in firstStream where event == .connectionOpen {
                firstOpened.fulfill()
            }
        }
        addTeardownBlock { firstStreamConsumer.cancel() }
        let firstConnection = try await server.waitForConnection(1, timeout: signalTimeout)
        firstConnection.open()
        await fulfillment(of: [firstOpened], timeout: signalTimeout)

        // The replacement uses the same connection ID, as a retry does.
        let replacementStream = await sseService.connect(state: state, connectionId: 1)
        let replacement = try await server.waitForConnection(2, timeout: signalTimeout)
        replacement.open()

        let firstStopped = try await firstConnection.waitUntilStopped(timeout: signalTimeout)
        firstConnection.close()
        try await waitOutLibraryReconnectWindow()

        XCTAssertTrue(firstStopped, "The first request should be cancelled once the replacement starts")
        XCTAssertEqual(server.connectionCount, 2, "Only the first request and its replacement should reach the server")
        withExtendedLifetime(replacementStream) {}
    }

    // An attempt a stop and restart replaced can reach `connect` after the newer attempt, because the manager awaits
    // the in-app state before connecting. It must leave the newer connection alone: stopped before the server
    // answers, that connection reports nothing, and the manager waits on it with no retry.
    func test_connect_givenCancelledAttempt_expectCurrentConnectionKept() async throws {
        let sseService = makeSseService()
        addTeardownBlock { await sseService.disconnect(connectionId: 2) }
        let state = inAppMessageManagerMock.underlyingState!

        let currentStream = await sseService.connect(state: state, connectionId: 2)
        let currentOpened = signal("the current stream to open")
        let currentStreamConsumer = Task {
            for await event in currentStream where event == .connectionOpen {
                currentOpened.fulfill()
            }
        }
        addTeardownBlock { currentStreamConsumer.cancel() }
        let currentConnection = try await server.waitForConnection(1, timeout: signalTimeout)

        // The replaced attempt gets to the service while the current request still waits for the server.
        let replacedAttempt = Task { () -> AsyncStream<SseEvent> in
            while !Task.isCancelled {
                await Task.yield()
            }
            return await sseService.connect(state: state, connectionId: 1)
        }
        replacedAttempt.cancel()
        _ = await replacedAttempt.value

        currentConnection.open()
        await fulfillment(of: [currentOpened], timeout: signalTimeout)
        XCTAssertEqual(server.connectionCount, 1)
    }

    // MARK: - Intentional stop

    func test_stopConnection_givenOpenStream_expectNoRetry() async throws {
        makeConnectionManager()
        let connected = signalOnStreamOpen()

        await sut.startConnection()
        let connection = try await server.waitForConnection(1, timeout: signalTimeout)
        connection.open()
        await fulfillment(of: [connected], timeout: signalTimeout)

        await sut.stopConnection()
        try await waitOutLibraryReconnectWindow()

        XCTAssertEqual(server.connectionCount, 1)
        XCTAssertTrue(connection.isStopped)
        let retries = await retryHelper.scheduledRetries
        XCTAssertEqual(retries, [])
    }

    // MARK: - HTTP errors

    func test_serverRespondsWithClientError_expectNoRetryAndFallbackToPolling() async throws {
        makeConnectionManager()
        let sseDisabled = signal("SSE to be disabled")
        inAppMessageManagerMock.dispatchClosure = { action, _ in
            if case .setSseEnabled(enabled: false) = action { sseDisabled.fulfill() }
            return Task {}
        }

        await sut.startConnection()
        let connection = try await server.waitForConnection(1, timeout: signalTimeout)
        connection.respond(statusCode: 401)
        await fulfillment(of: [sseDisabled], timeout: signalTimeout)
        try await waitOutLibraryReconnectWindow()

        XCTAssertEqual(server.connectionCount, 1)
        let retries = await retryHelper.scheduledRetries
        XCTAssertEqual(retries.count, 1)
        guard case .serverError(_, let responseCode, let shouldRetry)? = retries.first else {
            return XCTFail("Expected a server error, got \(String(describing: retries.first))")
        }
        XCTAssertEqual(responseCode, 401)
        XCTAssertFalse(shouldRetry)
    }

    func test_serverRespondsWithServerError_expectOneRetryThroughRetryHelper() async throws {
        makeConnectionManager()

        await sut.startConnection()
        let firstConnection = try await server.waitForConnection(1, timeout: signalTimeout)
        firstConnection.respond(statusCode: 503)

        let secondConnection = try await server.waitForConnection(2, timeout: signalTimeout)
        secondConnection.open()
        try await waitOutLibraryReconnectWindow()

        XCTAssertEqual(server.connectionCount, 2)
        let retries = await retryHelper.scheduledRetries
        XCTAssertEqual(retries.count, 1)
        guard case .serverError(_, let responseCode, let shouldRetry)? = retries.first else {
            return XCTFail("Expected a server error, got \(String(describing: retries.first))")
        }
        XCTAssertEqual(responseCode, 503)
        XCTAssertTrue(shouldRetry)
    }
}

// MARK: - Test doubles

/// Forwards to the real `SseRetryHelper` and records every retry the manager asks it for.
private actor RecordingRetryHelper: SseRetryHelperProtocol {
    private let helper: SseRetryHelper
    private(set) var scheduledRetries: [SseError] = []

    init(logger: Logger) {
        self.helper = SseRetryHelper(logger: logger)
    }

    func createNewRetryStream(generation: UInt64) async -> AsyncStream<(RetryDecision, UInt64)>? {
        await helper.createNewRetryStream(generation: generation)
    }

    func scheduleRetry(error: SseError, generation: UInt64) async {
        scheduledRetries.append(error)
        await helper.scheduleRetry(error: error, generation: generation)
    }

    func resetRetryState(generation: UInt64) async {
        await helper.resetRetryState(generation: generation)
    }
}

/// Stands in for the SSE endpoint. Every request the EventSource makes for the accepted user becomes a
/// `StubSseConnection` the test drives; requests for any other user fail straight away and are not counted.
private final class StubSseServer: URLProtocol {
    private static let lock = NSLock()
    private static var current: StubSseServer.State?

    private final class State {
        let userToken: String
        var connections: [StubSseConnection] = []

        init(userToken: String) {
            self.userToken = userToken
        }
    }

    /// Handle the test uses to read what the stub server received.
    struct Handle {
        var connectionCount: Int {
            StubSseServer.withState { $0?.connections.count ?? 0 }
        }

        func waitForConnection(_ number: Int, timeout: TimeInterval) async throws -> StubSseConnection {
            var connection: StubSseConnection?
            let arrived = try await poll(timeout: timeout) {
                connection = StubSseServer.withState { state in
                    guard let connections = state?.connections, connections.count >= number else { return nil }
                    return connections[number - 1]
                }
                return connection != nil
            }
            guard arrived, let connection = connection else {
                XCTFail("Timed out waiting for SSE connection \(number)")
                throw CancellationError()
            }
            return connection
        }
    }

    static func start(acceptingUserId userId: String) -> Handle {
        let userToken = Data(userId.utf8).base64EncodedString()
        withState { _ in current = State(userToken: userToken) }
        return Handle()
    }

    static func stop() {
        withState { _ in current = nil }
    }

    private static func withState<T>(_ body: (State?) -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body(current)
    }

    /// Weak because the server state owns each connection, and the connection holds this protocol.
    private weak var connection: StubSseConnection?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canInit(with task: URLSessionTask) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let userToken = request.url
            .flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
            .queryItems?
            .first { $0.name == "userToken" }?
            .value

        let connection: StubSseConnection? = Self.withState { state in
            guard let state = state, state.userToken == userToken else { return nil }
            let connection = StubSseConnection(urlProtocol: self)
            state.connections.append(connection)
            return connection
        }

        guard let connection = connection else {
            client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            return
        }
        self.connection = connection
    }

    override func stopLoading() {
        connection?.markStopped()
    }
}

/// Checks `condition` every 10 ms until it holds, at most `timeout / 10 ms` times, then once more. The budget is a
/// number of checks, not a wall-clock deadline: CI simulators sometimes freeze the test process for longer than
/// `timeout`, and a deadline then expires during the freeze, failing a request that arrives right after it.
/// A check that comes more than a second late is printed, so the log shows when such a freeze happened.
private func poll(timeout: TimeInterval, until condition: () -> Bool) async throws -> Bool {
    for _ in 0 ..< Int(timeout / 0.01) {
        if condition() { return true }
        let sleptAt = Date()
        try await Task.sleep(nanoseconds: 10000000)
        let slept = Date().timeIntervalSince(sleptAt)
        if slept > 1 { print("SseConnectionIntegrationTest: a 10 ms poll took \(slept) s") }
    }
    return condition()
}

/// One request to the stub SSE endpoint, which the test answers.
private final class StubSseConnection {
    private let urlProtocol: URLProtocol
    private let lock = NSLock()
    private var stopped = false

    init(urlProtocol: URLProtocol) {
        self.urlProtocol = urlProtocol
    }

    /// True once the client has cancelled the request.
    var isStopped: Bool {
        lock.lock()
        defer { lock.unlock() }
        return stopped
    }

    func markStopped() {
        lock.lock()
        defer { lock.unlock() }
        stopped = true
    }

    /// Waits for the client to cancel the request. Returns false if it is still open after `timeout`.
    func waitUntilStopped(timeout: TimeInterval) async throws -> Bool {
        try await poll(timeout: timeout) { isStopped }
    }

    /// Accepts the request and opens the event stream.
    func open() {
        respond(statusCode: 200)
    }

    func respond(statusCode: Int) {
        guard let url = urlProtocol.request.url,
              let response = HTTPURLResponse(
                  url: url,
                  statusCode: statusCode,
                  httpVersion: "HTTP/1.1",
                  headerFields: ["Content-Type": "text/event-stream; charset=utf-8"]
              )
        else {
            XCTFail("Could not build a response for the SSE request")
            return
        }
        urlProtocol.client?.urlProtocol(urlProtocol, didReceive: response, cacheStoragePolicy: .notAllowed)
    }

    /// Ends the stream the way a server does when it closes a connection cleanly: no error, just the end. Does
    /// nothing once the client has cancelled the request.
    func close() {
        guard !isStopped else { return }
        urlProtocol.client?.urlProtocolDidFinishLoading(urlProtocol)
    }
}
