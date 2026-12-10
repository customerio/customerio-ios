@testable import CioInternalCommon
@testable import CioMessagingInAppMocks
@testable import CioMessagingInApp
import SharedTests
import XCTest

/// Covers the badge-facing inbox API: total and unopened counts, the unopened-count stream and mark
/// all as opened. Runs against the real in-app store (reducer and middleware), faking only the
/// network and the event bus, so the tests see the same state transitions an app would.
class NotificationInboxCountsTest: UnitTest {
    private var store: InAppMessageStoreManager!
    private var eventBus: EventBusHandlerMock!
    private var queueNetwork: GistQueueNetworkMock!
    private var inbox: DefaultNotificationInbox!

    override func setUp() {
        super.setUp()

        eventBus = EventBusHandlerMock()
        queueNetwork = GistQueueNetworkMock()
        store = InAppMessageStoreManager(
            logger: diGraphShared.logger,
            threadUtil: diGraphShared.threadUtil,
            logManager: LogManager(gistQueueNetwork: queueNetwork, inboxMessageCache: diGraphShared.inboxMessageCacheManager),
            gistDelegate: diGraphShared.gistDelegate,
            anonymousMessageManager: AnonymousMessageManagerMock(),
            eventBusHandler: eventBus
        )
        inbox = DefaultNotificationInbox(logger: diGraphShared.logger, inAppMessageManager: store)
    }

    override func tearDown() {
        inbox = nil
        store = nil
        eventBus = nil
        queueNetwork = nil
        super.tearDown()
    }

    // MARK: - Helpers

    private func message(
        _ queueId: String,
        topics: [String] = [],
        opened: Bool = false,
        sentAt: TimeInterval = 1000,
        expiry: Date? = nil
    ) -> InboxMessage {
        InboxMessage(
            queueId: queueId,
            deliveryId: "delivery-\(queueId)",
            expiry: expiry,
            sentAt: Date(timeIntervalSince1970: sentAt),
            topics: topics,
            type: "",
            opened: opened,
            priority: nil,
            properties: [:]
        )
    }

    /// Identifies a profile and loads its inbox, waiting for the store to apply both.
    private func signIn(_ userId: String, messages: [InboxMessage]) async {
        await store.dispatch(action: .setUserIdentifier(user: userId)).value
        await store.dispatch(action: .processInboxMessages(messages: messages)).value
    }

    private func openedMetricDeliveryIds() -> [String] {
        eventBus.postEventReceivedInvocations
            .compactMap { $0 as? TrackInAppMetricEvent }
            .filter { $0.event == InAppMetric.opened.rawValue }
            .map(\.deliveryID)
    }

    // MARK: - getTotalCount / getUnopenedCount

    func test_counts_whenNoTopic_thenCountAllMessagesAndOnlyUnopenedOnes() async {
        await signIn("user-a", messages: [
            message("1", opened: false),
            message("2", opened: true),
            message("3", opened: false)
        ])

        let total = await inbox.getTotalCount()
        let unopened = await inbox.getUnopenedCount()

        XCTAssertEqual(total, 3)
        XCTAssertEqual(unopened, 2)
    }

    func test_counts_whenTopicGiven_thenMatchGetMessagesForThatTopicCaseInsensitively() async {
        await signIn("user-a", messages: [
            message("1", topics: ["Promo"], opened: false),
            message("2", topics: ["promo", "news"], opened: true),
            message("3", topics: ["news"], opened: false)
        ])

        let total = await inbox.getTotalCount(topic: "PROMO")
        let unopened = await inbox.getUnopenedCount(topic: "PROMO")

        XCTAssertEqual(total, 2)
        XCTAssertEqual(unopened, 1)
    }

    func test_counts_whenMessageExpired_thenLeftOutButStillListed() async {
        await signIn("user-a", messages: [
            message("old", expiry: Date(timeIntervalSince1970: 1)),
            message("current", expiry: Date().addingTimeInterval(3600)),
            message("forever")
        ])

        let listed = await inbox.getMessages().count
        let total = await inbox.getTotalCount()
        let unopened = await inbox.getUnopenedCount()

        XCTAssertEqual(listed, 3)
        XCTAssertEqual(total, 2)
        XCTAssertEqual(unopened, 2)
    }

    func test_counts_whenNoProfile_thenZero() async {
        let total = await inbox.getTotalCount()
        let unopened = await inbox.getUnopenedCount()

        XCTAssertEqual(total, 0)
        XCTAssertEqual(unopened, 0)
    }

    // MARK: - unopenedCount stream

    func test_unopenedCountStream_whenSubscribed_thenEmitsCurrentCountFirst() async {
        await signIn("user-a", messages: [message("1"), message("2", opened: true)])
        var counts = inbox.unopenedCount().makeAsyncIterator()

        let first = await counts.next()

        XCTAssertEqual(first, 1)
    }

    func test_unopenedCountStream_whenMessageExpired_thenLeavesItOut() async {
        await signIn("user-a", messages: [message("old", expiry: Date(timeIntervalSince1970: 1)), message("1")])
        var counts = inbox.unopenedCount().makeAsyncIterator()

        let first = await counts.next()

        XCTAssertEqual(first, 1)
    }

    func test_unopenedCountStream_whenListChangesButCountDoesNot_thenSkipsThatUpdate() async {
        await signIn("user-a", messages: [message("1"), message("2")])
        var counts = inbox.unopenedCount().makeAsyncIterator()
        let first = await counts.next()

        // New list with the same unopened count, then a new unopened message: only 3 is emitted.
        await store.dispatch(action: .processInboxMessages(messages: [message("1"), message("2"), message("3", opened: true)])).value
        await store.dispatch(action: .processInboxMessages(messages: [message("1"), message("2"), message("3", opened: true), message("4")])).value
        let second = await counts.next()

        XCTAssertEqual(first, 2)
        XCTAssertEqual(second, 3)
    }

    func test_unopenedCountStream_whenTopicGiven_thenIgnoresOtherTopics() async {
        await signIn("user-a", messages: [message("1", topics: ["promo"]), message("2", topics: ["news"])])
        var counts = inbox.unopenedCount(topic: "promo").makeAsyncIterator()
        let first = await counts.next()

        await store.dispatch(action: .inboxAction(action: .updateOpened(message: message("2"), opened: true))).value
        await store.dispatch(action: .inboxAction(action: .updateOpened(message: message("1"), opened: true))).value
        let second = await counts.next()

        XCTAssertEqual(first, 1)
        XCTAssertEqual(second, 0)
    }

    func test_unopenedCountStream_whenUserLogsOut_thenEmitsZero() async {
        await signIn("user-a", messages: [message("1"), message("2")])
        var counts = inbox.unopenedCount().makeAsyncIterator()
        let first = await counts.next()

        await store.dispatch(action: .resetState).value
        let second = await counts.next()

        XCTAssertEqual(first, 2)
        XCTAssertEqual(second, 0)
    }

    // MARK: - markAllMessagesOpened

    func test_markAllMessagesOpened_whenReturns_thenLocalStateShowsAllOpened() async {
        await signIn("user-a", messages: [message("1"), message("2", opened: true), message("3")])

        await inbox.markAllMessagesOpened()

        let unopened = await inbox.getUnopenedCount()
        let total = await inbox.getTotalCount()
        XCTAssertEqual(unopened, 0)
        XCTAssertEqual(total, 3)
    }

    func test_markAllMessagesOpened_whenCalled_thenReportsOpenedMetricOnlyForMessagesThatWereUnopened() async {
        await signIn("user-a", messages: [message("1"), message("2", opened: true), message("3")])

        await inbox.markAllMessagesOpened()

        XCTAssertEqual(Set(openedMetricDeliveryIds()), ["delivery-1", "delivery-3"])
        XCTAssertEqual(openedMetricDeliveryIds().count, 2)
    }

    func test_markAllMessagesOpened_whenMessageExpired_thenLeavesItUnopenedWithNoMetric() async {
        await signIn("user-a", messages: [message("old", expiry: Date(timeIntervalSince1970: 1)), message("1")])

        await inbox.markAllMessagesOpened()

        let messages = await inbox.getMessages()
        XCTAssertEqual(messages.first { $0.queueId == "old" }?.opened, false)
        XCTAssertEqual(messages.first { $0.queueId == "1" }?.opened, true)
        XCTAssertEqual(openedMetricDeliveryIds(), ["delivery-1"])
    }

    func test_markAllMessagesOpened_whenMessageExpiresMidCall_thenLeavesItUnopenedWithNoMetric() async {
        await signIn("user-a", messages: [message("1"), message("2")])
        // Just before mark all's dispatch reaches the store, a refresh in the same session brings
        // message 1 back with an expiry that has passed.
        let refreshingStore = ProfileSwitchingStore(wrapping: store) { store in
            await store.dispatch(action: .processInboxMessages(messages: [
                self.message("1", expiry: Date(timeIntervalSince1970: 1)),
                self.message("2")
            ])).value
        }
        let inbox = DefaultNotificationInbox(logger: diGraphShared.logger, inAppMessageManager: refreshingStore)

        await inbox.markAllMessagesOpened()

        let messages = await self.inbox.getMessages()
        XCTAssertEqual(messages.first { $0.queueId == "1" }?.opened, false)
        XCTAssertEqual(messages.first { $0.queueId == "2" }?.opened, true)
        XCTAssertEqual(openedMetricDeliveryIds(), ["delivery-2"])
    }

    func test_markAllMessagesOpened_whenTopicGiven_thenLeavesOtherTopicsUnopened() async {
        await signIn("user-a", messages: [
            message("1", topics: ["promo"]),
            message("2", topics: ["news"])
        ])

        await inbox.markAllMessagesOpened(topic: "PROMO")

        let promoUnopened = await inbox.getUnopenedCount(topic: "promo")
        let newsUnopened = await inbox.getUnopenedCount(topic: "news")
        XCTAssertEqual(promoUnopened, 0)
        XCTAssertEqual(newsUnopened, 1)
    }

    func test_markAllMessagesOpened_whenNothingUnopened_thenNoMetricAndNoServerCall() async {
        await signIn("user-a", messages: [message("1", opened: true)])

        await inbox.markAllMessagesOpened()

        XCTAssertTrue(openedMetricDeliveryIds().isEmpty)
        XCTAssertFalse(queueNetwork.requestCalled)
    }

    func test_markAllMessagesOpened_whenProfileResetsMidCall_thenMarksNothingInTheNewSession() async {
        await signIn("user-a", messages: [message("1"), message("2")])
        // Just before mark all's dispatch reaches the store, the user logs out and back in and the
        // same messages load again. The snapshot belongs to the old session, so none of it may be marked.
        let switchingStore = ProfileSwitchingStore(wrapping: store) { store in
            await store.dispatch(action: .resetState).value
            await store.dispatch(action: .setUserIdentifier(user: "user-a")).value
            await store.dispatch(action: .processInboxMessages(messages: [self.message("1"), self.message("2")])).value
        }
        let inbox = DefaultNotificationInbox(logger: diGraphShared.logger, inAppMessageManager: switchingStore)

        await inbox.markAllMessagesOpened()

        let unopened = await self.inbox.getUnopenedCount()
        XCTAssertEqual(unopened, 2)
        XCTAssertTrue(openedMetricDeliveryIds().isEmpty)
    }
}

/// Delegates to the real store, but runs `switchProfile` before forwarding the first dispatch, so a
/// test can change the profile after every check a caller makes and before its write lands.
private final class ProfileSwitchingStore: InAppMessageManager, @unchecked Sendable {
    private let inner: InAppMessageManager
    private var switchProfile: ((InAppMessageManager) async -> Void)?

    init(wrapping inner: InAppMessageManager, switchProfile: @escaping (InAppMessageManager) async -> Void) {
        self.inner = inner
        self.switchProfile = switchProfile
    }

    var state: InAppMessageState {
        get async { await inner.state }
    }

    func fetchState(_ completion: @escaping (InAppMessageState) -> Void) -> Task<InAppMessageState, Never> {
        inner.fetchState(completion)
    }

    func dispatch(action: InAppMessageAction, completion: (() -> Void)?) -> Task<Void, Never> {
        let switchProfile = switchProfile
        self.switchProfile = nil
        return Task { [inner] in
            await switchProfile?(inner)
            await inner.dispatch(action: action).value
            completion?()
        }
    }

    func unsubscribe(subscriber: InAppMessageStoreSubscriber) -> Task<Void, Never> {
        inner.unsubscribe(subscriber: subscriber)
    }

    func subscribe(
        comparator: @escaping (InAppMessageState, InAppMessageState) -> Bool,
        subscriber: InAppMessageStoreSubscriber
    ) -> Task<Void, Never> {
        inner.subscribe(comparator: comparator, subscriber: subscriber)
    }
}
