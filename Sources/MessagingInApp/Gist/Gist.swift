// swiftlint:disable file_length
import CioInternalCommon
import Foundation

// wrapper around Gist SDK to make it mockable
protocol GistProvider: AutoMockable {
    func setUserToken(_ userToken: String)
    func setAnonymousId(_ anonymousId: String)
    func setCurrentRoute(_ currentRoute: String)
    func fetchUserMessagesFromRemoteQueue()
    func resetState()
    func setEventListener(_ eventListener: InAppEventListener?)
    func dismissMessage()
}

// sourcery: InjectRegisterShared = "GistProvider"
// sourcery: InjectSingleton
/// Main class that is responsible for managing in-app message queue from remote service and
/// dispatching actions to `InAppMessageManager` based on user and route changes.
/// This class is also responsible for scheduling polling of in-app message queue based on
/// `InAppMessageState.pollInterval`.
class Gist: GistProvider {
    private let logger: Logger
    private let gistDelegate: GistDelegate
    private let inAppMessageManager: InAppMessageManager
    private let queueManager: QueueManager
    private let threadUtil: ThreadUtil
    private let sseLifecycleManager: SseLifecycleManager
    private let applicationStateProvider: ApplicationStateProvider

    private var pollIntervalSubscriber: InAppMessageStoreSubscriber?
    private var sseEnabledSubscriber: InAppMessageStoreSubscriber?
    private var userIdSubscriber: InAppMessageStoreSubscriber?
    private let queueTimer = CioInternalCommon.Synchronized<Timer?>(nil)
    private let queueFetches = QueueFetchCoordinator()

    init(
        logger: Logger,
        gistDelegate: GistDelegate,
        inAppMessageManager: InAppMessageManager,
        queueManager: QueueManager,
        threadUtil: ThreadUtil,
        sseLifecycleManager: SseLifecycleManager,
        applicationStateProvider: ApplicationStateProvider
    ) {
        self.logger = logger
        self.gistDelegate = gistDelegate
        self.inAppMessageManager = inAppMessageManager
        self.queueManager = queueManager
        self.threadUtil = threadUtil
        self.sseLifecycleManager = sseLifecycleManager
        self.applicationStateProvider = applicationStateProvider

        subscribeToInAppMessageState()

        // Start the SSE lifecycle manager to observe app foreground/background events
        Task {
            await sseLifecycleManager.start(queueFetchHandler: { [weak self] state, mustBeFresh in
                self?.fetchUserQueue(state: state, mustBeFresh: mustBeFresh)
            })
        }
    }

    deinit {
        // Unsubscribe from in-app message state changes and release resources to stop polling
        // and prevent memory leaks.
        if let subscriber = pollIntervalSubscriber {
            inAppMessageManager.unsubscribe(subscriber: subscriber)
        }
        if let subscriber = sseEnabledSubscriber {
            inAppMessageManager.unsubscribe(subscriber: subscriber)
        }
        if let subscriber = userIdSubscriber {
            inAppMessageManager.unsubscribe(subscriber: subscriber)
        }
        pollIntervalSubscriber = nil
        sseEnabledSubscriber = nil
        userIdSubscriber = nil

        // The timer callback holds Gist weakly, so deinit can run while the timer is scheduled.
        // Capture the synchronized storage so cleanup does not depend on a deallocating `self`
        // or send a non-Sendable Timer across isolation boundaries.
        let queueTimer = queueTimer
        threadUtil.runMainActor {
            queueTimer.mutating { timer in
                timer?.invalidate()
                timer = nil
            }
        }
    }

    private func subscribeToInAppMessageState() {
        // Subscribe to poll interval changes
        pollIntervalSubscriber = {
            let subscriber = InAppMessageStoreSubscriber { [weak self] state in
                guard let self else { return }
                // Only update polling if SSE is not active
                if !state.shouldUseSse {
                    setupPollingAndFetch(skipMessageFetch: true, pollingInterval: state.pollInterval)
                }
            }
            inAppMessageManager.subscribe(keyPath: \.pollInterval, subscriber: subscriber)
            return subscriber
        }()

        // Subscribe to SSE flag changes (matching Android's subscribeToAttribute for sseEnabled)
        sseEnabledSubscriber = {
            let subscriber = InAppMessageStoreSubscriber { [weak self] state in
                guard let self else { return }
                handleSseEnabledChange(state: state)
            }
            inAppMessageManager.subscribe(keyPath: \.useSse, subscriber: subscriber)
            logger.logWithModuleTag("Gist: Subscribed to SSE flag changes", level: .debug)
            return subscriber
        }()

        // Subscribe to user identification changes (matching Android's subscribeToAttribute for isUserIdentified)
        userIdSubscriber = {
            let subscriber = InAppMessageStoreSubscriber { [weak self] state in
                guard let self else { return }
                handleUserIdentificationChange(state: state)
            }
            inAppMessageManager.subscribe(keyPath: \.userId, subscriber: subscriber)
            logger.logWithModuleTag("Gist: Subscribed to userId changes", level: .debug)
            return subscriber
        }()
    }

    /// Handles SSE flag changes for polling control.
    /// When SSE becomes active (enabled + identified user), stop polling.
    /// When SSE becomes disabled, start polling.
    private func handleSseEnabledChange(state: InAppMessageState) {
        logger.logWithModuleTag(
            "Gist: SSE flag changed - sseEnabled: \(state.useSse), isUserIdentified: \(state.isUserIdentified), shouldUseSse: \(state.shouldUseSse)",
            level: .info
        )

        if state.shouldUseSse {
            // SSE is now active - stop polling
            logger.logWithModuleTag("Gist: SSE enabled for identified user - stopping polling timer", level: .info)
            invalidateTimer()
            // The backfill for messages that predate the stream is driven by the server's `connected`
            // event in SseLifecycleManager, not from here: issued at this point it would race the
            // connection and could overwrite a newer SSE update with an older snapshot.
        } else if !state.useSse {
            // SSE disabled - start polling
            logger.logWithModuleTag("Gist: SSE disabled - starting polling with interval: \(state.pollInterval)s", level: .info)
            setupPollingAndFetch(skipMessageFetch: false, pollingInterval: state.pollInterval)
        } else {
            // SSE enabled but user is anonymous - polling continues
            logger.logWithModuleTag("Gist: SSE enabled but user anonymous - polling continues", level: .debug)
        }
    }

    /// Handles user identification changes for polling control.
    /// When user becomes identified and SSE is enabled, stop polling (SSE will take over).
    /// When user becomes anonymous but SSE flag is still enabled, start polling.
    private func handleUserIdentificationChange(state: InAppMessageState) {
        logger.logWithModuleTag(
            "Gist: User identification changed - isUserIdentified: \(state.isUserIdentified), sseEnabled: \(state.useSse), shouldUseSse: \(state.shouldUseSse)",
            level: .info
        )

        if state.shouldUseSse {
            // User became identified and SSE is enabled - stop polling (SSE will take over)
            logger.logWithModuleTag("Gist: User identified with SSE enabled - stopping polling (SSE will handle messages)", level: .info)
            invalidateTimer()
            // Fetch here as well as from the `connected` hook, because this transition fires on ANY
            // `userId` change — including one identified user replacing another. In that case SSE is
            // already connected, so `startConnection()` no-ops, no `connected` event follows, and the
            // new user's existing inbox would never load until an unrelated reconnect.
            //
            // Accepted cost: on anonymous → identified, where SSE was not yet connected, this fetches
            // once here and again from `connected`. And being fire-and-forget it is not ordered
            // against SSE, so this path keeps the overwrite window the `connected` hook removes for
            // the others. Guaranteeing the new user sees their inbox is worth both.
            fetchUserQueue(state: state)
        } else if !state.isUserIdentified, state.useSse {
            // User became anonymous but SSE flag is still enabled - start polling
            // (SSE won't be used for anonymous users)
            logger.logWithModuleTag("Gist: User became anonymous with SSE enabled - starting polling (SSE not used for anonymous users)", level: .info)
            setupPollingAndFetch(skipMessageFetch: false, pollingInterval: state.pollInterval)
        } else {
            logger.logWithModuleTag("Gist: No polling action needed for user identification change", level: .debug)
        }
    }

    private func invalidateTimer() {
        // Timer mutations happen on the main actor, while synchronized storage also makes the
        // deinit handoff atomic with any pending replacement.
        threadUtil.runMainActor { [weak self] in
            guard let self else { return }

            self.queueTimer.mutating { timer in
                let timerWasActive = timer != nil
                self.logger.logWithModuleTag("Gist: Invalidating polling timer (wasActive: \(timerWasActive))", level: .debug)
                timer?.invalidate()
                timer = nil
            }
        }
    }

    func resetState() {
        inAppMessageManager.dispatch(action: .resetState)
        queueManager.clearCachedUserQueue()
        invalidateTimer()
    }

    func setEventListener(_ eventListener: InAppEventListener?) {
        gistDelegate.setEventListener(eventListener)
    }

    func dismissMessage() {
        inAppMessageManager.fetchState { [self] state in
            guard case .displayed(let message) = state.modalMessageState else {
                return
            }

            inAppMessageManager.dispatch(action: .dismissMessage(message: message))
        }
    }

    // MARK: User Token and Route

    func setUserToken(_ userToken: String) {
        inAppMessageManager.fetchState { [self] state in
            if state.userId == userToken {
                return
            }

            identifyUser(userToken, currentState: state)
        }
    }

    func setAnonymousId(_ anonymousId: String) {
        inAppMessageManager.fetchState { [self] state in
            if state.anonymousId == anonymousId {
                return
            }

            inAppMessageManager.dispatch(action: .setAnonymousIdentifier(anonymousId: anonymousId))
            setupPollingAndFetch(skipMessageFetch: false, pollingInterval: state.pollInterval)
        }
    }

    func setCurrentRoute(_ currentRoute: String) {
        inAppMessageManager.fetchState { [self] state in
            if state.currentRoute == currentRoute {
                return // ignore request, route has not changed.
            }

            inAppMessageManager.dispatch(action: .setPageRoute(route: currentRoute))
        }
    }

    // MARK: Message Queue Polling

    func fetchUserMessagesFromRemoteQueue() {
        logger.logWithModuleTag("Requesting to fetch user messages from remote service", level: .info)
        inAppMessageManager.fetchState { [weak self] state in
            guard let self else { return }

            setupPollingAndFetch(skipMessageFetch: false, pollingInterval: state.pollInterval)
        }
    }

    private func setupPollingAndFetch(skipMessageFetch: Bool, pollingInterval: Double) {
        logger.logWithModuleTag("Gist: Setting up polling timer - interval: \(pollingInterval)s, skipInitialFetch: \(skipMessageFetch)", level: .info)

        // Replace the timer in one main-actor operation. Keeping invalidation and creation together
        // prevents concurrent setup callers from interleaving and leaving an orphaned timer behind.
        threadUtil.runMainActor { [weak self] in
            guard let self else { return }

            self.queueTimer.mutating { timer in
                let timerWasActive = timer != nil
                self.logger.logWithModuleTag("Gist: Replacing polling timer (wasActive: \(timerWasActive))", level: .debug)
                timer?.invalidate()
                timer = Timer.scheduledTimer(withTimeInterval: pollingInterval, repeats: true) { [weak self] timer in
                    MainActor.assumeIsolated {
                        guard let self else {
                            timer.invalidate()
                            return
                        }

                        self.fetchUserMessages()
                    }
                }
            }
            logger.logWithModuleTag("Gist: Polling timer started with interval: \(pollingInterval)s", level: .debug)

            if !skipMessageFetch {
                fetchUserMessages()
            }
        }
    }

    /// Fetches the user messages from the remote service and dispatches actions to the `InAppMessageManager`.
    /// The method runs on the main actor because it checks the application state.
    @MainActor
    func fetchUserMessages() {
        guard applicationStateProvider.applicationState != .background else {
            logger.logWithModuleTag("Gist: Application in background, skipping queue check", level: .debug)
            return
        }

        fetchUserQueueIfPollingActive()
    }

    /// Keep the store callback nonisolated because the manager invokes it from its own task.
    private func fetchUserQueueIfPollingActive() {
        inAppMessageManager.fetchState { [weak self] state in
            guard let self else { return }

            // Skip polling only if SSE should be used (enabled + user is identified)
            // Anonymous users always use polling even if SSE flag is enabled
            guard !state.shouldUseSse else {
                logger.logWithModuleTag(
                    "Gist: Skipping polling - SSE active (sseEnabled: \(state.useSse), isUserIdentified: \(state.isUserIdentified))",
                    level: .debug
                )
                return
            }

            logger.logWithModuleTag(
                "Gist: Polling for messages (sseEnabled: \(state.useSse), isUserIdentified: \(state.isUserIdentified))",
                level: .info
            )
            fetchUserQueue(state: state)
        }
    }
}

// MARK: - Queue fetch

extension Gist {
    /// - Parameter mustBeFresh: Set by callers that need data from after they fired; they get one
    ///   follow-up instead of sharing an older request in flight (see `QueueFetchCoordinator`).
    private func fetchUserQueue(state: InAppMessageState, mustBeFresh: Bool = false) {
        // Allow fetching with either userId or anonymousId
        guard let key = QueueFetchKey(state: state) else {
            logger.logWithModuleTag("Neither user token nor anonymous ID set, skipping fetch user queue.", level: .debug)
            return
        }

        guard let ticket = queueFetches.begin(key: key, mustBeFresh: mustBeFresh) else {
            logger.logWithModuleTag("Gist: Queue fetch already in flight for this user, sharing it (mustBeFresh: \(mustBeFresh))", level: .debug)
            return
        }

        threadUtil.runUtility { [weak self] in
            guard let self else { return }

            logger.logWithModuleTag("Gist: Initiating queue fetch from utility-priority work", level: .debug)
            queueManager.fetchUserQueue(state: state) { [weak self] response in
                guard let self else { return }

                let refetch = queueFetches.finish(ticket)
                inAppMessageManager.fetchState { [weak self] currentState in
                    guard let self else { return }

                    // The identity changed while the request was in flight (logout, or another user
                    // identified), so these messages belong to the previous one.
                    guard QueueFetchKey(state: currentState) == key else {
                        logger.logWithModuleTag("Gist: Discarding queue response for a previous user", level: .info)
                        return
                    }

                    handleQueueResponse(response)
                    if case .success = response, currentState.failedInboxDeletes.values.contains(where: { !$0.inFlight }) {
                        inAppMessageManager.dispatch(action: .retryFailedInboxDeletes)
                    }

                    if refetch {
                        logger.logWithModuleTag("Gist: Fetching queue again for a caller that needed newer data", level: .debug)
                        fetchUserQueue(state: currentState)
                    }
                }
            }
        }
    }

    private func handleQueueResponse(_ response: Result<[Message]?, Error>) {
        switch response {
        case .success(nil):
            logger.logWithModuleTag("No changes to remote queue", level: .info)
            inAppMessageManager.dispatch(action: .clearMessageQueue)

        case .success(let messages):
            guard let messages else { return }

            logger.logWithModuleTag("Gist queue service found \(messages.count) new messages", level: .info)
            inAppMessageManager.dispatch(action: .processMessageQueue(messages: messages))

        case .failure(let error) where error is QueueFetchError:
            return // Discarded for a previous user; not this response's queue to clear.
        case .failure(let error):
            logger.logWithModuleTag("Error fetching messages from Gist queue service. \(error.localizedDescription)", level: .error)
            inAppMessageManager.dispatch(action: .clearMessageQueue)
        }
    }
}

private extension Gist {
    func identifyUser(_ userToken: String, currentState state: InAppMessageState) {
        guard let previousUserId = state.userId, !previousUserId.isEmpty else {
            inAppMessageManager.dispatch(action: .setUserIdentifier(user: userToken))
            setupPollingAndFetch(skipMessageFetch: false, pollingInterval: state.pollInterval)
            return
        }

        // Switching users without clearIdentify: reset as clearIdentify would, and stop the previous
        // user's stream before setting the new one, so any later connection is built for the new user.
        // Awaited in order because separate dispatches aren't ordered.
        queueManager.clearCachedUserQueue()
        invalidateTimer()
        Task { [self] in
            await inAppMessageManager.dispatch(action: .resetState).value
            await sseLifecycleManager.stopConnection()
            await inAppMessageManager.dispatch(action: .setUserIdentifier(user: userToken)).value
            setupPollingAndFetch(skipMessageFetch: false, pollingInterval: state.pollInterval)
        }
    }
}
