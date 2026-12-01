import CioInternalCommon
import Foundation

/// A message list in the queue response, by its key in the response body.
enum QueueMessageList: String {
    case inApp = "inAppMessages"
    case inbox = "inboxMessages"
}

// MARK: - Cached queue body

extension QueueManager {
    /// Guards every read-modify-write of the cached queue body.
    static let sharedCachedResponseLock = NSLock()

    /// Replaces `list` in the body cached for `owner` with what `update` returns (nil leaves it).
    static func updateCachedList(
        _ list: QueueMessageList,
        owner: String,
        keyValueStore: SharedKeyValueStorage,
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
        guard let updatedBody = try? JSONSerialization.data(withJSONObject: body) else { return }
        keyValueStore.setData(updatedBody, forKey: .inAppUserQueueFetchCachedResponse)
    }
}
