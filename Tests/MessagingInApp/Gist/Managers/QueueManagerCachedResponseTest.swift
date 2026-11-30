@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import Foundation
import SharedTests
import XCTest

/// A 304 replays the last cached 200 body. That body belongs to the identity it was fetched for, so
/// after a user switch a 304 must not serve the previous user's messages.
class QueueManagerCachedResponseTest: UnitTest {
    private var gistQueueNetworkMock: GistQueueNetworkMock!
    private var inAppMessageManagerMock: InAppMessageManagerMock!
    private var anonymousMessageManagerMock: AnonymousMessageManagerMock!
    private var queueManager: QueueManager!
    private var logManager: LogManager!

    private var keyValueStore: SharedKeyValueStorage!

    private let body = #"{"inAppMessages":[],"inboxMessages":[{"queueId":"q1","sentAt":"2026-01-01T00:00:00.000Z","topics":["cio_inbox"]}]}"#.data(using: .utf8)!
    private let emptyBody = #"{"inAppMessages":[],"inboxMessages":[]}"#.data(using: .utf8)!
    private let sseInboxJson = #"[{"queueId":"q-sse","sentAt":"2026-11-25T07:07:31.000Z","topics":["cio_inbox"]}]"#
    private let sseInAppJson = #"[{"queueId":"q-sse","priority":1,"messageId":"m-sse"}]"#
    // A broadcast: only a 200 carries these, SSE `messages` never does.
    private let broadcastJson = #"{"queueId":"q-broadcast","priority":1,"messageId":"m-broadcast","properties":{"gist":{"broadcast":{"frequency":{"count":2,"delay":0}}}}}"#

    override func setUp() {
        super.setUp()

        keyValueStore = diGraphShared.sharedKeyValueStorage
        gistQueueNetworkMock = GistQueueNetworkMock()
        inAppMessageManagerMock = InAppMessageManagerMock()
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.underlyingState = InAppMessageState()
        // QueueManager checks the response still belongs to the current identity before using it.
        let manager: InAppMessageManagerMock = inAppMessageManagerMock
        inAppMessageManagerMock.fetchStateClosure = { [weak manager] completion in
            let state = manager?.underlyingState ?? InAppMessageState()
            completion(state)
            return Task { state }
        }

        anonymousMessageManagerMock = AnonymousMessageManagerMock()
        anonymousMessageManagerMock.getEligibleMessagesReturnValue = []

        // One instance, as the graph's singleton is for both.
        let inboxMessageCache = InboxMessageCacheManager(keyValueStore: keyValueStore, logger: log)
        queueManager = QueueManager(
            keyValueStore: keyValueStore,
            gistQueueNetwork: gistQueueNetworkMock,
            inAppMessageManager: inAppMessageManagerMock,
            anonymousMessageManager: anonymousMessageManagerMock,
            inboxMessageCache: inboxMessageCache,
            visualInboxRepository: VisualInboxRepositoryFake(),
            logger: log
        )
        logManager = LogManager(
            gistQueueNetwork: gistQueueNetworkMock,
            inboxMessageCache: inboxMessageCache
        )
    }

    func test_fetchUserQueue_givenNotModifiedForSameUser_expectCachedBodyReused() async {
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        assertSuccessWithQueue(result)
        XCTAssertEqual(dispatchedInboxMessageCounts, [1, 1])
    }

    func test_fetchUserQueue_givenNotModifiedForAnotherUser_expectCachedBodyNotReused() async {
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-b"))

        assertSuccessWithoutQueue(result)
        XCTAssertEqual(dispatchedInboxMessageCounts, [1])
    }

    func test_fetchUserQueue_givenNotModifiedAfterAnonymousUserIdentified_expectCachedBodyNotReused() async {
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: InAppMessageState(anonymousId: "anon-1"))

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-a", anonymousId: "anon-1"))

        assertSuccessWithoutQueue(result)
        XCTAssertEqual(dispatchedInboxMessageCounts, [1])
    }

    func test_fetchUserQueue_givenCachedBodyWithoutOwner_expectReusedOnceThenOwnedByRequester() async {
        // A body cached by an older SDK version, before owners were recorded: replayed for the
        // requester as it always was, and from then on owned by them.
        keyValueStore.setData(body, forKey: .inAppUserQueueFetchCachedResponse)

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        assertSuccessWithQueue(result)
        XCTAssertEqual(dispatchedInboxMessageCounts, [1])
        XCTAssertEqual(keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner), QueueFetchKey(state: InAppMessageState(userId: "user-a"))?.cacheOwner)

        let otherUserResult = await fetchUserQueue(state: InAppMessageState(userId: "user-b"))
        assertSuccessWithoutQueue(otherUserResult)
        XCTAssertEqual(dispatchedInboxMessageCounts, [1])
    }

    // A response for an identity that is no longer current is discarded before it can touch the
    // cache or the inbox.
    func test_fetchUserQueue_givenUserChangedWhileInFlight_expectNothingCachedOrPublished() async {
        stubResponse(statusCode: 200, body: body, switchingTo: InAppMessageState(userId: "user-b"))

        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        assertDiscarded(result)
        XCTAssertEqual(dispatchedInboxMessageCounts, [])
        XCTAssertNil(keyValueStore.data(.inAppUserQueueFetchCachedResponse))
    }

    func test_fetchUserQueue_givenNoContentForPreviousUser_expectCurrentUsersCacheKept() async {
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-b"))

        // user-a's request was in flight when user-b identified; its 204 arrives late.
        stubResponse(statusCode: 204, body: Data(), switchingTo: InAppMessageState(userId: "user-b"))
        let staleResult = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))
        assertDiscarded(staleResult)

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-b"))

        assertSuccessWithQueue(result)
        XCTAssertEqual(dispatchedInboxMessageCounts, [1, 1])
    }

    func test_clearCachedUserQueue_expectOwnerCleared() async {
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        queueManager.clearCachedUserQueue()

        XCTAssertNil(keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner))
    }

    func test_fetchUserQueue_givenSameUserLogsBackInWhileInFlight_expectNothingCachedOrPublished() async {
        let user = InAppMessageState(userId: "user-a")
        let reducer = inAppMessageReducer(logger: log)
        let signedOut = reducer(.resetState, user)
        let signedInAgain = reducer(.setUserIdentifier(user: "user-a"), signedOut)
        stubResponse(statusCode: 200, body: body, switchingTo: signedInAgain)

        let result = await fetchUserQueue(state: user)

        assertDiscarded(result)
        XCTAssertTrue(dispatchedInboxMessageCounts.isEmpty)
        XCTAssertNil(keyValueStore.data(.inAppUserQueueFetchCachedResponse))
    }

    // SSE delivered a message after the last 200, then the app restarted and the server answered 304.
    // The body lives in storage, so it outlives the process; the replay has to carry what SSE delivered.
    func test_fetchUserQueue_givenSseInboxMessagesThenNotModified_expectSseMessagesReplayed() async {
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        queueManager.cacheSseMessages(.inbox, messagesJson: sseInboxJson, state: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-sse"])
    }

    func test_fetchUserQueue_givenSseInAppMessagesThenNotModified_expectSseMessagesReplayed() async {
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        queueManager.cacheSseMessages(.inApp, messagesJson: sseInAppJson, state: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        guard case .success(let messages) = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(messages?.compactMap(\.queueId), ["q-sse"])
        XCTAssertEqual(dispatchedInboxQueueIds.last, [])
    }

    // SSE `messages` never carries broadcasts, so writing it over the cached in-app list would drop them
    // from the next 304 replay, and the SDK would then clear every broadcast and its frequency tracking.
    func test_fetchUserQueue_givenSseInAppMessagesThenNotModified_expectCachedBroadcastsKept() async {
        let cachedBody = #"{"inAppMessages":[\#(broadcastJson),{"queueId":"q-old","priority":1,"messageId":"m-old"}],"inboxMessages":[]}"#
        stubResponse(statusCode: 200, body: Data(cachedBody.utf8))
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        queueManager.cacheSseMessages(.inApp, messagesJson: sseInAppJson, state: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        XCTAssertEqual(anonymousMessageManagerMock.updateMessagesLocalStoreReceivedArguments?.compactMap(\.queueId), ["q-broadcast"])
        let replayed = (try? JSONSerialization.jsonObject(with: keyValueStore.data(.inAppUserQueueFetchCachedResponse) ?? Data())) as? [String: Any]
        let replayedIds = (replayed?["inAppMessages"] as? [[String: Any]])?.compactMap { $0["queueId"] as? String }
        XCTAssertEqual(replayedIds, ["q-sse", "q-broadcast"])
    }

    func test_cacheSseMessages_givenBodyCachedForAnotherUser_expectBodyUnchanged() async {
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        queueManager.cacheSseMessages(.inbox, messagesJson: sseInboxJson, state: InAppMessageState(userId: "user-b"))

        XCTAssertEqual(keyValueStore.data(.inAppUserQueueFetchCachedResponse), emptyBody)
    }

    // The server answers 304 for a user within one workspace and region. The same user ID under another
    // site ID, public key or data center has its own queue, so the body cached for the first is never the answer.
    func test_fetchUserQueue_givenNotModifiedForSameUserInAnotherWorkspace_expectCachedBodyNotReused() async {
        let cachedFor = InAppMessageState(siteId: "site", dataCenter: "us", userId: "user-a")
        let elsewhere = [
            "site ID": InAppMessageState(siteId: "other-site", dataCenter: "us", userId: "user-a"),
            "data center": InAppMessageState(siteId: "site", dataCenter: "eu", userId: "user-a"),
            "public key": InAppMessageState(siteId: "site", publicKey: "pk_other", dataCenter: "us", userId: "user-a")
        ]
        for (what, state) in elsewhere {
            stubResponse(statusCode: 200, body: body)
            _ = await fetchUserQueue(state: cachedFor)

            stubResponse(statusCode: 304, body: Data())
            let result = await fetchUserQueue(state: state)

            guard case .success(let messages) = result else { return XCTFail("expected success under another \(what), got \(result)") }
            XCTAssertNil(messages, "expected a body cached under another \(what) not to be replayed")
        }
    }

    // An older SDK version stored the owner without the workspace. Its body is the requester's, as it always
    // was, so an upgrade doesn't leave a 304 with nothing to replay.
    func test_fetchUserQueue_givenCachedBodyOwnedInOlderFormat_expectReusedThenOwnedByRequester() async {
        let state = InAppMessageState(siteId: "site", dataCenter: "us", userId: "user-a")
        keyValueStore.setData(body, forKey: .inAppUserQueueFetchCachedResponse)
        keyValueStore.setString("identified:user-a", forKey: .inAppUserQueueFetchCachedResponseOwner)

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: state)

        assertSuccessWithQueue(result)
        XCTAssertEqual(keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner), QueueFetchKey(state: state)?.cacheOwner)
    }

    // Views and deletes change the server's queue without a new body, so the cached one has to follow them,
    // or a 304 after a restart brings back what the user already viewed or deleted.
    func test_fetchUserQueue_givenInboxMessageDeletedThenNotModified_expectDeletedMessageNotReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        let cachedBody = #"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#
        stubResponse(statusCode: 200, body: Data(cachedBody.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: user)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-b"])
    }

    func test_fetchUserQueue_givenInAppMessageViewedThenNotModified_expectViewedMessageNotReplayedAndBroadcastKept() async {
        let user = InAppMessageState(userId: "user-a")
        let cachedBody = #"{"inAppMessages":[\#(inAppJson("q-m")),\#(broadcastJson)],"inboxMessages":[]}"#
        stubResponse(statusCode: 200, body: Data(cachedBody.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        runMessageMetricsMiddleware(.displayMessage(message: message(inAppJson("q-m"))), state: user)
        // A broadcast's view is logged too, but the server keeps it and the SDK tracks its frequency from the replay.
        await logView(message(broadcastJson), state: user)

        XCTAssertEqual(cachedInAppQueueIds, ["q-broadcast"])
    }

    // The SDK marks a persistent message shown, and logs its view, only when it is closed via its close action.
    func test_persistentMessage_givenShownAndDismissedNotViaClose_expectStillCached() async {
        let user = InAppMessageState(userId: "user-a")
        let persistent = inAppJson("q-p", persistent: true)
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(persistent)],"inboxMessages":[]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        runMessageMetricsMiddleware(.displayMessage(message: message(persistent)), state: user)
        runMessageMetricsMiddleware(.dismissMessage(message: message(persistent), shouldLog: true, viaCloseAction: false), state: user)

        XCTAssertEqual(cachedInAppQueueIds, ["q-p"])
    }

    func test_persistentMessage_givenClosedViaCloseAction_expectDroppedFromCache() async {
        let user = InAppMessageState(userId: "user-a")
        let persistent = inAppJson("q-p", persistent: true)
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(persistent)],"inboxMessages":[]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        runMessageMetricsMiddleware(.displayMessage(message: message(persistent)), state: user)
        runMessageMetricsMiddleware(.dismissMessage(message: message(persistent), shouldLog: true, viaCloseAction: true), state: user)

        XCTAssertEqual(cachedInAppQueueIds, [])
    }

    func test_viewAndDelete_givenServerCallFailed_expectCachedBodyUnchanged() async {
        let user = InAppMessageState(userId: "user-a")
        let cachedBody = Data(#"{"inAppMessages":[\#(inAppJson("q-m"))],"inboxMessages":[\#(inboxJson("q-a"))]}"#.utf8)
        stubResponse(statusCode: 200, body: cachedBody)
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 500, body: Data())
        await logView(message(inAppJson("q-m")), state: user)
        await markInboxMessageDeleted("q-a", state: user)

        XCTAssertEqual(keyValueStore.data(.inAppUserQueueFetchCachedResponse), cachedBody)
    }

    // The SDK can't order an SSE snapshot or a poll response against its own view or delete call, so one
    // built before the server applied it can land after the call returned. Writing it as-is would put the
    // message back in the cached body, and a 304 after a restart would replay it.
    func test_cacheSseMessages_givenInboxMessageDeletedThenSnapshotStillHasIt_expectDeletedMessageNotReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: user)
        queueManager.cacheSseMessages(.inbox, messagesJson: "[\(inboxJson("q-a")),\(inboxJson("q-b"))]", state: user)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-b"])
    }

    func test_cacheSseMessages_givenInAppMessageViewedThenSnapshotStillHasIt_expectViewedMessageNotCached() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(inAppJson("q-m"))],"inboxMessages":[]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        runMessageMetricsMiddleware(.displayMessage(message: message(inAppJson("q-m"))), state: user)
        queueManager.cacheSseMessages(.inApp, messagesJson: "[\(inAppJson("q-m")),\(inAppJson("q-n"))]", state: user)

        XCTAssertEqual(cachedInAppQueueIds, ["q-n"])
    }

    func test_cacheSseMessages_givenBroadcastViewed_expectBroadcastKept() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(broadcastJson),\#(inAppJson("q-m"))],"inboxMessages":[]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        await logView(message(broadcastJson), state: user)
        queueManager.cacheSseMessages(.inApp, messagesJson: "[\(inAppJson("q-m"))]", state: user)

        XCTAssertEqual(cachedInAppQueueIds, ["q-m", "q-broadcast"])
    }

    func test_cacheSseMessages_givenDeleteFailedThenSnapshotHasIt_expectMessageReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a"))]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 500, body: Data())
        await markInboxMessageDeleted("q-a", state: user)
        queueManager.cacheSseMessages(.inbox, messagesJson: "[\(inboxJson("q-a")),\(inboxJson("q-b"))]", state: user)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-a", "q-b"])
    }

    // A poll in flight while the message is on screen can answer after its view was logged.
    func test_fetchUserQueue_givenInAppMessageViewedThenOlderPollStillHasIt_expectViewedMessageNotCached() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(inAppJson("q-m"))],"inboxMessages":[]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: Data())
        runMessageMetricsMiddleware(.displayMessage(message: message(inAppJson("q-m"))), state: user)
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(inAppJson("q-m")),\#(inAppJson("q-n"))],"inboxMessages":[]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(cachedInAppQueueIds, ["q-n"])
    }

    // MARK: - Helpers

    private func inboxJson(_ queueId: String) -> String {
        #"{"queueId":"\#(queueId)","sentAt":"2026-11-25T07:07:31.000Z","topics":["cio_inbox"]}"#
    }

    private func inAppJson(_ queueId: String, persistent: Bool = false) -> String {
        #"{"queueId":"\#(queueId)","priority":1,"messageId":"m-\#(queueId)","properties":{"gist":{"persistent":\#(persistent)}}}"#
    }

    private func message(_ json: String) -> Message {
        let dictionary = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] ?? [:]
        return InAppMessageResponse(dictionary: dictionary)!.toMessage()
    }

    /// Queue ids in the cached body's in-app list, the list a 304 replays.
    private var cachedInAppQueueIds: [String]? {
        let body = (try? JSONSerialization.jsonObject(with: keyValueStore.data(.inAppUserQueueFetchCachedResponse) ?? Data())) as? [String: Any]
        return (body?["inAppMessages"] as? [[String: Any]])?.compactMap { $0["queueId"] as? String }
    }

    /// Runs `action` through the SDK's own metrics middleware, which decides whether a view is logged.
    private func runMessageMetricsMiddleware(_ action: InAppMessageAction, state: InAppMessageState) {
        let middleware = messageMetricsMiddleware(logger: log, logManager: logManager, anonymousMessageManager: anonymousMessageManagerMock)
        middleware({ _ in }, { state })({ _ in })(action)
    }

    private func logView(_ message: Message, state: InAppMessageState) async {
        await withCheckedContinuation { continuation in
            logManager.logView(state: state, message: message) { _ in continuation.resume() }
        }
    }

    private func markInboxMessageDeleted(_ queueId: String, state: InAppMessageState) async {
        await withCheckedContinuation { continuation in
            logManager.markInboxMessageDeleted(state: state, queueId: queueId) { _ in continuation.resume() }
        }
    }

    /// A 304 that could not reuse a cached body reports success with no queue.
    private func assertSuccessWithoutQueue(_ result: Result<[Message]?, Error>, file: StaticString = #filePath, line: UInt = #line) {
        switch result {
        case .success(let messages):
            XCTAssertNil(messages, file: file, line: line)
        case .failure(let error):
            XCTFail("expected success, got \(error)", file: file, line: line)
        }
    }

    private func assertDiscarded(_ result: Result<[Message]?, Error>, file: StaticString = #filePath, line: UInt = #line) {
        switch result {
        case .success:
            XCTFail("expected the response to be discarded", file: file, line: line)
        case .failure(let error):
            XCTAssertTrue(error is QueueFetchError, "expected a discard, got \(error)", file: file, line: line)
        }
    }

    private func assertSuccessWithQueue(_ result: Result<[Message]?, Error>, file: StaticString = #filePath, line: UInt = #line) {
        switch result {
        case .success(let messages):
            XCTAssertNotNil(messages, file: file, line: line)
        case .failure(let error):
            XCTFail("expected success, got \(error)", file: file, line: line)
        }
    }

    /// Message counts of every `processInboxMessages` dispatched so far, in order.
    private var dispatchedInboxMessageCounts: [Int] {
        inAppMessageManagerMock.dispatchReceivedInvocations.compactMap { invocation in
            if case .processInboxMessages(let messages) = invocation.action { return messages.count }
            return nil
        }
    }

    /// Queue ids of every `processInboxMessages` dispatched so far, in order.
    private var dispatchedInboxQueueIds: [[String]] {
        inAppMessageManagerMock.dispatchReceivedInvocations.compactMap { invocation in
            if case .processInboxMessages(let messages) = invocation.action { return messages.map(\.queueId) }
            return nil
        }
    }

    /// - Parameter switchingTo: An identity that becomes current while the request is in flight.
    private func stubResponse(statusCode: Int, body: Data, switchingTo: InAppMessageState? = nil) {
        let manager: InAppMessageManagerMock = inAppMessageManagerMock
        gistQueueNetworkMock.requestClosure = { _, _, completion in
            if let switchingTo {
                manager.underlyingState = switchingTo
            }
            let response = HTTPURLResponse(
                url: URL(string: "https://example.com/api/v1/users")!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: [:]
            )!
            completion(.success((body, response)))
        }
    }

    /// Requests the queue for `state`, which is the current identity when the request starts.
    private func fetchUserQueue(state: InAppMessageState) async -> Result<[Message]?, Error> {
        inAppMessageManagerMock.underlyingState = state
        return await withCheckedContinuation { continuation in
            queueManager.fetchUserQueue(state: state) { result in
                continuation.resume(returning: result)
            }
        }
    }
}
