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
    private var inboxMessageCache: InboxMessageCacheManager!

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
        inboxMessageCache = InboxMessageCacheManager(keyValueStore: keyValueStore, logger: log)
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
        XCTAssertEqual(keyValueStore.string(.inAppUserQueueFetchCachedResponseOwner), "identified:user-a")

        let otherUserResult = await fetchUserQueue(state: InAppMessageState(userId: "user-b"))
        assertSuccessWithoutQueue(otherUserResult)
        XCTAssertEqual(dispatchedInboxMessageCounts, [1])
    }

    // SSE adopts a body cached before owners were recorded, as a 304 does, so the other list survives.
    func test_fetchUserQueue_givenSseOverCachedBodyWithoutOwnerThenNotModified_expectOtherListReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        keyValueStore.setData(body, forKey: .inAppUserQueueFetchCachedResponse)

        cacheSse(.inApp, sseInAppJson, user: user)

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: user)

        guard case .success(let messages) = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(messages?.compactMap(\.queueId), ["q-sse"])
        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q1"])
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

    // SSE delivered after the last 200, then a restart got a 304: the replay must carry the SSE list.
    func test_fetchUserQueue_givenSseInboxMessagesThenNotModified_expectSseMessagesReplayed() async {
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        cacheSse(.inbox, sseInboxJson, user: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-sse"])
    }

    func test_fetchUserQueue_givenSseInAppMessagesThenNotModified_expectSseMessagesReplayed() async {
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        cacheSse(.inApp, sseInAppJson, user: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        guard case .success(let messages) = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(messages?.compactMap(\.queueId), ["q-sse"])
        XCTAssertEqual(dispatchedInboxQueueIds.last, [])
    }

    // SSE `messages` never carries broadcasts, so the replay must keep the cached ones.
    func test_fetchUserQueue_givenSseInAppMessagesThenNotModified_expectCachedBroadcastsKept() async {
        var storedBroadcasts: [Message] = []
        anonymousMessageManagerMock.updateMessagesLocalStoreClosure = { storedBroadcasts = $0.filter(\.isAnonymousMessage) }
        anonymousMessageManagerMock.getEligibleMessagesClosure = { storedBroadcasts }
        let cachedBody = #"{"inAppMessages":[\#(broadcastJson),{"queueId":"q-old","priority":1,"messageId":"m-old"}],"inboxMessages":[]}"#
        stubResponse(statusCode: 200, body: Data(cachedBody.utf8))
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        cacheSse(.inApp, sseInAppJson, user: InAppMessageState(userId: "user-a"))

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        guard case .success(let messages) = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(messages?.compactMap(\.queueId), ["q-sse", "q-broadcast"])
        let replayed = (try? JSONSerialization.jsonObject(with: keyValueStore.data(.inAppUserQueueFetchCachedResponse) ?? Data())) as? [String: Any]
        let replayedIds = (replayed?["inAppMessages"] as? [[String: Any]])?.compactMap { $0["queueId"] as? String }
        XCTAssertEqual(replayedIds, ["q-sse", "q-broadcast"])
    }

    // A 200 requested before SSE updated the cache lands after it, so the cache keeps the SSE lists.
    func test_fetchUserQueue_givenSseWhileOlderResponseInFlight_expectReplayKeepsSseListsAndBroadcast() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: user)

        let olderBody = Data(#"{"inAppMessages":[\#(broadcastJson)],"inboxMessages":[]}"#.utf8)
        stubResponse(statusCode: 200, body: olderBody, beforeReleasing: { [weak self, sseInboxJson, sseInAppJson] in
            self?.cacheSse(.inbox, sseInboxJson, user: user)
            self?.cacheSse(.inApp, sseInAppJson, user: user)
        })
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-sse"])
        XCTAssertEqual(cachedInAppQueueIds, ["q-sse", "q-broadcast"])
    }

    // A 204 requested before SSE updated the cache lands after it, so the cache keeps the SSE lists.
    func test_fetchUserQueue_givenSseWhileOlderNoContentInFlight_expectReplayKeepsSseLists() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 204, body: Data(), beforeReleasing: { [weak self, sseInboxJson] in
            self?.cacheSse(.inbox, sseInboxJson, user: user)
        })
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: user)

        assertSuccessWithQueue(result)
        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-sse"])
        XCTAssertEqual(cachedInAppQueueIds, [])
    }

    // The store skips an inbox requested before the latest SSE inbox snapshot, so each response carries
    // the revision its request started at, not the one SSE moved the state to while it was in flight.
    func test_fetchUserQueue_givenSseInboxWhileInFlight_expectInboxPublishedWithRequestsRevision() async {
        let user = InAppMessageState(userId: "user-a", sseInboxRevision: 4)
        let afterSse = InAppMessageState(userId: "user-a", sseInboxRevision: 5)

        for statusCode in [200, 304, 204] {
            stubResponse(statusCode: statusCode, body: body, switchingTo: afterSse)
            _ = await fetchUserQueue(state: user)
        }

        XCTAssertEqual(dispatchedInboxMessageCounts, [1, 1, 0])
        XCTAssertEqual(dispatchedInboxRevisions, [4, 4, 4])
    }

    // Gist captures `state` before hopping to a utility thread. An SSE inbox snapshot in that gap is older than
    // the request, so the response carries the revision at send time and the store applies it.
    func test_fetchUserQueue_givenSseInboxBeforeRequestSent_expectInboxPublishedWithRevisionAtSend() async {
        let scheduled = InAppMessageState(userId: "user-a", sseInboxRevision: 4)
        let atSend = InAppMessageState(userId: "user-a", sseInboxRevision: 5)

        for statusCode in [200, 204] {
            stubResponse(statusCode: statusCode, body: body)
            _ = await fetchUserQueue(state: atSend, scheduledWith: scheduled)
        }

        XCTAssertEqual(dispatchedInboxMessageCounts, [1, 0])
        XCTAssertEqual(dispatchedInboxRevisions, [5, 5])
    }

    // The 304 replays the inbox SSE wrote to the cache after the request, with the local opened status on top,
    // so it carries the store's current revision and replaces the raw SSE list in memory.
    func test_fetchUserQueue_givenSseInboxWhileNotModifiedInFlight_expectReplayPublishedAtCurrentRevision() async {
        let user = InAppMessageState(userId: "user-a", sseInboxRevision: 4)
        let afterSse = InAppMessageState(userId: "user-a", sseInboxRevision: 5)
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 304, body: Data(), switchingTo: afterSse, beforeReleasing: { [weak self, sseInboxJson] in
            self?.cacheSse(.inbox, sseInboxJson, user: user)
            self?.inboxMessageCache.saveOpenedStatus(queueId: "q-sse", opened: true)
        })
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-sse"])
        XCTAssertEqual(dispatchedInboxOpened.last, [true])
        XCTAssertEqual(dispatchedInboxRevisions, [4, 5])
    }

    // An SSE in-app snapshot doesn't touch the cached inbox, so the 304 keeps the request's revision.
    func test_fetchUserQueue_givenSseInAppWhileNotModifiedInFlight_expectReplayPublishedAtRequestRevision() async {
        let user = InAppMessageState(userId: "user-a", sseInboxRevision: 4)
        let afterSse = InAppMessageState(userId: "user-a", sseInboxRevision: 5)
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 304, body: Data(), switchingTo: afterSse, beforeReleasing: { [weak self, sseInAppJson] in
            self?.cacheSse(.inApp, sseInAppJson, user: user)
        })
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxRevisions, [4, 4])
    }

    // A 200 requested before SSE rewrote the inbox leaves the SSE list in the cache, so it leaves the
    // opened status the person set on it too, and the next 304 replays it as opened.
    func test_fetchUserQueue_givenSseInboxWhileOlderResponseInFlight_expectOpenedStatusKept() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: emptyBody)
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 200, body: body, beforeReleasing: { [weak self, sseInboxJson] in
            self?.cacheSse(.inbox, sseInboxJson, user: user)
            self?.inboxMessageCache.saveOpenedStatus(queueId: "q-sse", opened: true)
        })
        _ = await fetchUserQueue(state: user)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "q-sse"), true)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-sse"])
        XCTAssertEqual(dispatchedInboxOpened.last, [true])
    }

    // With no SSE write in flight the 200 is the newest data, so the server's opened flags replace the local ones.
    func test_fetchUserQueue_givenResponseWithoutSseInFlight_expectOpenedStatusCleared() async {
        let user = InAppMessageState(userId: "user-a")
        inboxMessageCache.saveOpenedStatus(queueId: "q1", opened: true)

        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: user)

        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: "q1"))
    }

    func test_fetchUserQueue_givenNotModifiedWhileOpenRequestInFlight_expectOpenedUntilRequestFails() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: user)

        let finishOpenRequest = startOpenRequest("q1", state: user)
        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)
        XCTAssertEqual(dispatchedInboxOpened.last, [true])

        finishOpenRequest(500)
        _ = await fetchUserQueue(state: user)
        XCTAssertEqual(dispatchedInboxOpened.last, [false])
    }

    // The queue fetch's 200 clears the cached statuses, but not the one whose request is still in flight.
    func test_fetchUserQueue_givenResponseWhileOpenRequestInFlight_expectOpenedReplayedAfterRequestSucceeds() async {
        let user = InAppMessageState(userId: "user-a")
        let finishOpenRequest = startOpenRequest("q1", state: user)
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: user)
        finishOpenRequest(200)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxOpened.last, [true])
    }

    // A queue fetch returns 200 while an open and a later unopen are in flight. The open then succeeds first.
    func test_fetchUserQueue_givenResponseWhileOpenAndUnopenInFlight_expectUnopenedReplayedAfterBothSucceed() async {
        let user = InAppMessageState(userId: "user-a")
        let finishOpenRequest = startOpenRequest("q1", state: user)
        let finishUnopenRequest = startOpenRequest("q1", opened: false, state: user)
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: user)
        finishOpenRequest(200)
        finishUnopenRequest(200)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxOpened.last, [false])
    }

    func test_clearCachedUserQueue_givenOpenRequestInFlight_expectStatusDroppedAndLateSuccessNotSaved() {
        let user = InAppMessageState(userId: "user-a")
        let finishOldRequest = startOpenRequest("q1", state: user)

        queueManager.clearCachedUserQueue()
        XCTAssertNil(inboxMessageCache.getOpenedStatus(queueId: "q1"))

        // A new request for the same message is unaffected by the old one finishing.
        let finishNewRequest = startOpenRequest("q1", opened: false, state: user)
        finishOldRequest(200)
        XCTAssertNil(keyValueStore.data(.inboxMessagesOpenedStatus))
        finishNewRequest(200)
        XCTAssertEqual(inboxMessageCache.getOpenedStatus(queueId: "q1"), false)
    }

    // The server answers 304 from what it last sent the user, not from what this device cached.
    func test_fetchUserQueue_givenSseBeforeAnyCachedResponseThenNotModified_expectSseMessagesReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        cacheSse(.inbox, sseInboxJson, user: user)
        cacheSse(.inApp, sseInAppJson, user: user)

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: user)

        guard case .success(let messages) = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(messages?.compactMap(\.queueId), ["q-sse"])
        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-sse"])
        // The SSE-started body has no broadcasts, so its replay must not clear the stored ones.
        XCTAssertFalse(anonymousMessageManagerMock.updateMessagesLocalStoreCalled)
    }

    func test_fetchUserQueue_givenSseAfterAnotherUsersBodyThenNotModified_expectOnlySseMessagesReplayed() async {
        stubResponse(statusCode: 200, body: body)
        _ = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))

        cacheSse(.inApp, sseInAppJson, user: InAppMessageState(userId: "user-b"))

        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: InAppMessageState(userId: "user-b"))

        guard case .success(let messages) = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(messages?.compactMap(\.queueId), ["q-sse"])
        XCTAssertEqual(dispatchedInboxQueueIds.last, [])
        // Only user-a's 200 updated the broadcast store; the replay of user-b's SSE-started body did not.
        XCTAssertEqual(anonymousMessageManagerMock.updateMessagesLocalStoreCallsCount, 1)
    }

    // The broadcast store is device-wide, so a replay without broadcasts must not show user-a's.
    func test_fetchUserQueue_givenAnotherUsersBroadcastStoredThenSseBodyNotModified_expectBroadcastNotReplayed() async {
        var storedBroadcasts: [Message] = []
        anonymousMessageManagerMock.updateMessagesLocalStoreClosure = { storedBroadcasts = $0.filter(\.isAnonymousMessage) }
        anonymousMessageManagerMock.getEligibleMessagesClosure = { storedBroadcasts }
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(broadcastJson)],"inboxMessages":[]}"#.utf8))
        let userAResult = await fetchUserQueue(state: InAppMessageState(userId: "user-a"))
        XCTAssertEqual(try? userAResult.get()?.compactMap(\.queueId), ["q-broadcast"])

        let userB = InAppMessageState(userId: "user-b")
        cacheSse(.inApp, sseInAppJson, user: userB)
        stubResponse(statusCode: 304, body: Data())
        let result = await fetchUserQueue(state: userB)

        guard case .success(let messages) = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(messages?.compactMap(\.queueId), ["q-sse"])
    }

    // A 304 after a restart must not bring back a message the user already viewed or deleted.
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

    // A later snapshot that still carries a deleted or viewed message must not put it back.
    func test_fetchUserQueue_givenInboxMessageDeletedThenOlderSseSnapshot_expectDeletedMessageNotReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        let bothMessages = "[\(inboxJson("q-a")),\(inboxJson("q-b"))]"
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[],"inboxMessages":\#(bothMessages)}"#.utf8))
        _ = await fetchUserQueue(state: user)

        let afterDelete = inAppMessageReducer(logger: log)(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), user)
        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: afterDelete)
        cacheSse(.inbox, bothMessages, user: afterDelete)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: afterDelete)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-b"])
    }

    func test_fetchUserQueue_givenInboxMessageDeletedThenOlderResponse_expectDeletedMessageNotReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        let olderBody = Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#.utf8)
        stubResponse(statusCode: 200, body: olderBody)
        _ = await fetchUserQueue(state: user)

        let afterDelete = inAppMessageReducer(logger: log)(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), user)
        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: afterDelete)
        stubResponse(statusCode: 200, body: olderBody)
        _ = await fetchUserQueue(state: afterDelete)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: afterDelete)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-b"])
    }

    // A delete the server hasn't accepted can still be retried or undone, so the cached body keeps its message.
    func test_fetchUserQueue_givenInboxDeleteNotAcceptedThenOlderResponse_expectMessageReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        let afterDelete = inAppMessageReducer(logger: log)(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), user)
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#.utf8))
        _ = await fetchUserQueue(state: afterDelete)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: afterDelete)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-a", "q-b"])
    }

    func test_fetchUserQueue_givenInboxDeleteNotAcceptedThenOlderSseSnapshot_expectMessageReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        let afterDelete = inAppMessageReducer(logger: log)(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), user)
        cacheSse(.inbox, "[\(inboxJson("q-a")),\(inboxJson("q-b"))]", user: afterDelete)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: afterDelete)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-a", "q-b"])
    }

    // A retry the server accepts is tombstoned again only once the store applies it; the cache doesn't wait for that.
    func test_fetchUserQueue_givenInboxDeleteRetryAcceptedThenOlderResponse_expectDeletedMessageNotReplayed() async {
        let failed = InAppMessageState(userId: "user-a").copy(failedInboxDeletes: ["q-a": FailedInboxDelete(message: inboxMessage("q-a"), retries: 1)])
        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: failed)
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#.utf8))
        _ = await fetchUserQueue(state: failed)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: failed)

        XCTAssertEqual(dispatchedInboxQueueIds.last, ["q-b"])
    }

    func test_fetchUserQueue_givenDeletedMessageListedAgainAfterTombstonePruned_expectMessageReplayed() async {
        let reducer = inAppMessageReducer(logger: log)
        let afterDelete = reducer(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), InAppMessageState(userId: "user-a"))
        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: afterDelete)
        let pruned = reducer(.processInboxMessages(messages: [inboxMessage("q-b")]), afterDelete)
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#.utf8))
        _ = await fetchUserQueue(state: pruned)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: pruned)

        XCTAssertEqual(dispatchedInboxQueueIds, [["q-a", "q-b"], ["q-a", "q-b"]])
    }

    func test_fetchUserQueue_givenRelistedMessageDeletedAgainNotAccepted_expectMessageReplayed() async {
        let reducer = inAppMessageReducer(logger: log)
        let afterDelete = reducer(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), InAppMessageState(userId: "user-a"))
        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: afterDelete)
        let pruned = reducer(.processInboxMessages(messages: [inboxMessage("q-b")]), afterDelete)
        let bothMessages = Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#.utf8)
        stubResponse(statusCode: 200, body: bothMessages)
        _ = await fetchUserQueue(state: pruned)

        let deletedAgain = reducer(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), pruned)
        stubResponse(statusCode: 200, body: bothMessages)
        _ = await fetchUserQueue(state: deletedAgain)
        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: pruned)

        XCTAssertEqual(dispatchedInboxQueueIds, [["q-a", "q-b"], ["q-a", "q-b"], ["q-a", "q-b"]])
    }

    func test_fetchUserQueue_givenInboxDeleteAcceptedAfterLogout_expectMessageReplayedAfterNextLogin() async {
        let user = InAppMessageState(userId: "user-a")
        let afterDelete = inAppMessageReducer(logger: log)(.inboxAction(action: .deleteMessage(message: inboxMessage("q-a"))), user)
        queueManager.clearCachedUserQueue()
        stubResponse(statusCode: 200, body: Data())
        await markInboxMessageDeleted("q-a", state: afterDelete)
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[],"inboxMessages":[\#(inboxJson("q-a")),\#(inboxJson("q-b"))]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        stubResponse(statusCode: 304, body: Data())
        _ = await fetchUserQueue(state: user)

        XCTAssertEqual(dispatchedInboxQueueIds, [["q-a", "q-b"], ["q-a", "q-b"]])
    }

    func test_fetchUserQueue_givenInAppMessageViewedThenOlderSseSnapshot_expectViewedMessageNotReplayed() async {
        let user = InAppMessageState(userId: "user-a")
        stubResponse(statusCode: 200, body: Data(#"{"inAppMessages":[\#(inAppJson("q-m"))],"inboxMessages":[]}"#.utf8))
        _ = await fetchUserQueue(state: user)

        let afterView = inAppMessageReducer(logger: log)(.displayMessage(message: message(inAppJson("q-m"))), user)
        stubResponse(statusCode: 200, body: Data())
        runMessageMetricsMiddleware(.displayMessage(message: message(inAppJson("q-m"))), state: user)
        cacheSse(.inApp, "[\(inAppJson("q-m")),\(inAppJson("q-n"))]", user: afterView)

        XCTAssertEqual(cachedInAppQueueIds, ["q-n"])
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

    // MARK: - Helpers

    private func inboxJson(_ queueId: String) -> String {
        #"{"queueId":"\#(queueId)","sentAt":"2026-11-25T07:07:31.000Z","topics":["cio_inbox"]}"#
    }

    private func inAppJson(_ queueId: String, persistent: Bool = false) -> String {
        #"{"queueId":"\#(queueId)","priority":1,"messageId":"m-\#(queueId)","properties":{"gist":{"persistent":\#(persistent)}}}"#
    }

    /// Sends an opened-status request and returns a closure that completes it with a status code.
    private func startOpenRequest(_ queueId: String, opened: Bool = true, state: InAppMessageState) -> (Int) -> Void {
        var complete: ((Result<GistNetworkResponse, Error>) -> Void)?
        gistQueueNetworkMock.requestClosure = { _, _, completionHandler in complete = completionHandler }
        logManager.updateInboxMessageOpened(state: state, queueId: queueId, opened: opened) { _ in }
        return { statusCode in
            let response = HTTPURLResponse(url: URL(string: "https://test.com")!, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
            complete?(.success((Data(), response)))
        }
    }

    /// Caches `list` as an SSE stream opened for `user` delivers it, while `user` is current.
    private func cacheSse(_ list: QueueMessageList, _ json: String, user: InAppMessageState) {
        queueManager.cacheSseMessages(list, messagesJson: json, streamKey: QueueFetchKey(state: user), currentState: user)
    }

    private func inboxMessage(_ queueId: String) -> InboxMessage {
        let dictionary = (try? JSONSerialization.jsonObject(with: Data(inboxJson(queueId).utf8))) as? [String: Any] ?? [:]
        return InboxMessageFactory.fromResponse(InboxMessageResponse(dictionary: dictionary)!)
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
            if case .processInboxMessages(let messages, _, _, _) = invocation.action { return messages.count }
            return nil
        }
    }

    /// Queue ids of every `processInboxMessages` dispatched so far, in order.
    private var dispatchedInboxQueueIds: [[String]] {
        inAppMessageManagerMock.dispatchReceivedInvocations.compactMap { invocation in
            if case .processInboxMessages(let messages, _, _, _) = invocation.action { return messages.map(\.queueId) }
            return nil
        }
    }

    /// The `opened` flags of every `processInboxMessages` dispatched so far, in order.
    private var dispatchedInboxOpened: [[Bool]] {
        inAppMessageManagerMock.dispatchReceivedInvocations.compactMap { invocation in
            if case .processInboxMessages(let messages, _, _, _) = invocation.action { return messages.map(\.opened) }
            return nil
        }
    }

    /// The `expectedSseRevision` of every `processInboxMessages` dispatched so far, in order.
    private var dispatchedInboxRevisions: [Int] {
        inAppMessageManagerMock.dispatchReceivedInvocations.compactMap { invocation in
            if case .processInboxMessages(_, _, let expectedSseRevision, _) = invocation.action { return expectedSseRevision }
            return nil
        }
    }

    /// - Parameters:
    ///   - switchingTo: An identity that becomes current while the request is in flight.
    ///   - beforeReleasing: Runs while the request is in flight, before its response is handled.
    private func stubResponse(statusCode: Int, body: Data, switchingTo: InAppMessageState? = nil, beforeReleasing: (() -> Void)? = nil) {
        let manager: InAppMessageManagerMock = inAppMessageManagerMock
        gistQueueNetworkMock.requestClosure = { _, _, completion in
            if let switchingTo {
                manager.underlyingState = switchingTo
            }
            beforeReleasing?()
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
    /// - Parameter scheduledWith: The state the fetch was scheduled with, when it is older than `state`.
    private func fetchUserQueue(state: InAppMessageState, scheduledWith: InAppMessageState? = nil) async -> Result<[Message]?, Error> {
        inAppMessageManagerMock.underlyingState = state
        return await withCheckedContinuation { continuation in
            queueManager.fetchUserQueue(state: scheduledWith ?? state) { result in
                continuation.resume(returning: result)
            }
        }
    }
}
