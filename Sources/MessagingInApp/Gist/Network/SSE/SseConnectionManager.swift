// swiftlint:disable file_length type_body_length
import CioInternalCommon
import Foundation

/// Protocol for SSE connection management, enabling testability.
protocol SseConnectionManagerProtocol: AutoMockable {
    /// Starts an SSE connection to the queue consumer API.
    func startConnection() async

    /// Stops the current SSE connection.
    func stopConnection() async

    /// Registers the hook invoked when the SERVER confirms the connection with its `connected`
    /// event — not on the transport-level `.connectionOpen`, which arrives first.
    ///
    /// Exists so the owner can sync state SSE will not deliver: the stream only carries messages
    /// that arrive AFTER the connection is established, so whatever already exists for the user has
    /// to be fetched over HTTP. Waiting for confirmation rather than firing alongside
    /// `startConnection()` means the fetch starts against a live stream, and is skipped entirely when
    /// a connection never establishes (mirrors gist-web, which fetches from its `connected` listener).
    ///
    /// NOTE: this does not fully order the HTTP response against SSE. An `inbox_messages` event that
    /// arrives while the fetch is in flight can still be overwritten by the older HTTP snapshot,
    /// because both publish a full-state write. Closing that needs the two writes versioned or
    /// merged; tracked separately.
    func setOnConnectionConfirmed(_ handler: @escaping @Sendable () -> Void) async
}

// sourcery: InjectRegisterShared = "SseConnectionManagerProtocol"
// sourcery: InjectSingleton
/// Manages SSE (Server-Sent Events) connections for real-time in-app message delivery.
/// Handles connection lifecycle, event parsing, and automatic retry behavior on connection failures.
///
/// Corresponds to Android's `SseConnectionManager` class.
///
/// ## Connection Generation
///
/// This implementation uses a connection generation ID to eliminate race conditions.
/// Each new connection attempt increments the generation counter. All cleanup operations,
/// callbacks, and event handlers carry this generation ID and are ignored if it doesn't
/// match the current active connection. This prevents:
/// - `stopConnection()` cleanup from killing a new connection that started during await
/// - Stale heartbeat timeouts from triggering on new connections
/// - Stale retry decisions from affecting new connections
///
/// ## Connection state transitions:
/// - DISCONNECTED -> CONNECTING (startConnection)
/// - CONNECTING -> CONNECTED (ConnectionOpenEvent/CONNECTED event from server)
/// - CONNECTED -> DISCONNECTING (stopConnection)
/// - CONNECTING/CONNECTED -> DISCONNECTED (ConnectionFailedEvent/ConnectionClosedEvent from SseService)
/// - DISCONNECTING -> DISCONNECTED (stopConnection completes)
///
/// ## Task lifecycle:
///
/// **streamTask (Connection Event Collector)**:
/// - Starts: When `startConnection()` is called
/// - Purpose: Collects SSE events from `SseService` and processes them
/// - Cancelled: In `stopConnection()` or when starting a new connection attempt
///
/// **retryTask (Retry Decision Collector)**:
/// - Starts: When `subscribeToRetryDecisions(_:)` is called (during `startConnection()`)
/// - Purpose: Collects retry decisions from `SseRetryHelper` and acts on them (start connection, fallback to polling)
/// - Cancelled: In `stopConnection()` when explicitly stopping the connection (matches Android's behavior)
///
/// **HeartbeatTimer**:
/// - Started: In `executeConnectionAttempt()` for each attempt, and again in `setupSuccessfulConnection()` when the
///   connection is confirmed (ConnectionOpenEvent/CONNECTED event)
/// - Reset: In `handleConnectionFailure()`, `cleanupForReconnect()`, and `handleCompleteFailure()`
/// - Purpose: Monitors server heartbeats and triggers timeout if no heartbeat received within the timeout period
actor SseConnectionManager: SseConnectionManagerProtocol {
    private let logger: Logger
    private let inAppMessageManager: InAppMessageManager
    private let queueManager: QueueManager
    private let sseService: SseServiceProtocol
    private let retryHelper: SseRetryHelperProtocol
    private let heartbeatTimer: HeartbeatTimerProtocol

    /// The current connection generation. Incremented each time a new connection starts.
    /// Used to prevent stale operations from affecting new connections.
    private var activeConnectionGeneration: UInt64 = 0

    private var connectionState: SseConnectionState = .disconnected

    /// Hook invoked from the server `connected` event branch only. See `setOnConnectionConfirmed`.
    private var onConnectionConfirmed: (@Sendable () -> Void)?
    private var streamTask: Task<Void, Never>?
    /// Identifies the current stream task. Changes each time a stream task is started or discarded,
    /// so a stream that ends late can tell it is no longer the current one.
    private var streamAttempt: UInt64 = 0
    private var retryTask: Task<Void, Never>?

    init(
        logger: Logger,
        inAppMessageManager: InAppMessageManager,
        queueManager: QueueManager,
        sseService: SseServiceProtocol,
        retryHelper: SseRetryHelperProtocol,
        heartbeatTimer: HeartbeatTimerProtocol
    ) {
        self.logger = logger
        self.inAppMessageManager = inAppMessageManager
        self.queueManager = queueManager
        self.sseService = sseService
        self.retryHelper = retryHelper
        self.heartbeatTimer = heartbeatTimer

        logger.logWithModuleTag("SseConnectionManager initialized", level: .debug)
    }

    /// Sets up the heartbeat timer callback.
    /// Called automatically by startConnection() - idempotent, safe to call multiple times.
    private var heartbeatCallbackSet = false
    private func setHeartbeatCallback() async {
        guard !heartbeatCallbackSet else { return }
        heartbeatCallbackSet = true

        logger.logWithModuleTag("SSE Manager: Setting up heartbeat timeout callback", level: .debug)
        await heartbeatTimer.setCallback { [weak self] generation in
            guard let self = self else { return }
            await self.handleHeartbeatTimeout(generation: generation)
        }
    }

    // MARK: - Public API

    /// Starts an SSE connection to the queue consumer API.
    /// This method is idempotent - calling it multiple times while connected/connecting is safe.
    ///
    /// The connection attempt fetches the current state from InAppMessageManager.
    /// Allows connection attempts from DISCONNECTING state - the old connection's event collection
    /// will be cancelled, so we won't receive disconnected events from the old connection.
    func startConnection() async {
        logger.logWithModuleTag("SSE Manager: startConnection called", level: .info)

        // Check if already active
        if connectionState == .connecting || connectionState == .connected {
            logger.logWithModuleTag("SSE Manager: Connection already active (state: \(connectionState.description))", level: .debug)
            return
        }

        // Claim the generation and the connecting state BEFORE any await, so that a stopConnection() or a newer start
        // running during the awaits below captures this generation and supersedes this start.
        activeConnectionGeneration += 1
        let generation = activeConnectionGeneration

        logger.logWithModuleTag("SSE Manager: Starting connection (generation \(generation))", level: .info)

        // Cancel any existing stream task
        streamTask?.cancel()

        // Update state to connecting
        updateConnectionState(.connecting)

        // Ensure heartbeat callback is set up (idempotent - safe to call multiple times)
        await setHeartbeatCallback()

        // The helper returns no stream if a newer generation reached it first.
        let retryDecisions = await retryHelper.createNewRetryStream(generation: generation)

        // A stop, or a stop and a newer start, can run during the awaits above. Going on then would connect after the
        // stop, or replace the newer attempt's retry collector and stream task, so that its retries go unhandled or a
        // later stop can't cancel them. Nothing below awaits, so this check still holds when the tasks are replaced.
        guard let retryDecisions = retryDecisions, generation == activeConnectionGeneration, connectionState == .connecting else {
            logger.logWithModuleTag("SSE Manager: Start of generation \(generation) superseded during setup, not connecting", level: .debug)
            return
        }

        subscribeToRetryDecisions(retryDecisions)

        // Start the connection
        startStreamTask(generation: generation)
    }

    /// Starts the task that connects and collects events for `generation`.
    ///
    /// The task is given its attempt number up front. It must not read `streamTask`, which is only
    /// assigned after the task has been created and may not be set yet when the task body starts.
    private func startStreamTask(generation: UInt64) {
        streamAttempt &+= 1
        let attempt = streamAttempt

        streamTask = Task { [weak self, generation, attempt] in
            guard let self = self else { return }
            await self.executeConnectionAttempt(attempt: attempt, generation: generation)
        }
    }

    func setOnConnectionConfirmed(_ handler: @escaping @Sendable () -> Void) {
        onConnectionConfirmed = handler
    }

    /// Stops the active SSE connection.
    /// This method is idempotent - calling it multiple times is safe.
    ///
    /// The cleanup operations include the connection generation, so they only affect
    /// the connection that was active when stopConnection() was called. If a new connection
    /// starts during the await points, it won't be affected by this cleanup.
    func stopConnection() async {
        // Capture the generation we're stopping BEFORE any state changes
        let stoppingGeneration = activeConnectionGeneration

        logger.logWithModuleTag("SSE Manager: stopConnection called (stopping generation \(stoppingGeneration))", level: .info)

        updateConnectionState(.disconnecting)

        // Cancel all tasks
        streamTask?.cancel()
        streamTask = nil
        streamAttempt &+= 1
        retryTask?.cancel()
        retryTask = nil

        // Reset helpers with generation - they will ignore if generation doesn't match
        await retryHelper.resetRetryState(generation: stoppingGeneration)
        await heartbeatTimer.reset(generation: stoppingGeneration)
        await sseService.disconnect(connectionId: stoppingGeneration)

        // Only update state if still the same generation (no new connection started during awaits)
        guard activeConnectionGeneration == stoppingGeneration else {
            logger.logWithModuleTag("SSE Manager: New connection started during stop (gen \(activeConnectionGeneration)), skipping final state update", level: .debug)
            return
        }

        updateConnectionState(.disconnected)

        logger.logWithModuleTag("SSE Manager: Connection stopped", level: .info)
    }

    // MARK: - Connection Execution

    /// Executes the actual connection attempt and handles failures.
    /// - Parameters:
    ///   - attempt: The stream attempt number this connection attempt was started with
    ///   - generation: The connection generation this attempt belongs to
    private func executeConnectionAttempt(attempt: UInt64, generation: UInt64) async {
        // Verify generation is still current before connecting
        guard generation == activeConnectionGeneration else {
            logger.logWithModuleTag("SSE Manager: Stale connection attempt (generation \(generation) vs \(activeConnectionGeneration)), aborting", level: .debug)
            return
        }

        guard !Task.isCancelled else { return }
        // A server that never answers times out like a missed heartbeat.
        await heartbeatTimer.startTimer(timeoutSeconds: HeartbeatTimer.initialTimeoutSeconds, generation: generation)

        // Fetch current state from manager
        let state = await inAppMessageManager.state
        let streamKey = QueueFetchKey(state: state)

        let eventStream = await sseService.connect(state: state, connectionId: generation)

        logger.logWithModuleTag("SSE Manager: Connected with connectionId \(generation)", level: .debug)

        // Process events from stream
        for await event in eventStream {
            // Check for cancellation before processing each event
            guard !Task.isCancelled else {
                logger.logWithModuleTag("SSE Manager: Connection task cancelled", level: .debug)
                return
            }

            // Verify generation is still current
            guard generation == activeConnectionGeneration else {
                logger.logWithModuleTag("SSE Manager: Event received for stale generation \(generation), ignoring", level: .debug)
                return
            }

            await handleEvent(event, generation: generation, streamKey: streamKey)
        }

        // Stream ended - pass attempt and generation to verify it's still current
        handleStreamEnded(attempt: attempt, generation: generation)
    }

    // MARK: - Event Handlers

    private func handleEvent(_ event: SseEvent, generation: UInt64, streamKey: QueueFetchKey?) async {
        switch event {
        case .connectionOpen:
            await handleConnectionOpen(generation: generation)

        case .serverEvent(let serverEvent):
            await handleServerEvent(serverEvent, generation: generation, streamKey: streamKey)

        case .connectionFailed(let error):
            await handleConnectionFailed(error, generation: generation)

        case .connectionClosed:
            await handleConnectionClosed(generation: generation)
        }
    }

    private func handleStreamEnded(attempt: UInt64, generation: UInt64) {
        // Only proceed if this is still the current stream attempt and generation
        guard attempt == streamAttempt, generation == activeConnectionGeneration else {
            logger.logWithModuleTag("SSE Manager: Stale stream ended (gen \(generation) vs \(activeConnectionGeneration)), ignoring", level: .debug)
            return
        }

        logger.logWithModuleTag("SSE Manager: Event stream ended normally", level: .info)

        // Defensive cleanup - ensure timer is reset and state is correct
        Task {
            await heartbeatTimer.reset(generation: generation)
        }
        updateConnectionState(.disconnected)

        streamTask = nil
    }

    // MARK: - Connection Lifecycle Handlers

    private func handleConnectionOpen(generation: UInt64) async {
        guard generation == activeConnectionGeneration else { return }

        logger.logWithModuleTag("SSE Manager: ✓ Connection opened (generation \(generation))", level: .info)
        await setupSuccessfulConnection(generation: generation)
    }

    private func handleConnectionClosed(generation: UInt64) async {
        guard generation == activeConnectionGeneration else { return }

        logger.logWithModuleTag("SSE Manager: Connection closed", level: .info)

        // A close is unexpected while still connecting or connected. It needs nothing after a failure
        // (already disconnected by handleConnectionFailed) or an intentional stop (disconnecting).
        //
        // iOS retries an unexpected close on purpose, through the same path as a retryable network error.
        // A server ending the stream is routine, so it logs at info rather than error.
        //
        // handleConnectionFailed checks and updates the state before it awaits anything, so a close that
        // follows a failure (a network error on an open stream) is ignored. Awaiting before that check would
        // let the failure's retry start the next connection in between, and the close would then mark that
        // connection disconnected.
        let error = SseError.networkError(message: "Connection closed unexpectedly", underlyingError: nil)
        await handleConnectionFailed(error, generation: generation, logLevel: .info)
    }

    private func handleConnectionFailed(_ error: SseError, generation: UInt64, logLevel: CioLogLevel = .error) async {
        // Verify generation is still current
        guard generation == activeConnectionGeneration else {
            logger.logWithModuleTag("SSE Manager: Ignoring failure for stale generation \(generation)", level: .debug)
            return
        }

        // Guard against duplicate failure handling for the same connection
        guard connectionState == .connecting || connectionState == .connected else {
            logger.logWithModuleTag("SSE Manager: Ignoring duplicate failure - already in \(connectionState.description) state", level: .debug)
            return
        }

        logger.logWithModuleTag("SSE Manager: ✗ Connection failed: \(error.message), retryable: \(error.shouldRetry)", level: logLevel)
        logger.logWithModuleTag("SSE Manager: Error type: \(error.errorType)", level: .debug)

        // Cleanup between retries
        updateConnectionState(.disconnected)
        await heartbeatTimer.reset(generation: generation)

        // Schedule retry (or fallback if non-retryable)
        logger.logWithModuleTag("SSE Manager: Requesting retry decision from helper...", level: .debug)
        await retryHelper.scheduleRetry(error: error, generation: generation)
    }

    // MARK: - Server Event Handlers

    private func handleServerEvent(_ event: ServerEvent, generation: UInt64, streamKey: QueueFetchKey?) async {
        guard generation == activeConnectionGeneration else { return }

        logger.logWithModuleTag("SSE Manager: ← Server event '\(event.eventType)'", level: .info)
        logger.logWithModuleTag("SSE Manager: Event data: \(event.data.prefix(100))", level: .debug)

        switch event.eventType {
        case .connected:
            logger.logWithModuleTag("SSE Manager: ✓ Server acknowledged connection", level: .info)
            await setupSuccessfulConnection(generation: generation)
            // Only here, not in setupSuccessfulConnection: that also runs for the transport
            // `.connectionOpen` event, which fires first and before the server has confirmed
            // anything — so hooking it there would both double-invoke and start the backfill at the
            // same point as the pre-connect fetch this replaced.
            onConnectionConfirmed?()

        case .heartbeat:
            await handleHeartbeatEvent(event, generation: generation)

        case .messages:
            await handleMessagesEvent(event, streamKey: streamKey)

        case .inboxMessages:
            await handleInboxMessagesEvent(event, streamKey: streamKey)

        case .ttlExceeded:
            logger.logWithModuleTag("SSE Manager: TTL exceeded - reconnecting", level: .info)
            await cleanupForReconnect(generation: generation)

            // Guard against task cancellation (e.g., if stopConnection() was called during cleanup)
            guard !Task.isCancelled else {
                logger.logWithModuleTag("SSE Manager: Task cancelled during TTL cleanup, skipping reconnection", level: .debug)
                return
            }

            // Reconnect (will fetch fresh state from manager)
            await startConnection()

        case .unknown:
            logger.logWithModuleTag("SSE Manager: Unknown server event type '\(event.rawEventType ?? "nil")', ignoring", level: .debug)
        }
    }

    private func handleHeartbeatEvent(_ event: ServerEvent, generation: UInt64) async {
        guard generation == activeConnectionGeneration else { return }

        // Use server-provided interval or default if parsing failed (nil for edge cases like empty data, malformed JSON)
        let heartbeatInterval = event.heartbeatIntervalSeconds ?? HeartbeatTimer.defaultHeartbeatTimeoutSeconds
        let timeoutWithBuffer = heartbeatInterval + HeartbeatTimer.heartbeatBufferSeconds

        logger.logWithModuleTag("SSE Manager: Heartbeat received (interval: \(heartbeatInterval)s, timeout: \(timeoutWithBuffer)s)", level: .debug)

        // Restart heartbeat timer with the parsed interval + buffer
        await heartbeatTimer.startTimer(timeoutSeconds: timeoutWithBuffer, generation: generation)
    }

    private func handleMessagesEvent(_ event: ServerEvent, streamKey: QueueFetchKey?) async {
        logger.logWithModuleTag("SSE Manager: Message event received", level: .info)

        guard let messages = event.messages, !messages.isEmpty else {
            logger.logWithModuleTag("SSE Manager: No messages in event or failed to parse", level: .debug)
            return
        }

        logger.logWithModuleTag("SSE Manager: ✓ Received \(messages.count) in-app message(s) from SSE", level: .info)

        // Dispatch to message queue processor (same as polling does)
        inAppMessageManager.dispatch(action: .processMessageQueue(messages: messages, streamKey: streamKey))
        await queueManager.cacheSseMessages(.inApp, messagesJson: event.data, streamKey: streamKey, currentState: inAppMessageManager.state)
    }

    private func handleInboxMessagesEvent(_ event: ServerEvent, streamKey: QueueFetchKey?) async {
        logger.logWithModuleTag("SSE Manager: Inbox messages event received", level: .info)

        guard let inboxMessages = event.inboxMessages else {
            logger.logWithModuleTag("SSE Manager: No inbox messages in event or failed to parse", level: .debug)
            return
        }

        logger.logWithModuleTag("SSE Manager: ✓ Received \(inboxMessages.count) inbox message(s) from SSE", level: .info)

        // Dispatch to inbox message processor (same as polling does)
        inAppMessageManager.dispatch(action: .processInboxMessages(messages: inboxMessages, streamKey: streamKey))
        await queueManager.cacheSseMessages(.inbox, messagesJson: event.data, streamKey: streamKey, currentState: inAppMessageManager.state)
    }

    // MARK: - Heartbeat Timeout Handler

    /// Handles heartbeat timeout - called when no heartbeat is received within the expected timeframe
    /// - Parameter generation: The connection generation this timeout is for
    private func handleHeartbeatTimeout(generation: UInt64) async {
        // Verify generation is still current
        guard generation == activeConnectionGeneration else {
            logger.logWithModuleTag("SSE Manager: Ignoring stale heartbeat timeout (gen \(generation) vs \(activeConnectionGeneration))", level: .debug)
            return
        }

        logger.logWithModuleTag("SSE Manager: ⚠️ Heartbeat timeout - triggering retry logic", level: .error)

        // Treat timeout as a retryable error
        await handleConnectionFailed(.timeoutError, generation: generation)
    }

    // MARK: - Retry Logic

    /// Replaces the retry decision collector with one for `stream`, the fresh stream of the connection cycle being
    /// started. A fresh stream per cycle avoids AsyncStream exhaustion issues.
    private func subscribeToRetryDecisions(_ stream: AsyncStream<(RetryDecision, UInt64)>) {
        // Cancel existing retry task - its stream was finished when the helper created this one
        retryTask?.cancel()

        logger.logWithModuleTag("SSE Manager: Setting up retry decision subscription", level: .debug)

        retryTask = Task { [weak self] in
            guard let self = self else { return }

            await self.logger.logWithModuleTag("SSE Manager: Retry task started, iterating stream...", level: .debug)

            for await(decision, generation) in stream {
                await self.logger.logWithModuleTag("SSE Manager: Received retry decision: \(decision) (generation \(generation))", level: .debug)

                // Check for cancellation
                guard !Task.isCancelled else {
                    await self.logRetryCancelled()
                    return
                }

                await self.handleRetryDecision(decision, generation: generation)
            }

            await self.logger.logWithModuleTag("SSE Manager: Retry stream ended", level: .debug)
        }
    }

    private func handleRetryDecision(_ decision: RetryDecision, generation: UInt64) async {
        // Verify generation is still current
        guard generation == activeConnectionGeneration else {
            logger.logWithModuleTag("SSE Manager: Ignoring stale retry decision (gen \(generation) vs \(activeConnectionGeneration))", level: .debug)
            return
        }

        switch decision {
        case .retryNow(let attemptCount):
            logger.logWithModuleTag("SSE Manager: Retrying connection (attempt \(attemptCount)/\(SseRetryHelper.maxRetryCount))", level: .info)

            // Cancel existing stream task before retry
            streamTask?.cancel()
            streamTask = nil

            // Update state and start new connection (will fetch fresh state from manager)
            updateConnectionState(.connecting)

            // Start new connection attempt with same generation
            startStreamTask(generation: generation)

        case .maxRetriesReached:
            logger.logWithModuleTag("SSE Manager: Max retries reached - falling back to polling", level: .error)
            await handleCompleteFailure(generation: generation)

        case .retryNotPossible:
            logger.logWithModuleTag("SSE Manager: Non-retryable error - falling back to polling", level: .error)
            await handleCompleteFailure(generation: generation)
        }
    }

    /// Handles complete failure: cleans up and falls back to polling.
    /// This is called when max retries are reached or error is non-retryable.
    private func handleCompleteFailure(generation: UInt64) async {
        guard generation == activeConnectionGeneration else { return }

        logger.logWithModuleTag("SSE Manager: Complete failure - falling back to polling", level: .error)

        // Cleanup on complete failure
        updateConnectionState(.disconnected)
        await heartbeatTimer.reset(generation: generation)
        await retryHelper.resetRetryState(generation: generation)

        // Re-check generation after await points before taking global action
        // (a new connection may have started during the cleanup awaits)
        guard generation == activeConnectionGeneration else {
            logger.logWithModuleTag("SSE Manager: New connection started during cleanup, skipping SSE disable", level: .debug)
            return
        }

        // Fallback to polling by disabling SSE
        inAppMessageManager.dispatch(action: .setSseEnabled(enabled: false))
    }

    /// Cleans up state before reconnecting (e.g., after TTL_EXCEEDED).
    /// Resets connection state, heartbeat timer, and retry state.
    private func cleanupForReconnect(generation: UInt64) async {
        guard generation == activeConnectionGeneration else { return }

        updateConnectionState(.disconnected)
        await heartbeatTimer.reset(generation: generation)
        await retryHelper.resetRetryState(generation: generation)
        // Don't cancel retryTask - it should persist to handle future retries
    }

    /// Sets up state after successful connection: resets retry state and starts heartbeat timer.
    /// This is called when connection is confirmed (ConnectionOpenEvent or CONNECTED event).
    private func setupSuccessfulConnection(generation: UInt64) async {
        guard generation == activeConnectionGeneration else { return }

        updateConnectionState(.connected)
        await retryHelper.resetRetryState(generation: generation)

        // Start heartbeat timer with initial timeout (default + buffer)
        await heartbeatTimer.startTimer(timeoutSeconds: HeartbeatTimer.initialTimeoutSeconds, generation: generation)
    }

    // MARK: - State Management

    private func updateConnectionState(_ newState: SseConnectionState) {
        guard newState != connectionState else { return }

        let oldState = connectionState.description
        logger.logWithModuleTag("SSE Manager: State transition: \(oldState) → \(newState.description)", level: .info)
        connectionState = newState

        switch newState {
        case .disconnected:
            logger.logWithModuleTag("SSE Manager: Connection is now closed", level: .info)
        case .connecting:
            logger.logWithModuleTag("SSE Manager: Connection initiated, waiting for response", level: .info)
        case .connected:
            logger.logWithModuleTag("SSE Manager: ✓ Connection established, listening for events", level: .info)
        case .disconnecting:
            logger.logWithModuleTag("SSE Manager: Connection stopping...", level: .info)
        }
    }

    // MARK: - Private Logging

    private func logRetryCancelled() {
        logger.logWithModuleTag("SSE Manager: Retry task cancelled", level: .debug)
    }
}

// swiftlint:enable file_length type_body_length
