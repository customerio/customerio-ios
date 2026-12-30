import CioInternalCommon
import Foundation

// sourcery: InjectRegisterShared = "QueueManager"
// sourcery: InjectSingleton
class QueueManager {
    private(set) var keyValueStore: SharedKeyValueStorage
    private let gistQueueNetwork: GistQueueNetwork
    private let inAppMessageManager: InAppMessageManager
    private let anonymousMessageManager: AnonymousMessageManager
    let inboxMessageCache: InboxMessageCacheManager
    private let visualInboxRepository: VisualInboxRepository
    private let logger: Logger

    // The cached body and its owner are read and written as a pair, so two overlapping responses
    // can't leave one response's body stored under the other's owner.
    private let cachedResponseLock = QueueManager.sharedCachedResponseLock

    init(
        keyValueStore: SharedKeyValueStorage,
        gistQueueNetwork: GistQueueNetwork,
        inAppMessageManager: InAppMessageManager,
        anonymousMessageManager: AnonymousMessageManager,
        inboxMessageCache: InboxMessageCacheManager,
        visualInboxRepository: VisualInboxRepository,
        logger: Logger
    ) {
        self.keyValueStore = keyValueStore
        self.gistQueueNetwork = gistQueueNetwork
        self.inAppMessageManager = inAppMessageManager
        self.anonymousMessageManager = anonymousMessageManager
        self.inboxMessageCache = inboxMessageCache
        self.visualInboxRepository = visualInboxRepository
        self.logger = logger
    }

    func clearCachedUserQueue() {
        cachedResponseLock.lock()
        cachedFetchUserQueueResponse = nil
        cachedFetchUserQueueResponseOwner = nil
        cachedResponseLock.unlock()
        // Call this before `clearAll`. Otherwise a request that finishes between the two calls could save its opened
        // status again.
        inboxMessageCache.dropPendingOpenedStatuses()
        inboxMessageCache.clearAll()
        inboxMessageCache.clearConfirmedDeletes()
    }

    func fetchUserQueue(state: InAppMessageState, completionHandler: @escaping (Result<[Message]?, Error>) -> Void) {
        // The revisions are read as the request goes out, not from `state`, which was captured before the hop to
        // this thread: an SSE inbox snapshot in between is older than this request and must not make it look stale.
        inAppMessageManager.fetchState { sendState in
            self.requestUserQueue(state: state, sseInboxRevision: sendState.sseInboxRevision, completionHandler: completionHandler)
        }
    }

    private func requestUserQueue(state: InAppMessageState, sseInboxRevision: Int, completionHandler: @escaping (Result<[Message]?, Error>) -> Void) {
        let requestKey = QueueFetchKey(state: state)
        cachedResponseLock.lock()
        let sseRevisions = Self.sseListRevisions
        cachedResponseLock.unlock()
        do {
            try gistQueueNetwork.request(state: state, request: QueueEndpoint.getUserQueue, completionHandler: { response in
                switch response {
                case .success(let (data, response)):
                    self.updatePollingInterval(headers: response.allHeaderFields)
                    self.updateSseFlag(headers: response.allHeaderFields)
                    let inboxEnabledHeader = self.readInboxEnabledHeader(response: response)
                    self.logger.logWithModuleTag("Gist queue fetch response: \(response.statusCode)", level: .debug)
                    // Everything below caches or publishes the response, so it must still belong to the
                    // current identity: after a logout or another user identifying, it is the previous one's.
                    self.inAppMessageManager.fetchState { currentState in
                        guard QueueFetchKey(state: currentState) == requestKey else {
                            self.logger.logWithModuleTag("Gist: Discarding queue response for a previous user", level: .info)
                            return completionHandler(.failure(QueueFetchError.identityChanged))
                        }

                        self.processQueueResponse(
                            statusCode: response.statusCode,
                            body: data,
                            cache: QueueCacheContext(owner: requestKey?.cacheOwner, sseRevisions: sseRevisions, state: currentState),
                            inbox: QueueInboxContext(sseRevision: sseInboxRevision, enabledHeader: inboxEnabledHeader),
                            completionHandler: completionHandler
                        )
                    }
                case .failure(let error):
                    self.logger.logWithModuleTag("Gist queue fetch response failure: \(error)", level: .debug)
                    completionHandler(.failure(error))
                }
            })
        } catch {
            logger.logWithModuleTag("Gist queue fetch response error: \(error)", level: .debug)
            completionHandler(.failure(error))
        }
    }

    private func processQueueResponse(
        statusCode: Int,
        body: Data,
        cache: QueueCacheContext,
        inbox: QueueInboxContext,
        completionHandler: @escaping (Result<[Message]?, Error>) -> Void
    ) {
        switch statusCode {
        case 304:
            // When SSE rewrote the cached inbox after the request, the replay is that newer list with the local opened
            // statuses on top, so it replaces the raw SSE list in the store unless another snapshot lands first.
            // Checked before the body is read: the other order could publish a body read before the rewrite as new.
            let replayInbox = sseRewroteInbox(since: cache.sseRevisions)
                ? QueueInboxContext(sseRevision: cache.state.sseInboxRevision, enabledHeader: inbox.enabledHeader)
                : inbox
            guard let lastCachedResponse = cachedResponse(for: cache.owner) else {
                return completionHandler(.success(nil))
            }

            do {
                let userQueue = try parseResponseBody(lastCachedResponse, fromCache: true, inbox: replayInbox)
                let processedQueue = processAnonymousMessages(userQueue, fromCache: true)

                completionHandler(.success(processedQueue))
            } catch {
                completionHandler(.failure(error))
            }
        case 204:
            // An authoritative empty queue, not a failure: parsing the empty body would
            // throw, stranding stale rows on screen and skipping the inbox pipeline.
            // The cached 200 body goes too (bar lists SSE rewrote after the request), so a
            // later 304 cannot re-parse it and republish the rows this response just cleared.
            clearCachedResponse(owner: cache.owner, sseRevisions: cache.sseRevisions)
            clearOpenedStatuses(unlessSseRewroteInboxSince: cache.sseRevisions)
            publishInboxMessages([], inbox: inbox)
            completionHandler(.success([]))
        default:
            do {
                let userQueue = try parseResponseBody(body, fromCache: false, inbox: inbox)

                // Clear cache only on successful 200 response after successful parsing
                if statusCode == 200 {
                    clearOpenedStatuses(unlessSseRewroteInboxSince: cache.sseRevisions)
                }

                cacheResponse(body, owner: cache.owner, sseRevisions: cache.sseRevisions, state: cache.state)
                let processedQueue = processAnonymousMessages(userQueue, fromCache: false)

                completionHandler(.success(processedQueue))
            } catch {
                completionHandler(.failure(error))
            }
        }
    }

    /// Whether SSE rewrote the cached inbox after a request that read `sseRevisions` went out.
    private func sseRewroteInbox(since sseRevisions: [QueueMessageList: Int]) -> Bool {
        cachedResponseLock.lock()
        defer { cachedResponseLock.unlock() }
        return Self.sseListRevisions[.inbox] != sseRevisions[.inbox]
    }

    /// A fresh 200 or 204 makes the server's opened flags current, so the local ones go. When SSE rewrote the
    /// inbox after the request, the cache keeps that SSE list (see `cacheResponse`), so it keeps its opened statuses too.
    private func clearOpenedStatuses(unlessSseRewroteInboxSince sseRevisions: [QueueMessageList: Int]) {
        guard !sseRewroteInbox(since: sseRevisions) else {
            logger.logWithModuleTag("Gist: Keeping local inbox opened statuses, SSE updated the inbox after this response was requested", level: .debug)
            return
        }
        inboxMessageCache.clearAll()
    }

    /// Processes anonymous messages from the server response.
    /// - Stores anonymous messages locally with expiry
    /// - Filters out server-provided anonymous messages from the queue
    /// - Retrieves eligible anonymous messages from local storage
    /// - Combines regular messages with eligible anonymous messages
    private func processAnonymousMessages(_ userQueue: [InAppMessageResponse]?, fromCache: Bool) -> [Message]? {
        guard let userQueue = userQueue else {
            return nil
        }

        // Convert to Message objects and separate anonymous from regular in one pass
        let allMessages = userQueue.map { $0.toMessage() }
        let (anonymousMessages, regularMessages) = allMessages.reduce(into: ([Message](), [Message]())) { result, message in
            if message.isAnonymousMessage {
                result.0.append(message)
            } else {
                result.1.append(message)
            }
        }

        // A replay without broadcasts keeps the store (it may hold another user's) and shows none
        let replayWithoutBroadcasts = fromCache && anonymousMessages.isEmpty
        // Update local store with anonymous messages from server
        if !replayWithoutBroadcasts {
            anonymousMessageManager.updateMessagesLocalStore(messages: anonymousMessages)
        }

        // Get eligible anonymous messages from local storage
        let eligibleAnonymousMessages = replayWithoutBroadcasts ? [] : anonymousMessageManager.getEligibleMessages()

        // Combine regular messages with eligible anonymous messages
        let combinedMessages = regularMessages + eligibleAnonymousMessages

        logger.logWithModuleTag(
            "Processed messages: \(regularMessages.count) regular + \(eligibleAnonymousMessages.count) eligible anonymous = \(combinedMessages.count) total",
            level: .debug
        )

        return combinedMessages
    }

    private func parseResponseBody(_ responseBody: Data, fromCache: Bool, inbox: QueueInboxContext) throws -> [InAppMessageResponse] {
        guard let responseObject = try JSONSerialization.jsonObject(
            with: responseBody,
            options: .allowFragments
        ) as? [String: Any] else {
            logger.logWithModuleTag("Failed to parse queue response, not a JSON object", level: .error)
            return []
        }

        let queueResponse = QueueMessagesResponse(dictionary: responseObject)
        let inboxMessages = queueResponse.inboxMessages
        let inAppMessages = queueResponse.inAppMessages
        logger.logWithModuleTag("Found \(inAppMessages.count) in-app messages, \(inboxMessages.count) inbox messages", level: .debug)

        // For cached responses (304), apply locally cached opened status to preserve user's changes.
        // For fresh responses (200), use server's data as source of truth.
        let inboxMessagesMapped: [InboxMessage]
        if fromCache {
            // 304: Apply cached opened status if available
            inboxMessagesMapped = inboxMessages.map { item -> InboxMessage in
                let message = InboxMessageFactory.fromResponse(item)
                if let cachedOpened = inboxMessageCache.getOpenedStatus(queueId: message.queueId) {
                    return message.copy(opened: cachedOpened)
                }
                return message
            }
        } else {
            // Fresh response: Use server data
            inboxMessagesMapped = inboxMessages.map { InboxMessageFactory.fromResponse($0) }
        }
        publishInboxMessages(inboxMessagesMapped, inbox: inbox, fromCache: fromCache)
        return inAppMessages
    }

    /// Publishes the poll's inbox messages to the store, then runs the visual-inbox pipeline.
    ///
    /// Ordered within one task: the pipeline reads messages live from the store, so it has to
    /// observe the just-applied set rather than a stale one. The store skips the messages when an SSE inbox
    /// snapshot moved `sseInboxRevision` past `inbox.sseRevision`.
    private func publishInboxMessages(_ messages: [InboxMessage], inbox: QueueInboxContext, fromCache: Bool = false) {
        let processTask = inAppMessageManager.dispatch(action: .processInboxMessages(messages: messages, expectedSseRevision: inbox.sseRevision, fromCache: fromCache))
        let repository = visualInboxRepository
        Task { [weak self] in
            await processTask.value
            await self?.runInboxPipeline(repository: repository, enabledHeader: inbox.enabledHeader)
        }
    }

    private func updatePollingInterval(headers: [AnyHashable: Any]) {
        guard let newPollingIntervalString = headers["x-gist-queue-polling-interval"] as? String,
              let newPollingInterval = Double(newPollingIntervalString) else { return }

        inAppMessageManager.fetchState { [weak self] state in
            guard let self = self, newPollingInterval != state.pollInterval else { return }

            logger.logWithModuleTag("Updating polling interval to: \(newPollingInterval) seconds", level: .debug)
            inAppMessageManager.dispatch(action: .setPollingInterval(interval: newPollingInterval))
        }
    }

    private func updateSseFlag(headers: [AnyHashable: Any]) {
        // Check for SSE flag in headers
        if let sseHeaderValue = headers["x-cio-use-sse"] as? String {
            logger.logWithModuleTag("X-CIO-Use-SSE header found with value: '\(sseHeaderValue)'", level: .info)
            let useSse = sseHeaderValue.lowercased() == "true"

            inAppMessageManager.fetchState { [weak self] state in
                guard let self = self else { return }

                // Only update if the value has changed
                if state.useSse != useSse {
                    logger.logWithModuleTag("SSE flag changing from \(state.useSse) to \(useSse)", level: .info)
                    inAppMessageManager.dispatch(action: .setSseEnabled(enabled: useSse))
                } else {
                    logger.logWithModuleTag("SSE flag unchanged, remains: \(useSse)", level: .debug)
                }
            }
        } else {
            logger.logWithModuleTag("X-CIO-Use-SSE header not present in response", level: .debug)
        }
    }

    /// Reads the `x-cio-inbox-enabled` flag, or `nil` when absent (leaving the cached value).
    ///
    /// Uses `value(forHTTPHeaderField:)` because it matches case-insensitively, unlike an
    /// `allHeaderFields` subscript.
    private func readInboxEnabledHeader(response: HTTPURLResponse) -> Bool? {
        guard let inboxHeaderValue = response.value(forHTTPHeaderField: "x-cio-inbox-enabled") else {
            logger.logWithModuleTag("[CIO-Inbox] x-cio-inbox-enabled header not present in response", level: .debug)
            return nil
        }

        let enabled = inboxHeaderValue.lowercased() == "true"
        logger.logWithModuleTag("[CIO-Inbox] x-cio-inbox-enabled header read: '\(inboxHeaderValue)' -> \(enabled)", level: .info)
        return enabled
    }

    /// Ordered visual-inbox data pipeline run after a poll is parsed.
    ///
    /// Steps run sequentially so they cannot race:
    ///  1. Persist the enablement flag (when the header was present) and detect a `false → true`
    ///     transition for logging.
    ///  2. Always run `enableAndLoad()` so `loadState` is recomputed every poll. `enableAndLoad()`
    ///     self-gates: when the inbox is disabled it sets `loadState = .hidden` and returns without
    ///     fetching; when enabled it performs the initial load (on a transition) or short-circuits on
    ///     a fresh templates/branding cache (later polls), with an in-flight guard preventing
    ///     duplicate concurrent fetches. Calling it unconditionally ensures a workspace that DISABLES
    ///     the inbox flips `loadState` to hidden instead of being left stale at `.visible`. Messages
    ///     are read live from the in-app store at that point, so there is no separate cache here.
    private func runInboxPipeline(
        repository: VisualInboxRepository,
        enabledHeader: Bool?
    ) async {
        // 1) Persist enablement (only when the header was present this poll).
        var previouslyEnabled: Bool?
        if let enabledHeader = enabledHeader {
            previouslyEnabled = await repository.setInboxEnabled(enabledHeader)
            if enabledHeader != previouslyEnabled {
                logger.logWithModuleTag("[CIO-Inbox] enablement transition: \(previouslyEnabled.map(String.init) ?? "unset") -> \(enabledHeader)", level: .info)
            }
        }

        // 2) Always recompute via enableAndLoad(). It self-gates on the disabled case (sets
        //    loadState = .hidden and returns). Only log a fetch when the inbox is actually enabled.
        let enabledNow = await repository.isInboxEnabled
        if enabledNow {
            if previouslyEnabled == false {
                logger.logWithModuleTag("[CIO-Inbox] fetch triggered (enablement false→true transition)", level: .info)
            } else {
                logger.logWithModuleTag("[CIO-Inbox] fetch triggered (enabled poll; fetch-if-missing)", level: .debug)
            }
        }
        await repository.enableAndLoad()
    }
}

/// How a queue response's inbox is published.
private struct QueueInboxContext {
    /// The `sseInboxRevision` the store applies the inbox at (see `InAppMessageAction.processInboxMessages`).
    let sseRevision: Int
    /// The `x-cio-inbox-enabled` header, or nil when absent.
    let enabledHeader: Bool?
}

// MARK: - SSE deliveries

extension QueueManager {
    /// Writes an SSE list over the cached one so a 304 replays it; the in-app list keeps cached broadcasts.
    func cacheSseMessages(_ list: QueueMessageList, messagesJson: String, streamKey: QueueFetchKey?, currentState: InAppMessageState) {
        guard let owner = streamKey?.cacheOwner, QueueFetchKey(state: currentState) == streamKey else { return }
        guard let parsed = (try? JSONSerialization.jsonObject(with: Data(messagesJson.utf8))) as? [Any] else {
            logger.logWithModuleTag("Gist: Could not save SSE \(list.rawValue) to the cached queue", level: .debug)
            return
        }
        // Under the lock, so a delete the server accepts meanwhile is left out here or by its own cache update
        Self.updateCachedList(list, owner: owner, keyValueStore: keyValueStore, fromSse: true) { cached in
            let messages = withoutRemoved(parsed, list, state: currentState)
            return list == .inApp ? messages + cachedBroadcasts(in: cached, missingFrom: messages) : messages
        }
    }
}
