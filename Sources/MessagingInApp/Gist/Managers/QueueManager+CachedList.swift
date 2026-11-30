import CioInternalCommon
import Foundation

/// A message list in the queue response, by its key in the response body.
enum QueueMessageList: String {
    case inApp = "inAppMessages"
    case inbox = "inboxMessages"
}

// MARK: - Cached queue body

extension QueueManager {
    /// Every read-modify-write of the cached body takes this lock, whichever object makes it.
    /// `LogManager` updates the body too, and it isn't a singleton.
    static let sharedCachedResponseLock = NSLock()

    /// Replaces `list` in the cached queue body with what `update` returns for the cached list (nil keeps
    /// it), less the messages `inboxMessageCache` recorded as removed, only when the body was cached for `owner`.
    static func updateCachedList(
        _ list: QueueMessageList,
        owner: String,
        keyValueStore: SharedKeyValueStorage,
        inboxMessageCache: InboxMessageCacheManager,
        update: ([Any]?) -> [Any]?
    ) {
        sharedCachedResponseLock.lock()
        defer { sharedCachedResponseLock.unlock() }

        guard keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner) == owner,
              let cachedBody = keyValueStore.data(.inAppUserQueueFetchCachedResponse),
              var body = (try? JSONSerialization.jsonObject(with: cachedBody)) as? [String: Any],
              let updatedList = update(body[list.rawValue] as? [Any])
        else { return }

        body[list.rawValue] = updatedList
        inboxMessageCache.dropRemovedMessages(from: &body)
        guard let updatedBody = try? JSONSerialization.data(withJSONObject: body) else { return }
        keyValueStore.setData(updatedBody, forKey: .inAppUserQueueFetchCachedResponse)
    }
}
