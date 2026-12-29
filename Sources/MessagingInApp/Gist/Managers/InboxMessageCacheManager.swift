import CioInternalCommon
import Foundation

// sourcery: InjectRegisterShared = "InboxMessageCacheManager"
// sourcery: InjectSingleton
class InboxMessageCacheManager {
    private let keyValueStore: SharedKeyValueStorage
    private let logger: Logger
    private let lock = NSRecursiveLock()
    /// Inbox deletes the server accepted. A pending or failed one can still be retried or undone, so its message stays cached.
    private let confirmedDeleteIds = Synchronized<Set<String>>([])
    /// Opened statuses whose requests are in flight, oldest first per message. Guarded by `lock`.
    private var pendingOpenedStatuses: [String: [(id: UUID, opened: Bool)]] = [:]

    init(keyValueStore: SharedKeyValueStorage, logger: Logger) {
        self.keyValueStore = keyValueStore
        self.logger = logger
    }

    /// Retrieves the opened status for a specific inbox message: the latest one in flight, or else the cached one.
    /// - Parameter queueId: The unique identifier for the inbox message
    /// - Returns: The opened status, or nil if none is in flight or cached
    func getOpenedStatus(queueId: String) -> Bool? {
        lock.lock()
        defer { lock.unlock() }

        return pendingOpenedStatuses[queueId]?.last?.opened ?? getAllOpenedStatuses()[queueId]
    }

    /// Records `opened` as in flight until its request finishes. A poll that gets a 304 response before then keeps
    /// this status.
    /// - Returns: The id to pass to `finishOpenedStatusRequest`
    func startOpenedStatusRequest(queueId: String, opened: Bool) -> UUID {
        lock.lock()
        defer { lock.unlock() }

        let id = UUID()
        pendingOpenedStatuses[queueId, default: []].append((id, opened))
        return id
    }

    /// Caches the status if its request succeeded and drops it if not. Ignored once a newer request has succeeded.
    func finishOpenedStatusRequest(id: UUID, queueId: String, succeeded: Bool) {
        lock.lock()
        defer { lock.unlock() }

        guard var pending = pendingOpenedStatuses[queueId], let index = pending.firstIndex(where: { $0.id == id }) else { return }
        let finished = pending[index]
        pending.removeSubrange((succeeded ? 0 : index) ... index)
        pendingOpenedStatuses[queueId] = pending.isEmpty ? nil : pending

        if succeeded { saveOpenedStatus(queueId: queueId, opened: finished.opened) }
    }

    /// Saves the opened status for a specific inbox message.
    /// - Parameters:
    ///   - queueId: The unique identifier for the inbox message
    ///   - opened: The opened status to cache
    func saveOpenedStatus(queueId: String, opened: Bool) {
        lock.lock()
        defer { lock.unlock() }

        var statusDict = getAllOpenedStatuses()
        statusDict[queueId] = opened
        setAllOpenedStatuses(statusDict)
    }

    /// Clears the cached opened status for a specific inbox message.
    /// - Parameter queueId: The unique identifier for the inbox message
    func clearOpenedStatus(queueId: String) {
        lock.lock()
        defer { lock.unlock() }

        var statusDict = getAllOpenedStatuses()
        statusDict.removeValue(forKey: queueId)
        setAllOpenedStatuses(statusDict)
    }

    /// Clears all cached opened statuses.
    /// Called when user logs out or state is reset.
    func clearAll() {
        lock.lock()
        defer { lock.unlock() }

        keyValueStore.setData(nil, forKey: .inboxMessagesOpenedStatus)
    }

    /// Drops the opened statuses still in flight, so a request that finishes later saves nothing.
    /// This is separate from `clearAll` because a 200 poll also calls `clearAll` and must keep these statuses.
    func dropPendingOpenedStatuses() {
        lock.lock()
        defer { lock.unlock() }

        pendingOpenedStatuses = [:]
    }

    func confirmDelete(queueId: String) {
        confirmedDeleteIds.mutating { _ = $0.insert(queueId) }
    }

    var confirmedDeletes: Set<String> {
        confirmedDeleteIds.wrappedValue
    }

    func retainConfirmedDeletes(_ hidden: Set<String>) -> Set<String> {
        confirmedDeleteIds.mutating { ids in
            ids.formIntersection(hidden)
            return ids
        }
    }

    func clearConfirmedDeletes() {
        confirmedDeleteIds.wrappedValue = []
    }

    /// Drops a viewed or deleted message from the cached queue body, so a 304 doesn't replay it.
    func removeFromCachedQueue(_ list: QueueMessageList, queueId: String, state: InAppMessageState) {
        guard let owner = QueueFetchKey(state: state)?.cacheOwner else { return }
        QueueManager.updateCachedList(list, owner: owner, keyValueStore: keyValueStore) { cached in
            cached?.filter { (($0 as? [String: Any])?["queueId"] as? String) != queueId }
        }
    }

    // MARK: - Private Methods

    private func getAllOpenedStatuses() -> [String: Bool] {
        guard let data = keyValueStore.data(.inboxMessagesOpenedStatus),
              let statusDict = try? JSONDecoder().decode([String: Bool].self, from: data)
        else {
            return [:]
        }
        return statusDict
    }

    private func setAllOpenedStatuses(_ statusDict: [String: Bool]) {
        guard let data = try? JSONEncoder().encode(statusDict) else {
            logger.logWithModuleTag("Failed to encode inbox opened status", level: .error)
            return
        }
        keyValueStore.setData(data, forKey: .inboxMessagesOpenedStatus)
    }
}

enum QueueMessageList: String, CaseIterable {
    case inApp = "inAppMessages"
    case inbox = "inboxMessages"
}

/// A queue response's cache owner and SSE revisions at request time, plus the current state.
struct QueueCacheContext {
    let owner: String?
    let sseRevisions: [QueueMessageList: Int]
    let state: InAppMessageState
}

// MARK: - Cached queue body

extension QueueManager {
    /// Guards every read-modify-write of the cached queue body.
    static let sharedCachedResponseLock = NSLock()

    /// Bumped by each SSE write to a list, so a 200 requested before it keeps that list. Guarded by the lock.
    static var sseListRevisions: [QueueMessageList: Int] = [:]

    private static var emptyQueueBody: [String: Any] {
        [QueueMessageList.inApp.rawValue: [Any](), QueueMessageList.inbox.rawValue: [Any]()]
    }

    static var emptyQueueBodyData: Data {
        (try? JSONSerialization.data(withJSONObject: emptyQueueBody)) ?? Data("{}".utf8)
    }

    /// The body cached for `owner`, or one cached before owners were recorded (an older SDK). Call under the lock.
    private static func cachedBody(for owner: String, in keyValueStore: SharedKeyValueStorage) -> Data? {
        let storedOwner = keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner)
        return storedOwner == nil || storedOwner == owner ? keyValueStore.data(.inAppUserQueueFetchCachedResponse) : nil
    }

    /// Replaces `list` in the body cached for `owner` with what `update` returns (nil leaves it).
    static func updateCachedList(
        _ list: QueueMessageList,
        owner: String,
        keyValueStore: SharedKeyValueStorage,
        fromSse: Bool = false,
        update: ([Any]?) -> [Any]?
    ) {
        sharedCachedResponseLock.lock()
        defer { sharedCachedResponseLock.unlock() }

        let storedBody = cachedBody(for: owner, in: keyValueStore).flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
        // The server's 304 doesn't depend on what this device cached, so SSE starts a body for its owner.
        guard var body = storedBody ?? (fromSse ? emptyQueueBody : nil),
              let updatedList = update(body[list.rawValue] as? [Any])
        else { return }

        body[list.rawValue] = updatedList
        guard let updatedBody = try? JSONSerialization.data(withJSONObject: body) else { return }
        keyValueStore.setData(updatedBody, forKey: .inAppUserQueueFetchCachedResponse)
        keyValueStore.setString(owner, forKey: .inAppUserQueueFetchCachedResponseOwner)
        if fromSse { sseListRevisions[list, default: 0] += 1 }
    }

    var cachedFetchUserQueueResponse: Data? {
        get {
            keyValueStore.data(.inAppUserQueueFetchCachedResponse)
        }
        set {
            keyValueStore.setData(newValue, forKey: .inAppUserQueueFetchCachedResponse)
        }
    }

    var cachedFetchUserQueueResponseOwner: String? {
        get {
            keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner)
        }
        set {
            keyValueStore.setString(newValue, forKey: .inAppUserQueueFetchCachedResponseOwner)
        }
    }

    /// The cached body a 304 may replay for `owner`. The server answers 304 per user ("nothing changed
    /// since this user was last sent their queue"), so a body fetched for anyone else is never the
    /// answer. A body cached before owners were recorded (an older SDK version) is taken as the
    /// requester's, the way it was always replayed, and stamped with them.
    func cachedResponse(for owner: String?) -> Data? {
        guard let owner else { return nil }

        Self.sharedCachedResponseLock.lock()
        defer { Self.sharedCachedResponseLock.unlock() }

        guard let body = Self.cachedBody(for: owner, in: keyValueStore) else { return nil }
        if cachedFetchUserQueueResponseOwner == nil {
            cachedFetchUserQueueResponseOwner = owner
        }
        return body
    }

    func cacheResponse(_ body: Data, owner: String?, sseRevisions: [QueueMessageList: Int], state: InAppMessageState) {
        Self.sharedCachedResponseLock.lock()
        defer { Self.sharedCachedResponseLock.unlock() }

        let newerLists = QueueMessageList.allCases.filter { Self.sseListRevisions[$0] != sseRevisions[$0] }
        cachedFetchUserQueueResponse = withoutRemoved(keepCachedLists(newerLists, in: body, owner: owner), state: state)
        cachedFetchUserQueueResponseOwner = owner
    }

    /// Clears the cached body for a 204, keeping the lists SSE rewrote after the request, as a 200 does.
    func clearCachedResponse(owner: String?, sseRevisions: [QueueMessageList: Int]) {
        Self.sharedCachedResponseLock.lock()
        let newerLists = QueueMessageList.allCases.filter { Self.sseListRevisions[$0] != sseRevisions[$0] }
        let keepsSseLists = !newerLists.isEmpty && owner != nil && cachedFetchUserQueueResponseOwner == owner
        cachedFetchUserQueueResponse = keepsSseLists ? keepCachedLists(newerLists, in: Self.emptyQueueBodyData, owner: owner) : nil
        cachedFetchUserQueueResponseOwner = keepsSseLists ? owner : nil
        Self.sharedCachedResponseLock.unlock()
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

    /// Viewed messages, and accepted inbox deletes still hidden in memory, stay out of later snapshots.
    private func withoutRemoved(_ responseBody: Data, state: InAppMessageState) -> Data {
        guard !inboxMessageCache.confirmedDeletes.isEmpty || !state.shownMessageQueueIds.isEmpty,
              var body = (try? JSONSerialization.jsonObject(with: responseBody)) as? [String: Any]
        else { return responseBody }

        for list in QueueMessageList.allCases {
            if let messages = body[list.rawValue] as? [Any] {
                body[list.rawValue] = withoutRemoved(messages, list, state: state)
            }
        }
        return (try? JSONSerialization.data(withJSONObject: body)) ?? responseBody
    }

    func withoutRemoved(_ messages: [Any], _ list: QueueMessageList, state: InAppMessageState) -> [Any] {
        let removed = list == .inbox ? pruneConfirmedDeletes(toHiddenIn: state) : state.shownMessageQueueIds
        guard !removed.isEmpty else { return messages }
        return messages.filter { entry in
            guard let queueId = (entry as? [String: Any])?["queueId"] as? String, removed.contains(queueId) else { return true }
            return list == .inApp && isBroadcast(entry)
        }
    }

    // A confirmed id no longer hidden had its tombstone pruned or predates a logout, so it's dropped and the server's list wins.
    private func pruneConfirmedDeletes(toHiddenIn state: InAppMessageState) -> Set<String> {
        inboxMessageCache.retainConfirmedDeletes(state.deletedInboxMessageIds.union(state.failedInboxDeletes.keys))
    }

    private func isBroadcast(_ entry: Any) -> Bool {
        (entry as? [String: Any]).flatMap { InAppMessageResponse(dictionary: $0) }?.toMessage().isAnonymousMessage == true
    }

    func cachedBroadcasts(in cached: Any?, missingFrom messages: [Any]) -> [Any] {
        let queueIds = Set(messages.compactMap { ($0 as? [String: Any])?["queueId"] as? String })
        return ((cached as? [[String: Any]]) ?? []).filter { entry in
            guard let message = InAppMessageResponse(dictionary: entry)?.toMessage() else { return false }
            return message.isAnonymousMessage && !queueIds.contains(message.queueId ?? "")
        }
    }
}
