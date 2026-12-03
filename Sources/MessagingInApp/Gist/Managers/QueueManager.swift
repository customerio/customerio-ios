import CioInternalCommon
import Foundation

// sourcery: InjectRegisterShared = "QueueManager"
// sourcery: InjectSingleton
class QueueManager {
    private var keyValueStore: SharedKeyValueStorage
    private let gistQueueNetwork: GistQueueNetwork
    private let inAppMessageManager: InAppMessageManager
    private let anonymousMessageManager: AnonymousMessageManager
    private let inboxMessageCache: InboxMessageCacheManager
    private let visualInboxRepository: VisualInboxRepository
    private let logger: Logger

    // The cached body and its owner are read and written as a pair, so two overlapping responses
    // can't leave one response's body stored under the other's owner.
    private let cachedResponseLock = QueueManager.sharedCachedResponseLock

    private var cachedFetchUserQueueResponse: Data? {
        get {
            keyValueStore.data(.inAppUserQueueFetchCachedResponse)
        }
        set {
            keyValueStore.setData(newValue, forKey: .inAppUserQueueFetchCachedResponse)
        }
    }

    private var cachedFetchUserQueueResponseOwner: String? {
        get {
            keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner)
        }
        set {
            keyValueStore.setString(newValue, forKey: .inAppUserQueueFetchCachedResponseOwner)
        }
    }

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
        inboxMessageCache.clearAll()
    }

    func fetchUserQueue(state: InAppMessageState, completionHandler: @escaping (Result<[Message]?, Error>) -> Void) {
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
                            owner: requestKey?.cacheOwner,
                            sseRevisions: sseRevisions,
                            state: currentState,
                            inboxEnabledHeader: inboxEnabledHeader,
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
        owner: String?,
        sseRevisions: [QueueMessageList: Int],
        state: InAppMessageState,
        inboxEnabledHeader: Bool?,
        completionHandler: @escaping (Result<[Message]?, Error>) -> Void
    ) {
        switch statusCode {
        case 304:
            guard let lastCachedResponse = cachedResponse(for: owner) else {
                return completionHandler(.success(nil))
            }

            do {
                let userQueue = try parseResponseBody(lastCachedResponse, fromCache: true, inboxEnabledHeader: inboxEnabledHeader)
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
            clearCachedResponse(owner: owner, sseRevisions: sseRevisions)
            publishInboxMessages([], inboxEnabledHeader: inboxEnabledHeader)
            completionHandler(.success([]))
        default:
            do {
                let userQueue = try parseResponseBody(body, fromCache: false, inboxEnabledHeader: inboxEnabledHeader)

                // Clear cache only on successful 200 response after successful parsing
                if statusCode == 200 {
                    inboxMessageCache.clearAll()
                }

                cacheResponse(body, owner: owner, sseRevisions: sseRevisions, state: state)
                let processedQueue = processAnonymousMessages(userQueue, fromCache: false)

                completionHandler(.success(processedQueue))
            } catch {
                completionHandler(.failure(error))
            }
        }
    }

    /// The cached body a 304 may replay for `owner`. The server answers 304 per user ("nothing changed
    /// since this user was last sent their queue"), so a body fetched for anyone else is never the
    /// answer. A body cached before owners were recorded (an older SDK version) is taken as the
    /// requester's, the way it was always replayed, and stamped with them.
    private func cachedResponse(for owner: String?) -> Data? {
        guard let owner else { return nil }

        cachedResponseLock.lock()
        defer { cachedResponseLock.unlock() }

        guard let body = cachedFetchUserQueueResponse else { return nil }
        guard let storedOwner = cachedFetchUserQueueResponseOwner else {
            cachedFetchUserQueueResponseOwner = owner
            return body
        }
        return storedOwner == owner ? body : nil
    }

    private func cacheResponse(_ body: Data, owner: String?, sseRevisions: [QueueMessageList: Int], state: InAppMessageState) {
        cachedResponseLock.lock()
        defer { cachedResponseLock.unlock() }

        let newerLists = QueueMessageList.allCases.filter { Self.sseListRevisions[$0] != sseRevisions[$0] }
        cachedFetchUserQueueResponse = withoutRemoved(keepCachedLists(newerLists, in: body, owner: owner), state: state)
        cachedFetchUserQueueResponseOwner = owner
    }

    /// Clears the cached body for a 204, keeping the lists SSE rewrote after the request, as a 200 does.
    private func clearCachedResponse(owner: String?, sseRevisions: [QueueMessageList: Int]) {
        cachedResponseLock.lock()
        let newerLists = QueueMessageList.allCases.filter { Self.sseListRevisions[$0] != sseRevisions[$0] }
        let keepsSseLists = !newerLists.isEmpty && owner != nil && cachedFetchUserQueueResponseOwner == owner
        cachedFetchUserQueueResponse = keepsSseLists ? keepCachedLists(newerLists, in: Self.emptyQueueBodyData, owner: owner) : nil
        cachedFetchUserQueueResponseOwner = keepsSseLists ? owner : nil
        cachedResponseLock.unlock()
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

        // Update local store with anonymous messages from server; a replay without broadcasts keeps the stored ones
        if !fromCache || !anonymousMessages.isEmpty {
            anonymousMessageManager.updateMessagesLocalStore(messages: anonymousMessages)
        }

        // Get eligible anonymous messages from local storage
        let eligibleAnonymousMessages = anonymousMessageManager.getEligibleMessages()

        // Combine regular messages with eligible anonymous messages
        let combinedMessages = regularMessages + eligibleAnonymousMessages

        logger.logWithModuleTag(
            "Processed messages: \(regularMessages.count) regular + \(eligibleAnonymousMessages.count) eligible anonymous = \(combinedMessages.count) total",
            level: .debug
        )

        return combinedMessages
    }

    private func parseResponseBody(_ responseBody: Data, fromCache: Bool, inboxEnabledHeader: Bool?) throws -> [InAppMessageResponse] {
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
        publishInboxMessages(inboxMessagesMapped, inboxEnabledHeader: inboxEnabledHeader)
        return inAppMessages
    }

    /// Publishes the poll's inbox messages to the store, then runs the visual-inbox pipeline.
    ///
    /// Ordered within one task: the pipeline reads messages live from the store, so it has to
    /// observe the just-applied set rather than a stale one.
    private func publishInboxMessages(_ messages: [InboxMessage], inboxEnabledHeader: Bool?) {
        let processTask = inAppMessageManager.dispatch(action: .processInboxMessages(messages: messages))
        let repository = visualInboxRepository
        Task { [weak self] in
            await processTask.value
            await self?.runInboxPipeline(repository: repository, enabledHeader: inboxEnabledHeader)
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

// MARK: - SSE deliveries

extension QueueManager {
    /// Writes an SSE list over the cached one so a 304 replays it; the in-app list keeps cached broadcasts.
    func cacheSseMessages(_ list: QueueMessageList, messagesJson: String, streamKey: QueueFetchKey?, currentState: InAppMessageState) {
        guard let owner = streamKey?.cacheOwner, QueueFetchKey(state: currentState) == streamKey else { return }
        guard let parsed = (try? JSONSerialization.jsonObject(with: Data(messagesJson.utf8))) as? [Any] else {
            logger.logWithModuleTag("Gist: Could not save SSE \(list.rawValue) to the cached queue", level: .debug)
            return
        }
        let messages = withoutRemoved(parsed, list, state: currentState)

        Self.updateCachedList(list, owner: owner, keyValueStore: keyValueStore, fromSse: true) { cached in
            list == .inApp ? messages + cachedBroadcasts(in: cached, missingFrom: messages) : messages
        }
    }

    /// Keeps the cached copy of each of `lists`, which SSE rewrote after the response was requested.
    private func keepCachedLists(_ lists: [QueueMessageList], in responseBody: Data, owner: String?) -> Data {
        guard !lists.isEmpty, owner != nil, cachedFetchUserQueueResponseOwner == owner,
              let cachedData = cachedFetchUserQueueResponse,
              let cached = (try? JSONSerialization.jsonObject(with: cachedData)) as? [String: Any],
              var body = (try? JSONSerialization.jsonObject(with: responseBody)) as? [String: Any]
        else { return responseBody }

        for list in lists {
            guard var kept = cached[list.rawValue] as? [Any] else { continue }
            if list == .inApp {
                // Only a 200 carries broadcasts, so this one's replace the cached ones.
                kept = kept.filter { !isBroadcast($0) }
                kept += cachedBroadcasts(in: body[list.rawValue], missingFrom: kept)
            }
            body[list.rawValue] = kept
        }
        return (try? JSONSerialization.data(withJSONObject: body)) ?? responseBody
    }

    /// Messages deleted or viewed in this process stay out of later snapshots, as they do in memory.
    private func withoutRemoved(_ responseBody: Data, state: InAppMessageState) -> Data {
        guard !state.deletedInboxMessageIds.isEmpty || !state.shownMessageQueueIds.isEmpty,
              var body = (try? JSONSerialization.jsonObject(with: responseBody)) as? [String: Any]
        else { return responseBody }

        for list in QueueMessageList.allCases {
            if let messages = body[list.rawValue] as? [Any] {
                body[list.rawValue] = withoutRemoved(messages, list, state: state)
            }
        }
        return (try? JSONSerialization.data(withJSONObject: body)) ?? responseBody
    }

    private func withoutRemoved(_ messages: [Any], _ list: QueueMessageList, state: InAppMessageState) -> [Any] {
        let removed = list == .inbox ? state.deletedInboxMessageIds : state.shownMessageQueueIds
        guard !removed.isEmpty else { return messages }
        return messages.filter { entry in
            guard let queueId = (entry as? [String: Any])?["queueId"] as? String, removed.contains(queueId) else { return true }
            return list == .inApp && isBroadcast(entry)
        }
    }

    private func isBroadcast(_ entry: Any) -> Bool {
        (entry as? [String: Any]).flatMap { InAppMessageResponse(dictionary: $0) }?.toMessage().isAnonymousMessage == true
    }

    private func cachedBroadcasts(in cached: Any?, missingFrom messages: [Any]) -> [Any] {
        let queueIds = Set(messages.compactMap { ($0 as? [String: Any])?["queueId"] as? String })
        return ((cached as? [[String: Any]]) ?? []).filter { entry in
            guard let message = InAppMessageResponse(dictionary: entry)?.toMessage() else { return false }
            return message.isAnonymousMessage && !queueIds.contains(message.queueId ?? "")
        }
    }
}
