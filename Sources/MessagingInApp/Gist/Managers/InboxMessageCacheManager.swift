import CioInternalCommon
import Foundation

// sourcery: InjectRegisterShared = "InboxMessageCacheManager"
// sourcery: InjectSingleton
class InboxMessageCacheManager {
    private let keyValueStore: SharedKeyValueStorage
    private let logger: Logger
    private let lock = NSLock()

    // Queue ids this process's views and deletes removed from the cached queue body, per list. An SSE
    // snapshot or a poll response the server built before applying them can still carry them, so every
    // write of the cached body drops them again. Guarded by `QueueManager.sharedCachedResponseLock`.
    private var removedQueueIds: [QueueMessageList: Set<String>] = [:]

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

    /// Drops a message from the queue body a 304 replays once the server has dropped it from the queue (a
    /// logged view or delete), so a replay after a restart doesn't bring it back. Only a body cached for
    /// `state`'s identity is updated; every later write of the body leaves it out too.
    func removeFromCachedQueue(_ list: QueueMessageList, queueId: String, state: InAppMessageState) {
        QueueManager.sharedCachedResponseLock.lock()
        removedQueueIds[list, default: []].insert(queueId)
        QueueManager.sharedCachedResponseLock.unlock()

        guard let owner = QueueFetchKey(state: state)?.cacheOwner else { return }
        QueueManager.updateCachedList(list, owner: owner, keyValueStore: keyValueStore, inboxMessageCache: self) { $0 }
    }

    /// Drops the messages this process's views and deletes removed from a queue response `body`. Call
    /// holding `QueueManager.sharedCachedResponseLock`.
    func dropRemovedMessages(from body: inout [String: Any]) {
        for (list, queueIds) in removedQueueIds {
            guard let entries = body[list.rawValue] as? [Any] else { continue }
            body[list.rawValue] = entries.filter { entry in
                guard let queueId = (entry as? [String: Any])?["queueId"] as? String else { return true }
                return !queueIds.contains(queueId)
            }
        }
    }

    /// A 200 body to cache, without the removed messages. Call holding `QueueManager.sharedCachedResponseLock`.
    func withoutRemovedMessages(_ body: Data) -> Data {
        guard removedQueueIds.values.contains(where: { !$0.isEmpty }),
              var json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
        else { return body }
        dropRemovedMessages(from: &json)
        return (try? JSONSerialization.data(withJSONObject: json)) ?? body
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
