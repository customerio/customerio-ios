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
        // Cached before the request so a 304 replayed while it is in flight keeps the change
        let previousOpened = inboxMessageCache.getOpenedStatus(queueId: queueId)
        inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: opened)
        let restorePreviousOpened = { [inboxMessageCache] in
            if let previousOpened {
                inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: previousOpened)
            } else {
                inboxMessageCache.clearOpenedStatus(queueId: queueId)
            }
        }
        do {
            try gistQueueNetwork.request(
                state: state,
                request: LogEndpoint.updateInboxMessageOpened(queueId: queueId, opened: opened),
                completionHandler: { [weak self] response in
                    switch response {
                    case .success(let (_, response)):
                        if response.statusCode == 200 {
                            // Cached again in case a 200 fetched meanwhile cleared it
                            self?.inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: opened)
                            completionHandler(.success(()))
                        } else {
                            restorePreviousOpened()
                            completionHandler(.failure(GistNetworkError.requestFailed))
                        }
                    case .failure(let error):
                        restorePreviousOpened()
                        completionHandler(.failure(error))
                    }
                }
            )
        } catch {
            restorePreviousOpened()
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
                        if response.statusCode == 200 {
                            // Clear any cached opened status for deleted message only after successful deletion
                            self?.inboxMessageCache.clearOpenedStatus(queueId: queueId)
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
