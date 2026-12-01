@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import Foundation
import SharedTests
import XCTest

/// Runs `SseConnectionManager` with the real `SseService` and LDSwiftEventSource, with a stub server in place of
/// the network.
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

    private func makeConnectionManager() async {
        let sessionConfiguration = URLSessionConfiguration.ephemeral
        sessionConfiguration.protocolClasses = [StubSseServer.self]
        let sseService = SseService(logger: log)
        await sseService.useUrlSessionConfiguration(sessionConfiguration)

        sut = SseConnectionManager(
            logger: log,
            inAppMessageManager: inAppMessageManagerMock,
            sseService: sseService,
            retryHelper: retryHelper,
            heartbeatTimer: heartbeatTimerMock
        )
    }

    private func signal(_ description: String) -> XCTestExpectation {
        let signal = expectation(description: description)
        signal.assertForOverFulfill = false
        return signal
    }

    private func waitOutLibraryReconnectWindow() async throws {
        try await Task.sleep(nanoseconds: UInt64(libraryReconnectWindow * 1000000000))
    }

    // MARK: - Server close

    func test_serverClosesOpenStream_expectOneRetryThroughRetryHelper() async throws {
        await makeConnectionManager()
        let connected = signal("the connection to be established")
        heartbeatTimerMock.startTimerClosure = { _, _ in connected.fulfill() }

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

    // MARK: - Intentional stop

    func test_stopConnection_givenOpenStream_expectNoRetry() async throws {
        await makeConnectionManager()
        let connected = signal("the connection to be established")
        heartbeatTimerMock.startTimerClosure = { _, _ in connected.fulfill() }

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
        await makeConnectionManager()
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
        XCTAssertEqual(retries.first?.errorType, "ServerError(401)")
        XCTAssertEqual(retries.first?.shouldRetry, false)
    }

    func test_serverRespondsWithServerError_expectOneRetryThroughRetryHelper() async throws {
        await makeConnectionManager()

        await sut.startConnection()
        let firstConnection = try await server.waitForConnection(1, timeout: signalTimeout)
        firstConnection.respond(statusCode: 503)

        let secondConnection = try await server.waitForConnection(2, timeout: signalTimeout)
        secondConnection.open()
        try await waitOutLibraryReconnectWindow()

        XCTAssertEqual(server.connectionCount, 2)
        let retries = await retryHelper.scheduledRetries
        XCTAssertEqual(retries.count, 1)
        XCTAssertEqual(retries.first?.errorType, "ServerError(503)")
        XCTAssertEqual(retries.first?.shouldRetry, true)
    }
}

// MARK: - Test doubles

extension SseService {
    func useUrlSessionConfiguration(_ configuration: URLSessionConfiguration) {
        urlSessionConfiguration = configuration
    }
}

/// Forwards to the real `SseRetryHelper` and records every retry the manager asks it for.
private actor RecordingRetryHelper: SseRetryHelperProtocol {
    private let helper: SseRetryHelper
    private(set) var scheduledRetries: [SseError] = []

    init(logger: Logger) {
        self.helper = SseRetryHelper(logger: logger)
    }

    func createNewRetryStream() async -> AsyncStream<(RetryDecision, UInt64)> {
        await helper.createNewRetryStream()
    }

    func setActiveGeneration(_ generation: UInt64) async {
        await helper.setActiveGeneration(generation)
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
            let deadline = Date().addingTimeInterval(timeout)
            while Date() < deadline {
                let connection: StubSseConnection? = StubSseServer.withState { state in
                    guard let connections = state?.connections, connections.count >= number else { return nil }
                    return connections[number - 1]
                }
                if let connection = connection { return connection }
                try await Task.sleep(nanoseconds: 10000000)
            }
            XCTFail("Timed out waiting for SSE connection \(number)")
            throw CancellationError()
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

    /// Ends the stream the way a server does when it closes a connection cleanly: no error, just the end.
    func close() {
        urlProtocol.client?.urlProtocolDidFinishLoading(urlProtocol)
    }
}
