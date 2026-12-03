import CioInternalCommon
import Foundation

// sourcery: InjectRegisterShared = "InboxMessageCacheManager"
// sourcery: InjectSingleton
class InboxMessageCacheManager {
    private let keyValueStore: SharedKeyValueStorage
    private let logger: Logger
    private let lock = NSLock()

    init(keyValueStore: SharedKeyValueStorage, logger: Logger) {
        self.keyValueStore = keyValueStore
        self.logger = logger
    }

    /// Retrieves the cached opened status for a specific inbox message.
    /// - Parameter queueId: The unique identifier for the inbox message
    /// - Returns: The cached opened status, or nil if not cached
    func getOpenedStatus(queueId: String) -> Bool? {
        lock.lock()
        defer { lock.unlock() }

        return getAllOpenedStatuses()[queueId]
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

        let storedBody = keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner) == owner
            ? keyValueStore.data(.inAppUserQueueFetchCachedResponse).flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
            : nil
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
}
