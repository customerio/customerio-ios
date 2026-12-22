import CioInternalCommon
import Foundation

// sourcery: InjectRegisterShared = "LogManager"
class LogManager {
    let gistQueueNetwork: GistQueueNetwork
    let inboxMessageCache: InboxMessageCacheManager

    init(gistQueueNetwork: GistQueueNetwork, inboxMessageCache: InboxMessageCacheManager) {
        self.gistQueueNetwork = gistQueueNetwork
        self.inboxMessageCache = inboxMessageCache
    }

    func logView(state: InAppMessageState, message: Message, completionHandler: @escaping (Result<Void, Error>) -> Void) {
        do {
            if let queueId = message.queueId, let _ = state.userId {
                try gistQueueNetwork.request(
                    state: state,
                    request: LogEndpoint.logUserMessageView(queueId: queueId),
                    completionHandler: { [inboxMessageCache] response in
                        switch response {
                        case .success(let (_, response)):
                            if response.statusCode == 200 {
                                // The server keeps a broadcast after its view; the SDK tracks its frequency from the replay.
                                if !message.isAnonymousMessage {
                                    inboxMessageCache.removeFromCachedQueue(.inApp, queueId: queueId, state: state)
                                }
                                completionHandler(.success(()))
                            } else {
                                completionHandler(.failure(GistNetworkError.requestFailed))
                            }
                        case .failure(let error):
                            completionHandler(.failure(error))
                        }
                    }
                )
            } else {
                try gistQueueNetwork.request(
                    state: state,
                    request: LogEndpoint.logMessageView(messageId: message.messageId),
                    completionHandler: { response in
                        switch response {
                        case .success(let (_, response)):
                            if response.statusCode == 200 {
                                completionHandler(.success(()))
                            } else {
                                completionHandler(.failure(GistNetworkError.requestFailed))
                            }
                        case .failure(let error):
                            completionHandler(.failure(error))
                        }
                    }
                )
            }
        } catch {
            completionHandler(.failure(error))
        }
    }

    func updateInboxMessageOpened(state: InAppMessageState, queueId: String, opened: Bool, completionHandler: @escaping (Result<Void, Error>) -> Void) {
        // Saved before the request, so a 304 poll while it's in flight keeps the new status.
        let previous = inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: opened)
        let rollBack = { [inboxMessageCache] in
            inboxMessageCache.replaceOpenedStatus(queueId: queueId, expected: opened, with: previous)
        }
        do {
            try gistQueueNetwork.request(
                state: state,
                request: LogEndpoint.updateInboxMessageOpened(queueId: queueId, opened: opened),
                completionHandler: { [inboxMessageCache] response in
                    switch response {
                    case .success(let (_, response)):
                        if response.statusCode == 200 {
                            // A 200 poll during the request may have cleared the saved opened status.
                            inboxMessageCache.replaceOpenedStatus(queueId: queueId, expected: nil, with: opened)
                            completionHandler(.success(()))
                        } else {
                            rollBack()
                            completionHandler(.failure(GistNetworkError.requestFailed))
                        }
                    case .failure(let error):
                        rollBack()
                        completionHandler(.failure(error))
                    }
                }
            )
        } catch {
            rollBack()
            completionHandler(.failure(error))
        }
    }

    func markInboxMessageDeleted(state: InAppMessageState, queueId: String, completionHandler: @escaping (Result<Void, Error>) -> Void) {
        do {
            try gistQueueNetwork.request(
                state: state,
                request: LogEndpoint.logUserMessageView(queueId: queueId),
                completionHandler: { [weak self] response in
                    switch response {
                    case .success(let (_, response)):
                        if (200 ..< 300).contains(response.statusCode) {
                            // Clear any cached opened status for deleted message only after successful deletion
                            self?.inboxMessageCache.clearOpenedStatus(queueId: queueId)
                            self?.inboxMessageCache.confirmDelete(queueId: queueId)
                            self?.inboxMessageCache.removeFromCachedQueue(.inbox, queueId: queueId, state: state)
                            completionHandler(.success(()))
                        } else {
                            completionHandler(.failure(GistNetworkError.requestFailed))
                        }
                    case .failure(let error):
                        completionHandler(.failure(error))
                    }
                }
            )
        } catch {
            completionHandler(.failure(error))
        }
    }
}
