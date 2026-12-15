import CioInternalCommon
import Foundation

// sourcery: InjectRegisterShared = "LogManager"
class LogManager {
    let gistQueueNetwork: GistQueueNetwork
    let inboxMessageCache: InboxMessageCacheManager

    // In-flight opened-status requests per message, used to settle the cached status.
    private struct OpenedStatusRequests {
        var confirmed: Bool?
        var confirmedGeneration = 0
        var latestGeneration = 0
        var latestOpened: Bool?
        var pending = 0
    }

    private var openedStatusRequests: [String: OpenedStatusRequests] = [:]
    private let openedStatusLock = NSLock()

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
        let generation = startOpenedStatusRequest(queueId: queueId, opened: opened)
        let finish: (Bool) -> Void = { [weak self] succeeded in
            self?.finishOpenedStatusRequest(queueId: queueId, generation: generation, opened: opened, succeeded: succeeded)
        }
        do {
            try gistQueueNetwork.request(
                state: state,
                request: LogEndpoint.updateInboxMessageOpened(queueId: queueId, opened: opened),
                completionHandler: { response in
                    switch response {
                    case .success(let (_, response)):
                        if response.statusCode == 200 {
                            finish(true)
                            completionHandler(.success(()))
                        } else {
                            finish(false)
                            completionHandler(.failure(GistNetworkError.requestFailed))
                        }
                    case .failure(let error):
                        finish(false)
                        completionHandler(.failure(error))
                    }
                }
            )
        } catch {
            finish(false)
            completionHandler(.failure(error))
        }
    }

    private func startOpenedStatusRequest(queueId: String, opened: Bool) -> Int {
        openedStatusLock.lock()
        defer { openedStatusLock.unlock() }

        var requests = pendingOpenedStatusRequests(queueId: queueId) ?? OpenedStatusRequests(confirmed: inboxMessageCache.getOpenedStatus(queueId: queueId))
        inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: opened)
        requests.pending += 1
        requests.latestOpened = opened
        requests.latestGeneration += 1
        openedStatusRequests[queueId] = requests
        return requests.latestGeneration
    }

    // The newest request's value stands unless it failed, then the newest confirmed one does
    private func finishOpenedStatusRequest(queueId: String, generation: Int, opened: Bool, succeeded: Bool) {
        openedStatusLock.lock()
        defer { openedStatusLock.unlock() }

        guard var requests = pendingOpenedStatusRequests(queueId: queueId) else { return }
        if succeeded, generation > requests.confirmedGeneration {
            requests.confirmed = opened
            requests.confirmedGeneration = generation
        }
        if !succeeded, generation == requests.latestGeneration { requests.latestOpened = nil }
        requests.pending -= 1
        openedStatusRequests[queueId] = requests.pending == 0 ? nil : requests
        if let status = requests.latestOpened ?? requests.confirmed {
            inboxMessageCache.saveOpenedStatus(queueId: queueId, opened: status)
        } else {
            inboxMessageCache.clearOpenedStatus(queueId: queueId)
        }
    }

    // No cached status while requests are in flight means a fresh fetch, a delete or a reset cleared it after they
    // started: the server's flag is current, so a value confirmed before then must not be restored. Its generation
    // stays, so a success older than it can't take its place either
    private func pendingOpenedStatusRequests(queueId: String) -> OpenedStatusRequests? {
        guard var requests = openedStatusRequests[queueId] else { return nil }
        if inboxMessageCache.getOpenedStatus(queueId: queueId) == nil {
            requests.confirmed = nil
        }
        return requests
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
