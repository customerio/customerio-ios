@testable import CioInternalCommon
@testable import CioMessagingInAppMocks
@testable import CioMessagingInApp
import SharedTests
import XCTest

extension InAppMessageManager {
    func dispatchAsync(action: InAppMessageAction) async {
        await dispatch(action: action).value
    }
}

private final class MainThreadDeinitTrackingSubscriber: InAppMessageStoreSubscriber {
    private let onDeinit: () -> Void

    init(onDeinit: @escaping () -> Void) {
        self.onDeinit = onDeinit
        super.init { _ in }
    }

    deinit {
        onDeinit()
    }
}

class InAppMessageStateTests: IntegrationTest {
    private struct FetchHarness {
        let gist: Gist
        let threadUtil: ThreadUtilStub
        let queueNetwork: GistQueueNetworkMock
        let inAppMessageManager: InAppMessageManagerMock
    }

    var inAppMessageManager: InAppMessageManager!
    private let engineWebMock = EngineWebInstanceMock()
    private var engineWebProvider: EngineWebProvider {
        EngineWebProviderStub(engineWebMock: engineWebMock)
    }

    private let globalEventListener = InAppEventListenerMock()
    private var applicationStateProviderMock: ApplicationStateProviderMock!
    var gist: Gist!
    var queueManager: QueueManager!

    override func setUp() {
        super.setUp()
        engineWebMock.underlyingView = UIView()
        applicationStateProviderMock = ApplicationStateProviderMock()
        applicationStateProviderMock.underlyingApplicationState = .active
        MessagingInApp.shared.setEventListener(globalEventListener)

        mockCollection.add(mocks: [engineWebMock, globalEventListener, applicationStateProviderMock])

        diGraphShared.override(value: CioThreadUtil(), forType: ThreadUtil.self)
        diGraphShared.override(value: engineWebProvider, forType: EngineWebProvider.self)
        diGraphShared.override(value: applicationStateProviderMock, forType: ApplicationStateProvider.self)

        inAppMessageManager = InAppMessageStoreManager(
            logger: diGraphShared.logger,
            threadUtil: diGraphShared.threadUtil,
            logManager: diGraphShared.logManager,
            gistDelegate: diGraphShared.gistDelegate,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            eventBusHandler: diGraphShared.eventBusHandler
        )

        diGraphShared.override(value: inAppMessageManager, forType: InAppMessageManager.self)

        queueManager = QueueManager(
            keyValueStore: diGraphShared.sharedKeyValueStorage,
            gistQueueNetwork: gistQueueNetworkMock,
            inAppMessageManager: inAppMessageManager,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            inboxMessageCache: diGraphShared.inboxMessageCacheManager,
            visualInboxRepository: diGraphShared.visualInboxRepository,
            logger: diGraphShared.logger
        )

        gist = Gist(
            logger: diGraphShared.logger,
            gistDelegate: diGraphShared.gistDelegate,
            inAppMessageManager: inAppMessageManager,
            queueManager: queueManager,
            threadUtil: diGraphShared.threadUtil,
            sseLifecycleManager: diGraphShared.sseLifecycleManager,
            applicationStateProvider: applicationStateProviderMock
        )
    }

    // This add a wait so that all the middlewares are done processing by the time we check state
    func dispatchAndWait(_ action: InAppMessageAction, timeout seconds: TimeInterval = 3) async throws {
        let expectation = XCTestExpectation(description: "Action completed: \(action)")
        inAppMessageManager.dispatch(action: action) {
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: seconds)
    }

    override func tearDown() {
        inAppMessageManager = nil
        super.tearDown()
    }

    @MainActor
    private func subscribeWithTaskAsLastSubscriberOwner(onDeinit: @escaping () -> Void) -> Task<Void, Never> {
        let subscriber = MainThreadDeinitTrackingSubscriber(onDeinit: onDeinit)

        return inAppMessageManager.subscribe(comparator: { _, _ in false }, subscriber: subscriber)
    }

    func test_subscribe_whenTaskOwnsLastSubscriberReference_thenDeinitializesSubscriberOnMainThread() async {
        let deinitExpectation = expectation(description: "Subscriber deinitialized")
        let subscribeTask = await subscribeWithTaskAsLastSubscriberOwner {
            XCTAssertTrue(Thread.isMainThread)
            deinitExpectation.fulfill()
        }

        await subscribeTask.value
        await fulfillment(of: [deinitExpectation], timeout: 1)
    }

    @MainActor
    private func unsubscribeWithTaskAsLastSubscriberOwner(onDeinit: @escaping () -> Void) async -> Task<Void, Never> {
        let subscriber = MainThreadDeinitTrackingSubscriber(onDeinit: onDeinit)

        await inAppMessageManager.subscribe(comparator: { _, _ in false }, subscriber: subscriber).value

        return inAppMessageManager.unsubscribe(subscriber: subscriber)
    }

    func test_unsubscribe_whenTaskOwnsLastSubscriberReference_thenDeinitializesSubscriberOnMainThread() async {
        let deinitExpectation = expectation(description: "Subscriber deinitialized")
        let unsubscribeTask = await unsubscribeWithTaskAsLastSubscriberOwner {
            XCTAssertTrue(Thread.isMainThread)
            deinitExpectation.fulfill()
        }

        await unsubscribeTask.value
        await fulfillment(of: [deinitExpectation], timeout: 1)
    }

    // MARK: - State Tests

    func test_initialState_expectDefaultValues() async {
        let state = await inAppMessageManager.state
        XCTAssertEqual(state.siteId, "")
        XCTAssertEqual(state.dataCenter, "")
        XCTAssertEqual(state.environment, .production)
        XCTAssertEqual(state.pollInterval, 600)
        XCTAssertNil(state.userId)
        XCTAssertNil(state.currentRoute)
        XCTAssertEqual(state.useSse, false)
        XCTAssertEqual(state.modalMessageState, .initial)
        XCTAssertTrue(state.messagesInQueue.isEmpty)
        XCTAssertTrue(state.shownMessageQueueIds.isEmpty)
    }

    func test_initialize_expectCorrectStateUpdate() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: "testSite", dataCenter: "testDC", environment: .development))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.siteId, "testSite")
        XCTAssertEqual(state.dataCenter, "testDC")
        XCTAssertEqual(state.environment, .development)
    }

    func test_setUserIdentifier_expectUserIdUpdate() async {
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "testUser"))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.userId, "testUser")
    }

    func test_setPageRoute_expectRouteUpdate() async {
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "testRoute"))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.currentRoute, "testRoute")
    }

    func test_processMessageQueue_expectMessagesAddedToQueue() async {
        let messages = [Message(queueId: "1"), Message(queueId: "2")]
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: messages))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.messagesInQueue.count, 2)
        XCTAssertTrue(state.messagesInQueue.contains { $0.queueId == "1" })
        XCTAssertTrue(state.messagesInQueue.contains { $0.queueId == "2" })
    }

    func test_displayMessage_expectMessageStateUpdated() async {
        let message = Message(queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .loadMessage(message: message))
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .displayed(message: message))
        XCTAssertTrue(state.shownMessageQueueIds.contains("1"))
    }

    func test_dismissMessage_expectMessageStateDismissed() async {
        let message = Message(queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .dismissed(message: message))
    }

    func test_resetState_expectInitialStateRestored() async {
        // Setup user
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .resetState)

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.siteId, "")
        XCTAssertEqual(state.dataCenter, "")
        XCTAssertEqual(state.environment, .production)
        XCTAssertNil(state.userId)
        XCTAssertNil(state.currentRoute)
        XCTAssertEqual(state.modalMessageState, .initial)
        XCTAssertTrue(state.messagesInQueue.isEmpty)
        XCTAssertTrue(state.shownMessageQueueIds.isEmpty)
    }

    // MARK: - User Switch Tests

    func test_setUserToken_givenDifferentUserSet_expectPreviousUserStateClearedAndNewUserFetched() async {
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "user-a"))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [Message(queueId: "user-a-message")]))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))
        gistQueueNetworkMock.resetMock()

        gist.setUserToken("user-b")

        let state = await inAppMessageManager.waitForState(pollInterval: 0.01) { $0.userId == "user-b" }
        XCTAssertTrue(state.messagesInQueue.isEmpty)
        XCTAssertFalse(state.useSse)
        await waitUntil(pollInterval: 0.01) {
            self.gistQueueNetworkMock.requestReceivedInvocations.contains { $0.state.userId == "user-b" }
        }
    }

    func test_setUserToken_givenAnonymousUser_expectStateKept() async {
        await inAppMessageManager.dispatchAsync(action: .setAnonymousIdentifier(anonymousId: "anonymous-id"))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [Message(queueId: "anonymous-message")]))

        gist.setUserToken("user-b")

        let state = await inAppMessageManager.waitForState(pollInterval: 0.01) { $0.userId == "user-b" }
        XCTAssertEqual(state.anonymousId, "anonymous-id")
        XCTAssertTrue(state.messagesInQueue.contains { $0.queueId == "anonymous-message" })
    }

    func test_setUserToken_givenRepeatedUserSwitches_expectEachUserSetAndFetched() async {
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "user-0"))

        for index in 1 ... 25 {
            let userId = "user-\(index)"
            gist.setUserToken(userId)

            _ = await inAppMessageManager.waitForState(pollInterval: 0.01) { $0.userId == userId }
            await waitUntil(pollInterval: 0.01) {
                self.gistQueueNetworkMock.requestReceivedInvocations.contains { $0.state.userId == userId }
            }
        }
    }

    func test_setUserToken_givenDifferentUserSet_expectSseStoppedAfterResetAndBeforeNewUserSet() async {
        let sseLifecycleManager = SseLifecycleManagerMock()
        let gistUnderTest = Gist(
            logger: diGraphShared.logger,
            gistDelegate: diGraphShared.gistDelegate,
            inAppMessageManager: inAppMessageManager,
            queueManager: queueManager,
            threadUtil: diGraphShared.threadUtil,
            sseLifecycleManager: sseLifecycleManager,
            applicationStateProvider: applicationStateProviderMock
        )
        // Subscribers are notified inside the dispatch, so this always holds the store's current userId.
        let currentUserId = Synchronized<String?>(nil)
        let userIdSubscriber = InAppMessageStoreSubscriber { currentUserId.wrappedValue = $0.userId }
        await inAppMessageManager.subscribe(keyPath: \.userId, subscriber: userIdSubscriber).value
        let userIdsWhenStopped = Synchronized<[String?]>([])
        sseLifecycleManager.stopConnectionClosure = {
            userIdsWhenStopped.mutating { $0.append(currentUserId.wrappedValue) }
        }
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "user-a"))

        gistUnderTest.setUserToken("user-b")

        _ = await inAppMessageManager.waitForState(pollInterval: 0.01) { $0.userId == "user-b" }
        XCTAssertEqual(userIdsWhenStopped.wrappedValue, [nil])
        withExtendedLifetime(userIdSubscriber) {}
    }

    // MARK: - Message Processing Tests

    func test_processMessageQueue_givenMessagePriorities_expectHighestPriorityLoaded() async {
        let messages = [
            Message(priority: 2, queueId: "1"),
            Message(priority: 1, queueId: "2"),
            Message(priority: 3, queueId: "3")
        ]

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: messages))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.messagesInQueue.count, 3)

        state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }

        if case .loading(let message) = state.modalMessageState {
            XCTAssertEqual(message.queueId, "2")
        } else {
            XCTFail("Expected loading state with highest priority message")
        }
    }

    func test_processMessageQueue_givenDuplicateMessages_expectDuplicatesRemoved() async {
        let messages = [
            Message(queueId: "1"),
            Message(queueId: "1"),
            Message(queueId: "2")
        ]

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: messages))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.messagesInQueue.count, 2)
        XCTAssertTrue(state.messagesInQueue.contains { $0.queueId == "1" })
        XCTAssertTrue(state.messagesInQueue.contains { $0.queueId == "2" })
    }

    func test_routeChange_givenMessageWithPageRule_expectMessageStateUpdated() async throws {
        let message = Message(pageRule: "home", queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        try await dispatchAndWait(.setPageRoute(route: "home"))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.currentRoute, "home")

        if case .loading(let loadingMessage) = state.modalMessageState {
            XCTAssertEqual(loadingMessage.queueId, "1")
        } else {
            XCTFail("Expected loading state with message")
        }

        // Change route to dismiss the message
        try await dispatchAndWait(.setPageRoute(route: "profile"))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.currentRoute, "profile")

        if case .dismissed(let dismissedMessage) = state.modalMessageState {
            XCTAssertEqual(dismissedMessage.queueId, "1")
        } else {
            XCTFail("Expected dismissed state")
        }
    }

    // MARK: - Modal Loaded While App Is Not Active Tests

    /// Loads the message's modal and has the engine report it loaded while the app is in the given state.
    private func loadModal(_ message: Message, whileAppIs applicationState: UIApplication.State) async {
        applicationStateProviderMock.underlyingApplicationState = applicationState
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        await waitUntil { self.engineWebMock.delegate != nil }
        await MainActor.run { engineWebMock.delegate?.routeLoaded(route: message.messageId) }
    }

    private func activateApp() async {
        applicationStateProviderMock.underlyingApplicationState = .active
        await MainActor.run {
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        }
    }

    func test_modalLoaded_whenAppIsActive_thenShownImmediately() async {
        await loadModal(Message(queueId: "1"), whileAppIs: .active)

        _ = await inAppMessageManager.waitForState { $0.modalMessageState.isDisplayed }
        XCTAssertEqual(globalEventListener.messageShownCallsCount, 1)
    }

    func test_modalLoaded_whenAppIsInactive_thenWaitsAndIsShownOnceWhenAppBecomesActive() async {
        let message = Message(queueId: "1")
        await loadModal(message, whileAppIs: .inactive)

        let stoppedWaiting = await stateBecomes(within: 0.5) { $0.modalMessageState != .loading(message: message) }
        XCTAssertFalse(stoppedWaiting, "The loaded modal must be kept, not dismissed and loaded again")
        XCTAssertFalse(globalEventListener.messageDismissedCalled)
        XCTAssertFalse(globalEventListener.messageShownCalled)

        await activateApp()
        _ = await inAppMessageManager.waitForState { $0.modalMessageState == .displayed(message: message) }
        await activateApp()

        let shownAgain = await stateBecomes(within: 0.5) { _ in self.globalEventListener.messageShownCallsCount > 1 }
        XCTAssertFalse(shownAgain)
    }

    func test_modalLoaded_whenAppIsInBackground_thenLetGoWithoutDismissedEvent() async {
        let message = Message(queueId: "1")
        await loadModal(message, whileAppIs: .background)

        let state = await inAppMessageManager.waitForState { $0.modalMessageState == .initial }
        XCTAssertEqual(state.messagesInQueue, [message])
        XCTAssertFalse(globalEventListener.messageDismissedCalled)
    }

    func test_modalWaitingForActiveApp_whenAppEntersBackground_thenLetGoWithoutDismissedEvent() async {
        let message = Message(queueId: "1")
        await loadModal(message, whileAppIs: .inactive)

        // Back at once, before the store has let go of the modal.
        await MainActor.run {
            NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        }

        let state = await inAppMessageManager.waitForState { $0.modalMessageState == .initial }
        XCTAssertEqual(state.messagesInQueue, [message])
        let shown = await stateBecomes(within: 0.5) { $0.modalMessageState.isDisplayed }
        XCTAssertFalse(shown)
        XCTAssertFalse(globalEventListener.messageDismissedCalled)
    }

    func test_modalWaitingForActiveApp_whenUserSignsOut_thenNotShown() async {
        await loadModal(Message(queueId: "1"), whileAppIs: .inactive)
        // Held so the test doesn't depend on when the dismissed modal is released.
        let modal = engineWebMock.delegate

        await inAppMessageManager.dispatchAsync(action: .resetState)
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await activateApp()

        let shown = await stateBecomes(within: 0.5) { $0.modalMessageState.isDisplayed }
        XCTAssertFalse(shown)
        withExtendedLifetime(modal) {}
    }

    func test_modalWaitingForActiveApp_whenRouteStopsMatchingPageRule_thenNotShown() async {
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "home"))
        await loadModal(Message(pageRule: "home", queueId: "1"), whileAppIs: .inactive)
        // Held so the test doesn't depend on when the dismissed modal is released.
        let modal = engineWebMock.delegate

        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "profile"))
        await activateApp()

        let shown = await stateBecomes(within: 0.5) { $0.modalMessageState.isDisplayed }
        XCTAssertFalse(shown)
        withExtendedLifetime(modal) {}
    }

    func test_modalWaitingForActiveApp_whenSameMessageIsLoadedAgain_thenStaysLoading() async {
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "home"))
        let message = Message(pageRule: "home", queueId: "1")
        await loadModal(message, whileAppIs: .inactive)
        // Held so the test doesn't depend on when the dismissed modal is released.
        let modal = engineWebMock.delegate

        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "profile"))
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "home"))
        await activateApp()

        let shownBeforeLoaded = await stateBecomes(within: 0.5) { $0.modalMessageState != .loading(message: message) }
        XCTAssertFalse(shownBeforeLoaded, "The first modal must not show the message its replacement is still loading")
        withExtendedLifetime(modal) {}
    }

    // MARK: - Inline Tests

    func test_embedMessage_expectNoStateChange() async {
        let elementId = "testElementId"

        let message = Message(elementId: elementId, queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .initial)
        XCTAssertTrue(state.embeddedMessagesState.getMessage(forElementId: elementId)?.message?.queueId == "1")
        XCTAssertFalse(state.shownMessageQueueIds.contains("1"))
    }

    func test_embedMessage_givenDuplicateElementId_expectOnlyOneMessageAdded() async {
        let elementId = String.random
        let message1 = Message(elementId: elementId, queueId: "1")
        let message2 = Message(elementId: elementId, queueId: "2")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message1, message2]))

        let state = await inAppMessageManager.state
        let embeddedMessage = state.embeddedMessagesState.getMessage(forElementId: elementId)

        XCTAssertNotNil(embeddedMessage)
        XCTAssertEqual(embeddedMessage?.message?.queueId, "1") // At equal priority, the first candidate takes the element
    }

    func test_processMessageQueue_whenMoreImportantInlineMessageComesFirst_thenItIsEmbedded() async {
        let high = Message(priority: 1, elementId: "e", queueId: "high")
        let low = Message(priority: 10, elementId: "e", queueId: "low")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [high, low]))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.embeddedMessagesState.getMessage(forElementId: "e"), .readyToEmbed(message: high, elementId: "e"))
    }

    func test_processMessageQueue_whenLessImportantInlineMessageComesFirst_thenMoreImportantIsEmbedded() async {
        let high = Message(priority: 1, elementId: "e", queueId: "high")
        let low = Message(priority: 10, elementId: "e", queueId: "low")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [low, high]))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.embeddedMessagesState.getMessage(forElementId: "e"), .readyToEmbed(message: high, elementId: "e"))
    }

    func test_processMessageQueue_whenMoreImportantInlineMessageArrivesBeforeElementIsEmbedded_thenItTakesTheElement() async {
        let high = Message(priority: 1, elementId: "e", queueId: "high")
        let low = Message(priority: 10, elementId: "e", queueId: "low")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [low]))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [low, high]))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.embeddedMessagesState.getMessage(forElementId: "e"), .readyToEmbed(message: high, elementId: "e"))
    }

    func test_processMessageQueue_whenElementIsAlreadyEmbedded_thenMoreImportantMessageDoesNotReplaceIt() async {
        let high = Message(priority: 1, elementId: "e", queueId: "high")
        let low = Message(priority: 10, elementId: "e", queueId: "low")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [low]))
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: low))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [high]))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.embeddedMessagesState.getMessage(forElementId: "e"), .embedded(message: low, elementId: "e"))
    }

    func test_dismissEmbeddedMessage_expectStateUpdatedToDismissed() async {
        let elementId = String.random
        let message = Message(elementId: elementId, queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message))

        let state = await inAppMessageManager.state
        let embeddedMessage = state.embeddedMessagesState.getMessage(forElementId: elementId)

        XCTAssertNotNil(embeddedMessage)
        XCTAssertEqual(embeddedMessage?.message?.queueId, "1")
        XCTAssertEqual(embeddedMessage, .dismissed(message: message))
    }

    func test_readyToEmbedMessage_expectStateUpdatedToEmbedded() async {
        let elementId = String.random
        let message = Message(elementId: elementId, queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))

        let state = await inAppMessageManager.state
        let embeddedMessage = state.embeddedMessagesState.getMessage(forElementId: elementId)

        XCTAssertNotNil(embeddedMessage)
        XCTAssertEqual(embeddedMessage?.message?.queueId, "1")
        XCTAssertEqual(embeddedMessage, .embedded(message: message, elementId: elementId))
    }

    func test_embedMessage_givenRouteMismatch_expectMessageNotEmbedded() async {
        let elementId = String.random
        let message = Message(pageRule: "home", elementId: elementId, queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "profile"))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))

        let state = await inAppMessageManager.state
        let embeddedMessage = state.embeddedMessagesState.getMessage(forElementId: elementId)

        XCTAssertNil(embeddedMessage) // Message should not be embedded as the route doesn't match
    }

    func test_embedMessage_givenRouteMatch_expectMessageEmbedded() async {
        let elementId = String.random
        let message = Message(pageRule: "home", elementId: elementId, queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "home"))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))

        let state = await inAppMessageManager.state
        let embeddedMessage = state.embeddedMessagesState.getMessage(forElementId: elementId)

        XCTAssertNotNil(embeddedMessage)
        XCTAssertEqual(embeddedMessage?.message?.queueId, "1")
    }

    func test_processMessageQueue_givenMultipleEmbeddedMessages_expectAllEmbedded() async {
        let message1 = Message(elementId: "element1", queueId: "1")
        let message2 = Message(elementId: "element2", queueId: "2")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message1, message2]))

        let state = await inAppMessageManager.state
        let embeddedMessage1 = state.embeddedMessagesState.getMessage(forElementId: "element1")
        let embeddedMessage2 = state.embeddedMessagesState.getMessage(forElementId: "element2")

        XCTAssertNotNil(embeddedMessage1)
        XCTAssertEqual(embeddedMessage1?.message?.queueId, "1")

        XCTAssertNotNil(embeddedMessage2)
        XCTAssertEqual(embeddedMessage2?.message?.queueId, "2")
    }

    // MARK: - Inline messages leave the modal alone

    /// Polls the store until `condition` holds, and returns whether it did before the timeout.
    /// Unlike `waitForState`, a timeout is not a failure, so a test can assert that an
    /// asynchronous state change never arrives.
    private func stateBecomes(
        within timeout: TimeInterval,
        _ condition: @escaping (InAppMessageState) -> Bool
    ) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if await condition(inAppMessageManager.state) { return true }
            try? await Task.sleep(nanoseconds: 10000000)
        } while Date() < deadline
        return false
    }

    func test_dismissInlineMessage_whenModalDisplayed_thenModalStaysDisplayed() async {
        // Point the shared Gist provider at this test's store, so a dismissal asked of it would show here.
        diGraphShared.override(value: gist, forType: GistProvider.self)
        let modalMessage = Message(queueId: "modal")
        let inlineMessage = Message(elementId: "banner", queueId: "inline")
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [inlineMessage]))
        let inlineView = await MainActor.run { GistInlineMessageUIView(elementId: "banner") }
        await waitUntil { await MainActor.run { inlineView.inAppMessageView != nil } }
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: inlineMessage))
        await inAppMessageManager.dispatchAsync(action: .loadMessage(message: modalMessage))
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: modalMessage))

        // What tearing down an inline view dispatches for its message.
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: inlineMessage, shouldLog: false, viaCloseAction: false))

        // The inline view takes its message's view off screen...
        await waitUntil { await MainActor.run { inlineView.inAppMessageView == nil } }
        // ...which must not go on to dismiss the modal.
        let modalLeftDisplayed = await stateBecomes(within: 0.5) { !$0.modalMessageState.isDisplayed }
        XCTAssertFalse(modalLeftDisplayed, "Removing an inline message's view must not dismiss the displayed modal")
        let state = await inAppMessageManager.state
        XCTAssertEqual(state.embeddedMessagesState.getMessage(forElementId: "banner"), .dismissed(message: inlineMessage))
        XCTAssertEqual(globalEventListener.messageDismissedCallsCount, 1, "Only the inline message is dismissed")
    }

    // MARK: - Late Modal Display Tests

    /// Checks that the message is loading, can be shown, and is the only one that counts as shown.
    private func assertOnlyModalShown(_ message: Message, file: StaticString = #filePath, line: UInt = #line) async {
        var state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .loading(message: message), file: file, line: line)

        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .displayed(message: message), file: file, line: line)
        XCTAssertEqual(state.shownMessageQueueIds, [message.queueId], file: file, line: line)
        XCTAssertEqual(globalEventListener.messageShownCallsCount, 1, file: file, line: line)
    }

    func test_displayModal_whenAlreadyDismissed_thenIgnoredAndNextModalIsShown() async {
        let message = Message(queueId: "1")
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message, shouldLog: false, viaCloseAction: false))

        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))

        let nextMessage = Message(queueId: "2")
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [nextMessage]))
        await assertOnlyModalShown(nextMessage)
    }

    func test_displayModal_whenUserSignedOut_thenIgnoredAndNextModalIsShown() async {
        let message = Message(queueId: "1")
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        await inAppMessageManager.dispatchAsync(action: .resetState)
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))

        let nextMessage = Message(queueId: "2")
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [nextMessage]))
        await assertOnlyModalShown(nextMessage)
    }

    func test_displayModal_whenAnotherModalIsLoading_thenIgnoredAndOtherModalIsShown() async {
        let message = Message(queueId: "1")
        let otherMessage = Message(queueId: "2")
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message, shouldLog: false, viaCloseAction: false))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [otherMessage]))

        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))

        await assertOnlyModalShown(otherMessage)
    }

    // MARK: - Engine Action Tests

    func test_engineAction_givenTapAction_expectCallbackCalled() async {
        let message = Message(queueId: "1")
        let route = "testRoute"
        let action = "testAction"
        let name = "testName"

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .engineAction(action: .tap(message: message, route: route, name: name, action: action)))

        XCTAssertTrue(globalEventListener.messageActionTakenCalled)
        XCTAssertEqual(globalEventListener.messageActionTakenReceivedArguments?.message.deliveryId, message.gistProperties.campaignId)
        XCTAssertEqual(globalEventListener.messageActionTakenReceivedArguments?.actionValue, action)
        XCTAssertEqual(globalEventListener.messageActionTakenReceivedArguments?.actionName, name)
    }

    func test_engineAction_givenMessageLoadingFailed_expectMessageDismissed() async {
        let message = Message(queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .engineAction(action: .messageLoadingFailed(message: message, error: InAppMessageError(reason: .renderFailed))))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .dismissed(message: message))

        XCTAssertTrue(globalEventListener.errorWithMessageAndErrorCalled)
        XCTAssertEqual(globalEventListener.errorWithMessageAndErrorReceivedArguments?.message.deliveryId, message.gistProperties.campaignId)
        // The reason now travels with the failure instead of being lost between the engine and the host.
        XCTAssertEqual(globalEventListener.errorWithMessageAndErrorReceivedArguments?.error.reason, .renderFailed)
    }

    func test_messageLoadingFailed_whenInlineMessageFailsWithModalDisplayed_thenModalStaysDisplayed() async {
        let modalMessage = Message(queueId: "modal")
        let inlineMessage = Message(elementId: "banner", queueId: "inline")
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [inlineMessage]))
        await inAppMessageManager.dispatchAsync(action: .loadMessage(message: modalMessage))
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: modalMessage))

        await inAppMessageManager.dispatchAsync(action: .engineAction(action: .messageLoadingFailed(message: inlineMessage, error: InAppMessageError(reason: .timeout))))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .displayed(message: modalMessage))
        XCTAssertEqual(globalEventListener.errorWithMessageAndErrorReceivedArguments?.error.reason, .timeout)
    }

    func test_messageLoadingFailed_whenInlineMessageFailsWithModalLoading_thenModalStaysLoading() async {
        let modalMessage = Message(queueId: "modal")
        let inlineMessage = Message(elementId: "banner", queueId: "inline")
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [inlineMessage, modalMessage]))
        var state = await inAppMessageManager.waitForState { $0.modalMessageState.isLoading }
        XCTAssertEqual(state.modalMessageState, .loading(message: modalMessage))

        await inAppMessageManager.dispatchAsync(action: .engineAction(action: .messageLoadingFailed(message: inlineMessage, error: InAppMessageError(reason: .timeout))))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .loading(message: modalMessage))
    }

    func test_processMessageQueue_givenDismissedMessage_expectMessageNotDisplayedAgain() async {
        let message = Message(queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "testUser"))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message))

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .dismissed(message: message))
        XCTAssertTrue(state.shownMessageQueueIds.contains(message.queueId!))

        XCTAssertEqual(globalEventListener.messageShownCallsCount, 1)
        XCTAssertEqual(globalEventListener.messageDismissedCallsCount, 1)
    }

    // MARK: - Route Change Tests

    func test_setPageRoute_givenNoUser_expectRouteUpdatedWithoutProcessingMessages() async {
        var state = await inAppMessageManager.state
        XCTAssertNil(state.userId)
        XCTAssertNil(state.currentRoute)

        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "home"))

        state = await inAppMessageManager.state
        XCTAssertNil(state.userId)
        XCTAssertEqual(state.currentRoute, "home")
        XCTAssertEqual(state.modalMessageState, .initial)
        XCTAssertTrue(state.messagesInQueue.isEmpty)

        XCTAssertFalse(globalEventListener.messageShownCalled)
        XCTAssertFalse(globalEventListener.messageDismissedCalled)
        XCTAssertFalse(globalEventListener.errorWithMessageCalled)
        XCTAssertFalse(globalEventListener.errorWithMessageAndErrorCalled)
        XCTAssertFalse(globalEventListener.messageActionTakenCalled)
    }

    func test_routeChange_expectMessageProcessing() async throws {
        let message1 = Message(pageRule: "home", queueId: "1")
        let message2 = Message(pageRule: "profile", queueId: "2")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message1, message2]))

        // Set route to "home"
        try await dispatchAndWait(.setPageRoute(route: "home"))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.currentRoute, "home")

        state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }

        if case .loading(let loadingMessage) = state.modalMessageState {
            XCTAssertEqual(loadingMessage.queueId, "1")
        } else {
            XCTFail("Expected loading state with message 1")
        }

        // Change route to "profile"
        try await dispatchAndWait(.setPageRoute(route: "profile"))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.currentRoute, "profile")

        state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }

        if case .loading(let loadingMessage) = state.modalMessageState {
            XCTAssertEqual(loadingMessage.queueId, "2")
        } else {
            XCTFail("Expected loading state with message 2")
        }
    }

    func test_routeChange_givenMessageBeingProcessed_expectMessageHandledCorrectly() async throws {
        let message = Message(pageRule: "home", queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "home"))
        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .loading(message: message))

        try await dispatchAndWait(.setPageRoute(route: "profile"))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .dismissed(message: message))
        XCTAssertEqual(state.currentRoute, "profile")

        try await dispatchAndWait(.setPageRoute(route: "home"))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .loading(message: message))
    }

    // MARK: - Callback Tests

    func test_displayMessage_expectMessageShownCallbackCalled() async {
        let message = Message(queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .loadMessage(message: message))
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message))

        XCTAssertTrue(globalEventListener.messageShownCalled)
        XCTAssertEqual(globalEventListener.messageShownReceivedArguments?.deliveryId, message.gistProperties.campaignId)
    }

    func test_dismissMessage_expectMessageDismissedCallbackCalled() async {
        let message = Message(queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message))

        XCTAssertTrue(globalEventListener.messageDismissedCalled)
        XCTAssertEqual(globalEventListener.messageDismissedReceivedArguments?.deliveryId, message.gistProperties.campaignId)
    }

    func test_engineAction_givenMessageLoadingFailed_expectErrorCallbackCalled() async {
        let message = Message(queueId: "1")

        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .engineAction(action: .messageLoadingFailed(message: message, error: InAppMessageError(reason: .renderFailed))))

        XCTAssertTrue(globalEventListener.errorWithMessageAndErrorCalled)
        XCTAssertEqual(globalEventListener.errorWithMessageAndErrorReceivedArguments?.message.deliveryId, message.gistProperties.campaignId)
        XCTAssertEqual(globalEventListener.errorWithMessageAndErrorReceivedArguments?.error.reason, .renderFailed)
    }

    // MARK: fetch user messages from backend services

    /// A queue fetch should run above deferrable background processing, but does not need the
    /// interactive priority reserved for UI work.
    ///
    /// Every collaborator capable of replaying state or scheduling observable work on this path is
    /// isolated in this test. Building a `Gist` on the class-wide `InAppMessageStoreManager` is not
    /// viable here: `init` subscribes to the store, ReSwift replays the current state to a new
    /// subscriber, and that replay drives a fetch of its own. It arrives on a store task at an
    /// unpredictable moment, is indistinguishable from the fetch under test, and — because the store
    /// keeps the subscription alive — can still arrive after this test has finished.
    /// `InAppMessageManagerMock` gives the Gist no store to subscribe to and hands it state
    /// synchronously, so the only fetch that can occur is the one asked for below, and it completes
    /// before the call returns. The controlled 304 response also returns before the shared visual
    /// inbox repository can be reached.
    private func makeFetchHarness(
        applicationState: UIApplication.State,
        pollInterval: TimeInterval = 600,
        failedInboxDeletes: [String: FailedInboxDelete] = [:]
    ) async -> FetchHarness {
        let state = InAppMessageState(siteId: .random, dataCenter: .random, pollInterval: pollInterval, userId: .random, failedInboxDeletes: failedInboxDeletes)
        let applicationStateProvider = ApplicationStateProviderMock()
        applicationStateProvider.underlyingApplicationState = applicationState

        let inAppMessageManagerMock = InAppMessageManagerMock()
        // Inert subscriptions: no state replay, so nothing in `init` can schedule a fetch.
        inAppMessageManagerMock.subscribeClosure = { _, _ in Task {} }
        inAppMessageManagerMock.unsubscribeClosure = { _ in Task {} }
        inAppMessageManagerMock.dispatchClosure = { _, completion in
            completion?()
            return Task {}
        }
        inAppMessageManagerMock.fetchStateClosure = { completion in
            completion(state)
            return Task { state }
        }

        let queueNetworkMock = GistQueueNetworkMock()
        // 304 with no cached response is the shortest path through `QueueManager` that still proves a
        // request was made, and it finishes inline.
        queueNetworkMock.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(
                url: URL(string: "https://test.com")!, statusCode: 304, httpVersion: nil, headerFields: nil
            )!

            completionHandler(.success((Data(), response)))
        }

        let queueManagerUnderTest = QueueManager(
            keyValueStore: InMemorySharedKeyValueStorage(),
            gistQueueNetwork: queueNetworkMock,
            inAppMessageManager: inAppMessageManagerMock,
            anonymousMessageManager: AnonymousMessageManagerMock(),
            inboxMessageCache: InboxMessageCacheManager(
                keyValueStore: InMemorySharedKeyValueStorage(),
                logger: diGraphShared.logger
            ),
            visualInboxRepository: diGraphShared.visualInboxRepository,
            logger: diGraphShared.logger
        )

        let threadUtil = ThreadUtilStub()
        let gistUnderTest = await MainActor.run {
            Gist(
                logger: diGraphShared.logger,
                gistDelegate: diGraphShared.gistDelegate,
                inAppMessageManager: inAppMessageManagerMock,
                queueManager: queueManagerUnderTest,
                threadUtil: threadUtil,
                sseLifecycleManager: SseLifecycleManagerMock(),
                applicationStateProvider: applicationStateProvider
            )
        }

        return FetchHarness(gist: gistUnderTest, threadUtil: threadUtil, queueNetwork: queueNetworkMock, inAppMessageManager: inAppMessageManagerMock)
    }

    func test_fetchUserMessages_givenFailedInboxDelete_expectRetryDispatchedAfterSuccessfulFetch() async {
        let failedDelete = FailedInboxDelete(message: makeInboxMessage(queueId: "doomed-1"), retries: 0)
        let harness = await makeFetchHarness(applicationState: .active, failedInboxDeletes: ["doomed-1": failedDelete])

        await MainActor.run { harness.gist.fetchUserMessages() }

        let actions = harness.inAppMessageManager.dispatchReceivedInvocations.map(\.action)
        XCTAssertEqual(actions.last, .retryFailedInboxDeletes)
    }

    func test_fetchUserMessages_givenFailedInboxDeleteAndFetchFails_expectNoRetry() async {
        let failedDelete = FailedInboxDelete(message: makeInboxMessage(queueId: "doomed-1"), retries: 0)
        let harness = await makeFetchHarness(applicationState: .active, failedInboxDeletes: ["doomed-1": failedDelete])
        harness.queueNetwork.requestClosure = { _, _, completionHandler in
            completionHandler(.failure(GistNetworkError.serverError))
        }

        await MainActor.run { harness.gist.fetchUserMessages() }

        let actions = harness.inAppMessageManager.dispatchReceivedInvocations.map(\.action)
        XCTAssertTrue(actions.contains(.clearMessageQueue))
        XCTAssertFalse(actions.contains(.retryFailedInboxDeletes))
    }

    func test_fetchUserMessages_givenIdentifiedUser_expectSingleQueueFetchScheduledAtUtilityPriority() async throws {
        let harness = await makeFetchHarness(applicationState: .active)

        // The production application-state provider requires this selector to run on main.
        await MainActor.run { harness.gist.fetchUserMessages() }

        // Both counts are exact. The whole path ran inline on this thread, so anything beyond one
        // utility dispatch or one request would be a second fetch this test never asked for.
        XCTAssertEqual(harness.threadUtil.runUtilityCallsCount, 1)
        XCTAssertEqual(harness.threadUtil.runBackgroundCallsCount, 0)
        XCTAssertEqual(harness.queueNetwork.requestCallsCount, 1)
    }

    func test_fetchUserMessages_givenBackgroundApp_expectNoQueueFetchScheduled() async {
        let harness = await makeFetchHarness(applicationState: .background)

        await MainActor.run { harness.gist.fetchUserMessages() }

        XCTAssertEqual(harness.threadUtil.runUtilityCallsCount, 0)
        XCTAssertEqual(harness.threadUtil.runBackgroundCallsCount, 0)
        XCTAssertEqual(harness.queueNetwork.requestCallsCount, 0)
    }

    func test_fetchUserMessagesFromRemoteQueue_givenActiveApp_expectMainActorSetupAndUtilityFetch() async {
        let harness = await makeFetchHarness(applicationState: .active)

        harness.gist.fetchUserMessagesFromRemoteQueue()

        await waitUntil {
            harness.threadUtil.runMainActorExecutionsCount >= 1
        }

        XCTAssertEqual(harness.threadUtil.runUtilityCallsCount, 1)
        XCTAssertEqual(harness.threadUtil.runBackgroundCallsCount, 0)
        XCTAssertEqual(harness.queueNetwork.requestCallsCount, 1)

        let executionsBeforeReset = harness.threadUtil.runMainActorExecutionsCount
        harness.gist.resetState()
        await waitUntil {
            harness.threadUtil.runMainActorExecutionsCount > executionsBeforeReset
        }
    }

    func test_fetchUserMessagesFromRemoteQueue_givenReplacedTimer_expectResetStopsAllPolling() async throws {
        let harness = await makeFetchHarness(applicationState: .active, pollInterval: 0.05)

        harness.gist.fetchUserMessagesFromRemoteQueue()
        harness.gist.fetchUserMessagesFromRemoteQueue()
        await waitUntil(pollInterval: 0.01) {
            harness.threadUtil.runMainActorExecutionsCount >= 2
        }

        harness.gist.resetState()
        await waitUntil(pollInterval: 0.01) {
            harness.threadUtil.runMainActorExecutionsCount >= 3
        }
        let requestsAfterReset = harness.queueNetwork.requestCallsCount

        try await Task.sleep(nanoseconds: 200000000)

        XCTAssertEqual(harness.queueNetwork.requestCallsCount, requestsAfterReset)
    }

    func test_fetchUserMessagesFromRemoteQueue_givenActiveTimer_expectGistCanDeallocateAndCleanUp() async throws {
        var harness: FetchHarness? = await makeFetchHarness(applicationState: .active, pollInterval: 0.05)
        var retainedGist = harness?.gist
        let isGistReleased = { [weak retainedGist] in retainedGist == nil }
        guard let threadUtil = harness?.threadUtil, let queueNetwork = harness?.queueNetwork else {
            XCTFail("Expected the fetch harness to provide its collaborators")
            return
        }

        harness?.gist.fetchUserMessagesFromRemoteQueue()
        await waitUntil {
            threadUtil.runMainActorExecutionsCount >= 1
        }

        let executionsBeforeDeinit = threadUtil.runMainActorExecutionsCount
        retainedGist = nil
        harness = nil

        await waitUntil {
            isGistReleased() && threadUtil.runMainActorExecutionsCount > executionsBeforeDeinit
        }
        let requestsAfterDeinit = queueNetwork.requestCallsCount

        try await Task.sleep(nanoseconds: 200000000)

        XCTAssertEqual(queueNetwork.requestCallsCount, requestsAfterDeinit)
    }

    var sampleFetchResponseBody: String {
        readSampleDataFile(subdirectory: "InAppUserQueue", fileName: "fetch_response.json")
    }

    // note: remove flakty test
//    func test_fetch_givenHTTPResponse200_expectSetLocalMessageStoreFromFetchResponse() async {
//        inAppMessageManager.dispatch(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
//        inAppMessageManager.dispatch(action: .setUserIdentifier(user: .random))
//
//        var state = await inAppMessageManager.state
//        XCTAssertTrue(state.messagesInQueue.isEmpty)
//
//        setupHttpResponse(code: 200, body: sampleFetchResponseBody.data)
//        gist.fetchUserMessagesFromRemoteQueue()
//
//        state = await inAppMessageManager.waitForState { state in
//            state.messagesInQueue.count == 2
//        }
//        XCTAssertEqual(state.messagesInQueue.count, 2)
//    }

    // note: remove flakty test
//    func test_fetch_givenMessageCacheSaved_given304AfterSdkInitialized_expectPopulateLocalMessageStoreFromCache() async {
//        inAppMessageManager.dispatch(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
//        inAppMessageManager.dispatch(action: .setUserIdentifier(user: .random))
//
//        var state = await inAppMessageManager.state
//        XCTAssertTrue(state.messagesInQueue.isEmpty)
//
//        setupHttpResponse(code: 200, body: sampleFetchResponseBody.data)
//        gist.fetchUserMessagesFromRemoteQueue()
//
//        state = await inAppMessageManager.waitForState { state in
//            state.messagesInQueue.count == 2
//        }
//
//        let localMessageStoreBefore304: Set<Message> = state.messagesInQueue
//        inAppMessageManager.dispatch(action: .clearMessageQueue)
//
//        state = await inAppMessageManager.waitForState { state in
//            state.messagesInQueue.isEmpty
//        }
//
//        setupHttpResponse(code: 304, body: "".data)
//        gist.fetchUserMessagesFromRemoteQueue()
//
//        state = await inAppMessageManager.waitForState { state in
//            state.messagesInQueue.count == 2
//        }
//
//        let localMessageStoreAfter304 = state.messagesInQueue
//
//        XCTAssertEqual(localMessageStoreBefore304.compactMap(\.queueId).sorted(), localMessageStoreAfter304.compactMap(\.queueId).sorted())
//    }

    // The SDK could receive a 304 and the SDK does not have a previous fetch response cached. Example use cases when this could happen:
    // 1. The user logs out of the SDK and logs in again  with same or different profile.
    // 2. Reinstalls the app and first fetch response is a 304
    func test_fetch_givenNoPreviousCacheSaved_given304AfterSdkInitialized_expectPopulateLocalMessageStoreFromCache() async {
        inAppMessageManager.dispatch(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        inAppMessageManager.dispatch(action: .setUserIdentifier(user: .random))

        let state = await inAppMessageManager.state
        XCTAssertTrue(state.messagesInQueue.isEmpty)

        setupHttpResponse(code: 304, body: "".data)
        gist.fetchUserMessagesFromRemoteQueue()

        XCTAssertTrue(state.messagesInQueue.isEmpty)
    }

    // MARK: - SSE Flag Tests

    func test_setSseEnabled_givenTrue_expectSseFlagSetToTrue() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, true)
    }

    func test_setSseEnabled_givenFalse_expectSseFlagSetToFalse() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: false))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)
    }

    func test_setSseEnabled_givenMultipleChanges_expectStateUpdated() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))
        var state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, true)

        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: false))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)

        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, true)
    }

    func test_resetState_expectSseFlagCleared() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))
        var state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, true)

        await inAppMessageManager.dispatchAsync(action: .resetState)
        state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)
    }

    // MARK: - Visual Inbox: enablement trigger + messages cache population

    /// A queue body carrying one `cio_inbox` visual-inbox message.
    private func visualInboxQueueBody() -> Data {
        let json = """
        {
          "inAppMessages": [],
          "inboxMessages": [
            {
              "queueId": "inbox-poll-1",
              "deliveryId": "d-1",
              "sentAt": "2026-01-01T00:00:00.000Z",
              "topics": ["cio_inbox"],
              "type": "card",
              "opened": false
            }
          ]
        }
        """
        return json.data(using: .utf8)!
    }

    /// Polls `condition` until it returns true or the timeout elapses (async-friendly).
    private func waitUntil(
        timeout: TimeInterval = 5.0,
        pollInterval: TimeInterval = 0.1,
        file: StaticString = #file,
        line: UInt = #line,
        _ condition: @escaping () async -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if await condition() { return }
            try? await Task.sleep(nanoseconds: UInt64(pollInterval * 1000000000))
        } while Date() < deadline
        XCTFail("Condition not met within \(timeout) seconds.", file: file, line: line)
    }

    func test_fetch_givenInboxEnabledHeaderAndInboxMessages_expectRepositoryLoadsVisible() async throws {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        let state = await inAppMessageManager.state

        // Wire a QueueManager whose visual-inbox repository uses a STUBBED inbox network client, so the
        // enablement-triggered templates/branding fetch resolves locally (no real HTTP).
        let networkStub = InboxNetworkClientStub()
        networkStub.handler = { endpoint, _ in
            endpoint == .getTemplates
                ? InboxNetworkClientStub.response(json: #"{ "welcome": [ { "version": 1 } ] }"#)
                : InboxNetworkClientStub.response(json: #"{ "theme": {}, "patterns": { "inbox": {} } }"#)
        }
        let sleeperStub = SleeperMock()
        sleeperStub.sleepClosure = { _ in }
        let repository = VisualInboxRepositoryImpl(
            networkClient: networkStub,
            inAppMessageManager: inAppMessageManager,
            keyValueStore: InMemorySharedKeyValueStorage(),
            sleeper: sleeperStub,
            dateUtil: diGraphShared.dateUtil,
            logger: diGraphShared.logger
        )
        let stubbedQueueManager = QueueManager(
            keyValueStore: diGraphShared.sharedKeyValueStorage,
            gistQueueNetwork: gistQueueNetworkMock,
            inAppMessageManager: inAppMessageManager,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            inboxMessageCache: diGraphShared.inboxMessageCacheManager,
            visualInboxRepository: repository,
            logger: diGraphShared.logger
        )

        let headers = [
            "x-gist-queue-polling-interval": "600",
            "x-cio-inbox-enabled": "true"
        ]
        setupHttpResponse(code: 200, body: visualInboxQueueBody(), headers: headers)

        stubbedQueueManager.fetchUserQueue(state: state) { _ in }

        // The enablement header flips the gate true and triggers enableAndLoad(); messages from the
        // poll populate the per-user cache. Expect the repository to settle on a visible inbox.
        await waitUntil { await repository.loadState == .visible(messageCount: 1) }
        let enabled = await repository.isInboxEnabled
        XCTAssertTrue(enabled)
        let selected = await repository.selectedMessages()
        XCTAssertEqual(selected.map(\.queueId), ["inbox-poll-1"])
    }

    func test_fetch_givenInboxEnabledThenDisabled_expectLoadStateBecomesHidden() async throws {
        // Regression: a poll that DISABLES the inbox (enabled true→false) must recompute loadState to
        // hidden so the overlay hides. The pipeline runs enableAndLoad() unconditionally; it self-gates
        // on the disabled flag and sets .hidden. (Previously an early return left loadState stale at
        // .visible after a disabling poll.)
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        let state = await inAppMessageManager.state

        let networkStub = InboxNetworkClientStub()
        networkStub.handler = { endpoint, _ in
            endpoint == .getTemplates
                ? InboxNetworkClientStub.response(json: #"{ "welcome": [ { "version": 1 } ] }"#)
                : InboxNetworkClientStub.response(json: #"{ "theme": {}, "patterns": { "inbox": {} } }"#)
        }
        let sleeperStub = SleeperMock()
        sleeperStub.sleepClosure = { _ in }
        let repository = VisualInboxRepositoryImpl(
            networkClient: networkStub,
            inAppMessageManager: inAppMessageManager,
            keyValueStore: InMemorySharedKeyValueStorage(),
            sleeper: sleeperStub,
            dateUtil: diGraphShared.dateUtil,
            logger: diGraphShared.logger
        )
        let stubbedQueueManager = QueueManager(
            keyValueStore: diGraphShared.sharedKeyValueStorage,
            gistQueueNetwork: gistQueueNetworkMock,
            inAppMessageManager: inAppMessageManager,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            inboxMessageCache: diGraphShared.inboxMessageCacheManager,
            visualInboxRepository: repository,
            logger: diGraphShared.logger
        )

        // 1) Poll with inbox ENABLED -> repository settles visible.
        setupHttpResponse(code: 200, body: visualInboxQueueBody(), headers: [
            "x-gist-queue-polling-interval": "600",
            "x-cio-inbox-enabled": "true"
        ])
        stubbedQueueManager.fetchUserQueue(state: state) { _ in }
        await waitUntil { await repository.loadState == .visible(messageCount: 1) }
        let enabledAfterFirst = await repository.isInboxEnabled
        XCTAssertTrue(enabledAfterFirst)

        // 2) Poll with inbox DISABLED -> loadState must flip to hidden (overlay hides).
        setupHttpResponse(code: 200, body: visualInboxQueueBody(), headers: [
            "x-gist-queue-polling-interval": "600",
            "x-cio-inbox-enabled": "false"
        ])
        stubbedQueueManager.fetchUserQueue(state: state) { _ in }

        await waitUntil { await repository.loadState == .hidden(reason: "inbox disabled") }
        let visible = await repository.isInboxVisible
        XCTAssertFalse(visible, "a disabling poll must hide the inbox, not leave it stale at visible")
        let enabledAfterSecond = await repository.isInboxEnabled
        XCTAssertFalse(enabledAfterSecond)
    }

    func test_fetch_givenInboxMessagesInPoll_expectMessagesReadLiveFromState() async throws {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        let state = await inAppMessageManager.state

        // Build a repository + queue manager wired to THIS test's in-app store so the visual inbox
        // reads the same state the poll dispatches into (no shared-singleton bleed across tests).
        let networkStub = InboxNetworkClientStub()
        networkStub.handler = { endpoint, _ in
            endpoint == .getTemplates
                ? InboxNetworkClientStub.response(json: #"{ "welcome": [ { "version": 1 } ] }"#)
                : InboxNetworkClientStub.response(json: #"{ "theme": {}, "patterns": { "inbox": {} } }"#)
        }
        let sleeperStub = SleeperMock()
        sleeperStub.sleepClosure = { _ in }
        let repository = VisualInboxRepositoryImpl(
            networkClient: networkStub,
            inAppMessageManager: inAppMessageManager,
            keyValueStore: InMemorySharedKeyValueStorage(),
            sleeper: sleeperStub,
            dateUtil: diGraphShared.dateUtil,
            logger: diGraphShared.logger
        )
        let stubbedQueueManager = QueueManager(
            keyValueStore: diGraphShared.sharedKeyValueStorage,
            gistQueueNetwork: gistQueueNetworkMock,
            inAppMessageManager: inAppMessageManager,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            inboxMessageCache: diGraphShared.inboxMessageCacheManager,
            visualInboxRepository: repository,
            logger: diGraphShared.logger
        )

        // A poll dispatches its inbox messages into the in-app store; the visual inbox reads them
        // live on selectedMessages() (no separate messages cache).
        setupHttpResponse(code: 200, body: visualInboxQueueBody(), headers: ["x-gist-queue-polling-interval": "600"])

        stubbedQueueManager.fetchUserQueue(state: state) { _ in }

        // The poll populates state, and the visual inbox selects the cio_inbox message from it.
        await waitUntil {
            let selected = await repository.selectedMessages()
            return selected.map(\.queueId) == ["inbox-poll-1"]
        }

        // Serve-stale for messages is the headless layer's job: a failed poll never re-dispatches
        // messages, so state (and therefore the selection) is retained. An explicit empty dispatch
        // is a genuine "no messages" signal and selectedMessages() reports empty.
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: []))
        let stateAfter = await inAppMessageManager.waitForState { $0.inboxMessages.isEmpty }
        XCTAssertTrue(stateAfter.inboxMessages.isEmpty)

        let afterEmpty = await repository.selectedMessages()
        XCTAssertEqual(afterEmpty.map(\.queueId), [], "messages are read live from state, so an empty state selects nothing")
    }

    // MARK: - SSE Header Detection Tests

    func test_fetch_givenSseHeaderTrue_expectSseFlagSetToTrue() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)

        let headers = [
            "x-gist-queue-polling-interval": "600",
            "x-cio-use-sse": "true"
        ]
        setupHttpResponse(code: 200, body: "[]".data, headers: headers)

        queueManager.fetchUserQueue(state: state) { _ in }

        state = await inAppMessageManager.waitForState { state in
            state.useSse == true
        }
        XCTAssertEqual(state.useSse, true)
    }

    func test_fetch_givenSseHeaderFalse_expectSseFlagSetToFalse() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)

        let headers = [
            "x-gist-queue-polling-interval": "600",
            "x-cio-use-sse": "false"
        ]
        setupHttpResponse(code: 200, body: "[]".data, headers: headers)

        queueManager.fetchUserQueue(state: state) { _ in }

        // Since it's already false, verify it remains false
        state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)
    }

    func test_fetch_givenNoSseHeader_expectSseFlagUnchanged() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)

        let headers = [
            "x-gist-queue-polling-interval": "600"
        ]
        setupHttpResponse(code: 200, body: "[]".data, headers: headers)

        queueManager.fetchUserQueue(state: state) { _ in }

        // Verify SSE flag remains unchanged
        state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)
    }

    func test_fetch_givenInvalidSseHeaderValue_expectSseFlagSetToFalse() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)

        let headers = [
            "x-gist-queue-polling-interval": "600",
            "x-cio-use-sse": "invalid"
        ]
        setupHttpResponse(code: 200, body: "[]".data, headers: headers)

        queueManager.fetchUserQueue(state: state) { _ in }

        // Since it's already false and "invalid" converts to false, verify it remains false
        state = await inAppMessageManager.state
        XCTAssertEqual(state.useSse, false)
    }

    func test_fetch_givenSseHeaderChangesFromTrueToFalse_expectSseFlagUpdated() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        var state = await inAppMessageManager.state

        // First fetch with SSE enabled
        var headers = [
            "x-gist-queue-polling-interval": "600",
            "x-cio-use-sse": "true"
        ]
        setupHttpResponse(code: 200, body: "[]".data, headers: headers)
        queueManager.fetchUserQueue(state: state) { _ in }

        state = await inAppMessageManager.waitForState { state in
            state.useSse == true
        }
        XCTAssertEqual(state.useSse, true)

        // Second fetch with SSE disabled
        headers = [
            "x-gist-queue-polling-interval": "600",
            "x-cio-use-sse": "false"
        ]
        setupHttpResponse(code: 200, body: "[]".data, headers: headers)
        queueManager.fetchUserQueue(state: state) { _ in }

        state = await inAppMessageManager.waitForState { state in
            state.useSse == false
        }
        XCTAssertEqual(state.useSse, false)
    }

    // MARK: - SSE Message Queue Processing After Dismissal Tests

    func test_dismissMessage_givenSseEnabled_expectNextMessageLoaded() async throws {
        // Setup: Initialize with SSE enabled and identified user
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "testUser"))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))

        // Add multiple messages to queue with different priorities
        let message1 = Message(priority: 1, queueId: "message1")
        let message2 = Message(priority: 2, queueId: "message2")
        let message3 = Message(priority: 3, queueId: "message3")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message1, message2, message3]))

        // Wait for the first message (highest priority) to be loaded
        var state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: message1))

        // Display and dismiss the first message
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message1))
        try await dispatchAndWait(.dismissMessage(message: message1))

        // Verify: With SSE enabled, the next message (message2) should be loaded automatically
        state = await inAppMessageManager.waitForState { state in
            if case .loading(let msg) = state.modalMessageState {
                return msg.queueId == "message2"
            }
            return false
        }

        if case .loading(let loadedMessage) = state.modalMessageState {
            XCTAssertEqual(loadedMessage.queueId, "message2", "With SSE enabled, next message should be loaded after dismissal")
        } else {
            XCTFail("Expected loading state with message2 after dismissing message1 with SSE enabled")
        }
    }

    func test_dismissMessage_givenSseDisabled_expectNoAutoLoadNextMessage() async throws {
        // Setup: Initialize WITHOUT SSE (polling mode)
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "testUser"))
        // SSE is disabled by default, but let's be explicit
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: false))

        // Add multiple messages to queue
        let message1 = Message(priority: 1, queueId: "message1")
        let message2 = Message(priority: 2, queueId: "message2")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message1, message2]))

        // Wait for the first message to be loaded
        var state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: message1))

        // Display and dismiss the first message
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message1))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message1))

        // Verify: With SSE disabled, the state should remain dismissed (no auto-load of next message)
        state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .dismissed(message: message1), "With SSE disabled, state should remain dismissed without auto-loading next message")
    }

    func test_dismissMessage_givenSseFlagTrueButAnonymousUser_expectNoAutoLoadNextMessage() async throws {
        // Setup: Initialize with SSE flag true but only anonymousId (no userId)
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setAnonymousIdentifier(anonymousId: "anonymous123"))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))

        var state = await inAppMessageManager.state
        // Verify shouldUseSse is false because user is not identified
        XCTAssertTrue(state.useSse, "SSE flag should be true")
        XCTAssertFalse(state.shouldUseSse, "shouldUseSse should be false for anonymous users")

        // Add multiple messages to queue
        let message1 = Message(priority: 1, queueId: "message1")
        let message2 = Message(priority: 2, queueId: "message2")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message1, message2]))

        // Wait for the first message to be loaded
        state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: message1))

        // Display and dismiss the first message
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message1))
        await inAppMessageManager.dispatchAsync(action: .dismissMessage(message: message1))

        // Verify: With anonymous user (shouldUseSse=false), the state should remain dismissed
        state = await inAppMessageManager.state
        XCTAssertEqual(state.modalMessageState, .dismissed(message: message1), "With anonymous user, state should remain dismissed without auto-loading next message")
    }

    func test_dismissMessage_givenSseEnabledAndMultipleMessages_expectMessagesProcessedInPriorityOrder() async throws {
        // Setup: Initialize with SSE enabled and identified user
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "testUser"))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))

        // Add messages with different priorities (lower number = higher priority)
        let message1 = Message(priority: 1, queueId: "highPriority")
        let message2 = Message(priority: 2, queueId: "mediumPriority")
        let message3 = Message(priority: 3, queueId: "lowPriority")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message3, message1, message2])) // Add in random order

        // First message (highest priority) should be loaded
        var state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: message1))

        // Display and dismiss first message
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message1))
        try await dispatchAndWait(.dismissMessage(message: message1))

        // Second message (medium priority) should be loaded
        state = await inAppMessageManager.waitForState { state in
            if case .loading(let msg) = state.modalMessageState {
                return msg.queueId == "mediumPriority"
            }
            return false
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: message2))

        // Display and dismiss second message
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message2))
        try await dispatchAndWait(.dismissMessage(message: message2))

        // Third message (low priority) should be loaded
        state = await inAppMessageManager.waitForState { state in
            if case .loading(let msg) = state.modalMessageState {
                return msg.queueId == "lowPriority"
            }
            return false
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: message3))
    }

    func test_dismissMessage_givenSseEnabledAndAlreadyShownMessage_expectMessageNotLoadedAgain() async throws {
        // Setup: Initialize with SSE enabled
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "testUser"))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))

        // Add two messages
        let message1 = Message(priority: 1, queueId: "message1")
        let message2 = Message(priority: 2, queueId: "message2")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [message1, message2]))

        // Wait for message1 to load, display it, and dismiss it
        var state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message1))
        try await dispatchAndWait(.dismissMessage(message: message1))

        // Wait for message2 to load, display it, and dismiss it
        state = await inAppMessageManager.waitForState { state in
            if case .loading(let msg) = state.modalMessageState {
                return msg.queueId == "message2"
            }
            return false
        }
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: message2))
        try await dispatchAndWait(.dismissMessage(message: message2))

        // Verify: Both messages should be in shownMessageQueueIds
        state = await inAppMessageManager.state
        XCTAssertTrue(state.shownMessageQueueIds.contains("message1"), "message1 should be marked as shown")
        XCTAssertTrue(state.shownMessageQueueIds.contains("message2"), "message2 should be marked as shown")

        // State should remain dismissed (no more messages to show)
        XCTAssertEqual(state.modalMessageState, .dismissed(message: message2))
    }

    func test_dismissMessage_givenSseEnabledWithPageRule_expectOnlyMatchingMessageLoaded() async throws {
        // Setup: Initialize with SSE enabled and set route
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "testUser"))
        await inAppMessageManager.dispatchAsync(action: .setSseEnabled(enabled: true))
        await inAppMessageManager.dispatchAsync(action: .setPageRoute(route: "home"))

        // Add messages: one without page rule, one matching route, one not matching
        let messageNoRule = Message(priority: 1, queueId: "noRule")
        let messageHomeRoute = Message(priority: 2, pageRule: "home", queueId: "homeRoute")
        let messageProfileRoute = Message(priority: 3, pageRule: "profile", queueId: "profileRoute")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [messageNoRule, messageHomeRoute, messageProfileRoute]))

        // First message (no page rule, highest priority) should be loaded
        var state = await inAppMessageManager.waitForState { state in
            state.modalMessageState.isLoading
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: messageNoRule))

        // Display and dismiss first message
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: messageNoRule))
        try await dispatchAndWait(.dismissMessage(message: messageNoRule))

        // Second message (matching home route) should be loaded
        state = await inAppMessageManager.waitForState { state in
            if case .loading(let msg) = state.modalMessageState {
                return msg.queueId == "homeRoute"
            }
            return false
        }
        XCTAssertEqual(state.modalMessageState, .loading(message: messageHomeRoute))

        // Display and dismiss second message
        await inAppMessageManager.dispatchAsync(action: .displayMessage(message: messageHomeRoute))
        try await dispatchAndWait(.dismissMessage(message: messageHomeRoute))

        // Verify: profileRoute message should NOT be loaded since route doesn't match
        state = await inAppMessageManager.state
        // The messageProfileRoute should not be loaded since current route is "home" not "profile"
        XCTAssertEqual(state.modalMessageState, .dismissed(message: messageHomeRoute), "Message with non-matching page rule should not be auto-loaded")
        XCTAssertFalse(state.shownMessageQueueIds.contains("profileRoute"), "profileRoute message should not have been shown")
    }

    // MARK: - Inbox Messages State Tests

    func test_inboxMessages_initialState_expectEmptyInboxMessages() async {
        let state = await inAppMessageManager.state
        XCTAssertTrue(state.inboxMessages.isEmpty)
    }

    func test_inboxMessages_processInboxMessages_expectStateUpdated() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message1 = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: 5,
            properties: [:]
        )
        let message2 = InboxMessage(
            queueId: "queue-2",
            deliveryId: "delivery-2",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: 5,
            properties: [:]
        )

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message1, message2]))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 2)
        XCTAssertTrue(state.inboxMessages.contains(message1))
        XCTAssertTrue(state.inboxMessages.contains(message2))
    }

    func test_inboxMessages_processInboxMessages_whenCalledTwice_expectReplacedNotAppended() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message1 = InboxMessage(queueId: "queue-1", deliveryId: "delivery-1", expiry: nil, sentAt: Date(), topics: [], type: "", opened: false, priority: 5, properties: [:])
        let message2 = InboxMessage(queueId: "queue-2", deliveryId: "delivery-2", expiry: nil, sentAt: Date(), topics: [], type: "", opened: false, priority: 5, properties: [:])
        let message3 = InboxMessage(queueId: "queue-3", deliveryId: "delivery-3", expiry: nil, sentAt: Date(), topics: [], type: "", opened: false, priority: 5, properties: [:])

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message1, message2]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 2)

        // Dispatch again with different messages
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message3]))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)
        XCTAssertTrue(state.inboxMessages.contains(message3))
        XCTAssertFalse(state.inboxMessages.contains(message1))
    }

    func test_inboxMessages_processInboxMessages_expectSetDeduplication() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message1 = InboxMessage(queueId: "queue-1", deliveryId: "delivery-1", expiry: nil, sentAt: Date(), topics: [], type: "", opened: false, priority: 5, properties: [:])
        let message2 = InboxMessage(queueId: "queue-1", deliveryId: "delivery-2", expiry: nil, sentAt: Date(), topics: [], type: "", opened: false, priority: 5, properties: [:])

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message1, message2]))

        let state = await inAppMessageManager.state
        // Middleware deduplicates by queueId - keeps first occurrence
        // message1 and message2 have same queueId, so only first is kept
        XCTAssertEqual(state.inboxMessages.count, 1)
        XCTAssertTrue(state.inboxMessages.contains(message1))
    }

    // MARK: - Inbox click metric: `.trackClicked` -> `TrackInAppMetricEvent` middleware mapping

    /// Builds a store manager wired to [eventBusHandler] so a test can inspect the metric events the
    /// inbox middleware posts. Mirrors the `setUp` wiring but with an injectable event bus.
    private func makeManager(eventBusHandler: EventBusHandler) -> InAppMessageManager {
        InAppMessageStoreManager(
            logger: diGraphShared.logger,
            threadUtil: diGraphShared.threadUtil,
            logManager: diGraphShared.logManager,
            gistDelegate: diGraphShared.gistDelegate,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            eventBusHandler: eventBusHandler
        )
    }

    private func inboxMessage(queueId: String, deliveryId: String?) -> InboxMessage {
        InboxMessage(queueId: queueId, deliveryId: deliveryId, expiry: nil, sentAt: Date(), topics: [], type: "", opened: false, priority: 5, properties: [:])
    }

    /// Dispatching `.trackClicked` for a message in state maps to a single clicked
    /// `TrackInAppMetricEvent` carrying the message's delivery id and BOTH actionName + actionValue.
    /// Covers the middleware mapping between the action dispatch and the posted metric event (the API
    /// dispatch and DataPipeline serialization are covered separately elsewhere).
    func test_trackClickedMiddleware_givenActionNameAndValue_expectClickedMetricWithBoth() async {
        let eventBus = EventBusHandlerMock()
        let manager = makeManager(eventBusHandler: eventBus)
        let message = inboxMessage(queueId: "queue-1", deliveryId: "delivery-1")

        await manager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))
        await manager.dispatchAsync(action: .processInboxMessages(messages: [message]))
        eventBus.resetMock() // ignore any events emitted while seeding state

        await manager.dispatchAsync(action: .inboxAction(action: .trackClicked(message: message, actionName: "view_details", actionValue: "https://example.com")))

        let metrics = eventBus.postEventReceivedInvocations.compactMap { $0 as? TrackInAppMetricEvent }
        XCTAssertEqual(metrics.count, 1, "Expected exactly one clicked metric event")
        let event = metrics.first
        XCTAssertEqual(event?.deliveryID, "delivery-1")
        XCTAssertEqual(event?.event, InAppMetric.clicked.rawValue)
        XCTAssertEqual(event?.params["actionName"], "view_details")
        XCTAssertEqual(event?.params["actionValue"], "https://example.com")
    }

    /// Empty actionName/actionValue are omitted from the metric params entirely (web parity — no
    /// `actionValue: ""`), while the clicked event + delivery id are still reported.
    func test_trackClickedMiddleware_givenEmptyActionNameAndValue_expectOmittedFromParams() async {
        let eventBus = EventBusHandlerMock()
        let manager = makeManager(eventBusHandler: eventBus)
        let message = inboxMessage(queueId: "queue-1", deliveryId: "delivery-1")

        await manager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))
        await manager.dispatchAsync(action: .processInboxMessages(messages: [message]))
        eventBus.resetMock()

        await manager.dispatchAsync(action: .inboxAction(action: .trackClicked(message: message, actionName: "", actionValue: "")))

        let metrics = eventBus.postEventReceivedInvocations.compactMap { $0 as? TrackInAppMetricEvent }
        XCTAssertEqual(metrics.count, 1)
        let event = metrics.first
        XCTAssertEqual(event?.deliveryID, "delivery-1")
        XCTAssertEqual(event?.event, InAppMetric.clicked.rawValue)
        XCTAssertTrue(event?.params.isEmpty ?? false, "Empty actionName/actionValue must be omitted from params")
    }

    func test_inboxMessages_whenMessagePropertyChanges_expectStateChangeDetected() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let sentAt = Date()
        let message1 = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: sentAt,
            topics: [],
            type: "",
            opened: false,
            priority: 5,
            properties: [:]
        )

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message1]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)
        let storedMessage = state.inboxMessages.first!
        XCTAssertEqual(storedMessage.opened, false)

        // Update the message with same queueId but different opened status
        let message2 = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: sentAt,
            topics: [],
            type: "",
            opened: true, // Changed from false to true
            priority: 5,
            properties: [:]
        )

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message2]))

        // State should be different because opened status changed
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)
        let updatedMessage = state.inboxMessages.first!
        XCTAssertEqual(updatedMessage.opened, true)
    }

    // MARK: - Inbox Action: Update Opened Tests

    func test_inboxAction_updateOpened_expectStateUpdated() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add message to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)
        XCTAssertEqual(state.inboxMessages.first?.opened, false)

        // Mark as opened
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .updateOpened(message: message, opened: true)))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)
        XCTAssertEqual(state.inboxMessages.first?.opened, true)
    }

    func test_inboxAction_updateOpened_expectMessageIdentityPreserved() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: Date(timeIntervalSince1970: 5000),
            sentAt: Date(timeIntervalSince1970: 1000),
            topics: ["promo", "sales"],
            type: "email",
            opened: false,
            priority: 10,
            properties: ["custom": "value"]
        )

        // Add message to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message]))

        // Mark as opened
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .updateOpened(message: message, opened: true)))

        let state = await inAppMessageManager.state
        let updatedMessage = state.inboxMessages.first!

        // Verify only opened changed, all other fields preserved
        XCTAssertEqual(updatedMessage.queueId, message.queueId)
        XCTAssertEqual(updatedMessage.deliveryId, message.deliveryId)
        XCTAssertEqual(updatedMessage.expiry, message.expiry)
        XCTAssertEqual(updatedMessage.sentAt, message.sentAt)
        XCTAssertEqual(updatedMessage.topics, message.topics)
        XCTAssertEqual(updatedMessage.type, message.type)
        XCTAssertEqual(updatedMessage.priority, message.priority)
        XCTAssertTrue(updatedMessage.opened) // Only this changed
    }

    func test_inboxAction_updateOpened_whenMessageNotInState_expectNoChange() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let existingMessage = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        let nonExistentMessage = InboxMessage(
            queueId: "queue-999",
            deliveryId: "delivery-999",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add only existingMessage to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [existingMessage]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)

        // Try to update a message that doesn't exist in state
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .updateOpened(message: nonExistentMessage, opened: true)))

        state = await inAppMessageManager.state
        // State should remain unchanged
        XCTAssertEqual(state.inboxMessages.count, 1)
        XCTAssertEqual(state.inboxMessages.first?.queueId, "queue-1")
        XCTAssertEqual(state.inboxMessages.first?.opened, false)
    }

    func test_inboxAction_updateOpened_toggleOpenedMultipleTimes_expectCorrectState() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add message to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.first?.opened, false)

        // Mark as opened
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .updateOpened(message: message, opened: true)))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.first?.opened, true)

        // Mark as unopened
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .updateOpened(message: message, opened: false)))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.first?.opened, false)

        // Mark as opened again
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .updateOpened(message: message, opened: true)))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.first?.opened, true)
    }

    func test_inboxAction_updateOpened_multipleMessages_expectOnlyTargetUpdated() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message1 = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(timeIntervalSince1970: 1000),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        let message2 = InboxMessage(
            queueId: "queue-2",
            deliveryId: "delivery-2",
            expiry: nil,
            sentAt: Date(timeIntervalSince1970: 2000),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        let message3 = InboxMessage(
            queueId: "queue-3",
            deliveryId: "delivery-3",
            expiry: nil,
            sentAt: Date(timeIntervalSince1970: 3000),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add all messages to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message1, message2, message3]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 3)

        // Mark only message2 as opened
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .updateOpened(message: message2, opened: true)))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 3)

        let messages = state.inboxMessages.sorted { $0.queueId < $1.queueId }
        XCTAssertEqual(messages[0].queueId, "queue-1")
        XCTAssertFalse(messages[0].opened) // Unchanged
        XCTAssertEqual(messages[1].queueId, "queue-2")
        XCTAssertTrue(messages[1].opened) // Updated
        XCTAssertEqual(messages[2].queueId, "queue-3")
        XCTAssertFalse(messages[2].opened) // Unchanged
    }

    // MARK: - InboxAction.deleteMessage tests

    func test_inboxAction_deleteMessage_expectMessageRemovedFromState() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add message to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)
        XCTAssertTrue(state.inboxMessages.contains { $0.queueId == "queue-1" })

        // Delete the message
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: message)))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 0)
        XCTAssertFalse(state.inboxMessages.contains { $0.queueId == "queue-1" })
    }

    func test_inboxAction_deleteMessage_whenMessageNotInState_expectNoChange() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let existingMessage = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        let nonExistentMessage = InboxMessage(
            queueId: "queue-999",
            deliveryId: "delivery-999",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add only existingMessage to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [existingMessage]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)

        // Try to delete non-existent message
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: nonExistentMessage)))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 1)
        XCTAssertTrue(state.inboxMessages.contains { $0.queueId == "queue-1" })
    }

    func test_inboxAction_deleteMessage_multipleMessages_expectOnlyTargetDeleted() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message1 = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(timeIntervalSince1970: 1000),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        let message2 = InboxMessage(
            queueId: "queue-2",
            deliveryId: "delivery-2",
            expiry: nil,
            sentAt: Date(timeIntervalSince1970: 2000),
            topics: [],
            type: "",
            opened: true,
            priority: nil,
            properties: [:]
        )

        let message3 = InboxMessage(
            queueId: "queue-3",
            deliveryId: "delivery-3",
            expiry: nil,
            sentAt: Date(timeIntervalSince1970: 3000),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add all messages to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message1, message2, message3]))

        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 3)

        // Delete only message2
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: message2)))

        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.count, 2)

        let messages = state.inboxMessages.sorted { $0.queueId < $1.queueId }
        XCTAssertEqual(messages[0].queueId, "queue-1")
        XCTAssertEqual(messages[1].queueId, "queue-3")

        // Verify message2 is deleted
        XCTAssertFalse(state.inboxMessages.contains { $0.queueId == "queue-2" })
    }

    // MARK: - InboxAction.trackClicked tests

    func test_inboxAction_trackClicked_withActionName_expectNoStateChange() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add message to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message]))

        var state = await inAppMessageManager.state
        let initialState = state

        // Track clicked
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .trackClicked(message: message, actionName: "view_details", actionValue: nil)))

        state = await inAppMessageManager.state
        // State should remain unchanged
        XCTAssertEqual(state.inboxMessages.count, initialState.inboxMessages.count)
        XCTAssertEqual(state.inboxMessages, initialState.inboxMessages)
    }

    func test_inboxAction_trackClicked_withoutActionName_expectNoStateChange() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let message = InboxMessage(
            queueId: "queue-1",
            deliveryId: "delivery-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Add message to state
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [message]))

        var state = await inAppMessageManager.state
        let initialState = state

        // Track clicked without actionName
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .trackClicked(message: message, actionName: nil, actionValue: nil)))

        state = await inAppMessageManager.state
        // State should remain unchanged
        XCTAssertEqual(state.inboxMessages.count, initialState.inboxMessages.count)
        XCTAssertEqual(state.inboxMessages, initialState.inboxMessages)
    }

    func test_inboxAction_trackClicked_whenMessageNotInState_expectNoChange() async {
        // Set user ID first to bypass auth middleware
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: "test-user"))

        let nonExistentMessage = InboxMessage(
            queueId: "queue-999",
            deliveryId: "delivery-999",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        let state = await inAppMessageManager.state
        XCTAssertTrue(state.inboxMessages.isEmpty)

        // Try to track click for non-existent message
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .trackClicked(message: nonExistentMessage, actionName: "test", actionValue: nil)))

        // State should remain empty
        let finalState = await inAppMessageManager.state
        XCTAssertTrue(finalState.inboxMessages.isEmpty)
    }

    // MARK: - Inbox dismiss-resurrection (tombstone) tests

    private func makeInboxMessage(queueId: String, sentAt: Date = Date()) -> InboxMessage {
        InboxMessage(
            queueId: queueId,
            deliveryId: "delivery-\(queueId)",
            expiry: nil,
            sentAt: sentAt,
            topics: [],
            type: "welcome",
            opened: false,
            priority: nil,
            properties: [:]
        )
    }

    // MARK: - SSE deliveries from a previous identity's stream

    // `dispatch` runs each action in its own task, so user-a's inbox event can land after user-b identified.
    func test_processInboxMessages_givenStreamOfPreviousUser_expectDropped() async {
        let userAStream = await identify("user-a")
        let userBStream = await identify("user-b")

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "a-1")], streamKey: userAStream))
        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages, [])

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "b-1")], streamKey: userBStream))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["b-1"])
    }

    // An empty list would otherwise clear the current user's inbox.
    func test_processInboxMessages_givenEmptyListFromStreamOfPreviousUser_expectInboxKept() async {
        let userAStream = await identify("user-a")
        _ = await identify("user-b")
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "b-1")]))

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [], streamKey: userAStream))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["b-1"])
    }

    // The same user signing back in starts a new identity generation, so the old stream's events are stale too.
    func test_processInboxMessages_givenStreamOpenedBeforeSameUserLoggedBackIn_expectDropped() async {
        let firstSession = await identify("user-a")
        _ = await identify("user-a")

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "a-1")], streamKey: firstSession))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages, [])
    }

    // Dropped before the queue processor, which would otherwise load user-a's message for user-b.
    func test_processMessageQueue_givenStreamOfPreviousUser_expectDroppedBeforeLoading() async {
        let userAStream = await identify("user-a")
        _ = await identify("user-b")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [Message(queueId: "a-1")], streamKey: userAStream))

        let state = await inAppMessageManager.state
        XCTAssertTrue(state.messagesInQueue.isEmpty)
        XCTAssertEqual(state.modalMessageState, .initial)
    }

    func test_processMessageQueue_givenStreamOfCurrentUser_expectQueued() async {
        let userAStream = await identify("user-a")

        await inAppMessageManager.dispatchAsync(action: .processMessageQueue(messages: [Message(queueId: "a-1")], streamKey: userAStream))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.messagesInQueue.map(\.queueId), ["a-1"])
    }

    /// Resets the store and identifies `userId`, as a user switch does; returns the key an SSE stream opened now carries.
    /// Initializes only once: `initialize` starts a fresh state, which would undo the reset's new identity generation.
    private func identify(_ userId: String) async -> QueueFetchKey? {
        if await inAppMessageManager.state.siteId.isEmpty {
            await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        }
        await inAppMessageManager.dispatchAsync(action: .resetState)
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: userId))
        let state = await inAppMessageManager.state
        return QueueFetchKey(state: state)
    }

    func test_deleteThenReprocess_givenServerStillReturnsDeletedMessage_expectMessageStaysGone() async throws {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")

        // Seed the inbox with both messages.
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [keep, doomed]))
        var state = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }
        XCTAssertEqual(Set(state.inboxMessages.map(\.queueId)), ["keep-1", "doomed-1"])

        // User deletes one message: it's removed from the list AND tombstoned.
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: doomed)))
        state = await inAppMessageManager.waitForState { $0.inboxMessages.map(\.queueId) == ["keep-1"] }
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"), "deleted id should be tombstoned")

        // A stale poll (eventual consistency) still returns the deleted message.
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [keep, doomed]))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"], "tombstoned message must not resurrect")
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"), "tombstone retained while server still returns the id")
    }

    func test_deleteThenReprocess_givenServerNoLongerReturnsDeletedMessage_expectTombstonePruned() async throws {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [keep, doomed]))
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }

        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: doomed)))
        var state = await inAppMessageManager.waitForState { $0.deletedInboxMessageIds.contains("doomed-1") }
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"))

        // The server has caught up: the next poll no longer contains the deleted id.
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [keep]))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
        XCTAssertFalse(state.deletedInboxMessageIds.contains("doomed-1"), "tombstone pruned once server stops returning the id")
    }

    func test_deleteThenEmptyPoll_givenTransientEmptyResponse_expectTombstoneRetained() async throws {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        let doomed = makeInboxMessage(queueId: "doomed-1")
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [doomed]))
        _ = await inAppMessageManager.waitForState { $0.inboxMessages.map(\.queueId) == ["doomed-1"] }

        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: doomed)))
        var state = await inAppMessageManager.waitForState { $0.deletedInboxMessageIds.contains("doomed-1") }
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"))

        // An empty/transient poll is NOT authoritative — it must not prune the tombstone, otherwise a
        // later poll re-echoing the id would resurrect the dismissed message.
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: []))
        state = await inAppMessageManager.state
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"), "empty poll must retain tombstones")
    }

    func test_resetState_expectInboxTombstonesCleared() async throws {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))

        let doomed = makeInboxMessage(queueId: "doomed-1")
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [doomed]))
        _ = await inAppMessageManager.waitForState { $0.inboxMessages.map(\.queueId) == ["doomed-1"] }

        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: doomed)))
        var state = await inAppMessageManager.waitForState { $0.deletedInboxMessageIds.contains("doomed-1") }
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"))

        await inAppMessageManager.dispatchAsync(action: .resetState)
        state = await inAppMessageManager.state
        XCTAssertTrue(state.deletedInboxMessageIds.isEmpty, "resetState clears inbox tombstones")
    }

    // MARK: - Failed inbox delete retry

    private func seedInboxAndDelete(_ messages: [InboxMessage], deleting doomed: InboxMessage) async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: messages))
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: doomed)))
    }

    private func inboxDeleteCompletions(queueId: String) -> [(Result<GistNetworkResponse, Error>) -> Void] {
        gistQueueNetworkMock.requestReceivedInvocations.compactMap { invocation in
            guard case .logUserMessageView(let requestQueueId)? = invocation.request as? LogEndpoint, requestQueueId == queueId else { return nil }
            return invocation.completionHandler
        }
    }

    // What a successful queue fetch dispatches: the poll's inbox messages, then the retry from Gist.
    private func queueFetchSucceeds(returning messages: [InboxMessage]) async {
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: messages))
        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
    }

    private func failInboxDelete(_ index: Int, queueId: String = "doomed-1") {
        inboxDeleteCompletions(queueId: queueId)[index](.failure(GistNetworkError.serverError))
    }

    private func acceptInboxDelete(_ index: Int, queueId: String = "doomed-1") {
        let response = HTTPURLResponse(url: URL(string: "https://test.com")!, statusCode: 204, httpVersion: nil, headerFields: nil)!
        inboxDeleteCompletions(queueId: queueId)[index](.success((Data(), response)))
    }

    func test_markInboxMessageDeleted_given204Response_expectSuccess() {
        var result: Result<Void, Error>?
        diGraphShared.logManager.markInboxMessageDeleted(state: InAppMessageState(userId: .random), queueId: "doomed-1") { result = $0 }

        acceptInboxDelete(0)

        guard case .success? = result else { return XCTFail("Expected success, got \(String(describing: result))") }
    }

    func test_deleteMessage_givenServerRejectsDelete_expectMessageStaysHidden() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)

        failInboxDelete(0)

        let state = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
        XCTAssertFalse(state.deletedInboxMessageIds.contains("doomed-1"))
        XCTAssertEqual(state.failedInboxDeletes["doomed-1"], FailedInboxDelete(message: doomed, retries: 0))
    }

    func test_retryFailedInboxDeletes_givenLaterFetchSucceeds_expectDeleteSentAgain() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }

        await queueFetchSucceeds(returning: [keep, doomed])
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)

        // A retry still in flight is not sent again by the next fetch
        await queueFetchSucceeds(returning: [keep, doomed])
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)

        acceptInboxDelete(1)
        await queueFetchSucceeds(returning: [keep, doomed])
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)

        await queueFetchSucceeds(returning: [keep])

        let state = await inAppMessageManager.state
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
        XCTAssertTrue(state.failedInboxDeletes.isEmpty)
    }

    func test_retryFailedInboxDeletes_givenThreeRetriesFail_expectMessageRestored() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"]?.retries == 0 }

        for retry in 1 ... 2 {
            await queueFetchSucceeds(returning: [keep, doomed])
            failInboxDelete(retry)
            let state = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"]?.retries == retry }
            XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
        }
        await queueFetchSucceeds(returning: [keep, doomed])
        failInboxDelete(3)

        let state = await inAppMessageManager.waitForState { $0.inboxMessages.contains { $0.queueId == "doomed-1" } }
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 4)
        XCTAssertEqual(Set(state.inboxMessages.map(\.queueId)), ["keep-1", "doomed-1"])
        XCTAssertFalse(state.deletedInboxMessageIds.contains("doomed-1"))
        XCTAssertTrue(state.failedInboxDeletes.isEmpty)

        await queueFetchSucceeds(returning: [keep, doomed])
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 4)
    }

    func test_recordFailedInboxDelete_givenTombstoneClearedByReset_expectNotRecordedOrRetried() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }
        await queueFetchSucceeds(returning: [keep, doomed])
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)

        await inAppMessageManager.dispatchAsync(action: .resetState)
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        // Dispatched by hand: the real failure callback dispatches from an unawaited Task
        await inAppMessageManager.dispatchAsync(action: .recordFailedInboxDelete(failedDelete: FailedInboxDelete(message: doomed, retries: 1)))
        let stateAfterLateFailure = await inAppMessageManager.state
        XCTAssertTrue(stateAfterLateFailure.failedInboxDeletes.isEmpty)

        await queueFetchSucceeds(returning: [keep])

        let state = await inAppMessageManager.state
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
    }

    func test_restoreInboxMessage_givenTombstoneClearedByReset_expectMessageNotRestored() async {
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }

        await inAppMessageManager.dispatchAsync(action: .resetState)
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await inAppMessageManager.dispatchAsync(action: .restoreInboxMessage(message: doomed))

        let state = await inAppMessageManager.state
        XCTAssertTrue(state.inboxMessages.isEmpty, "a restore after reset must not leak the previous user's message")
    }

    func test_retryFailedInboxDeletes_givenLaterFetchIsEmpty_expectNoRetryAndNoRestore() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }

        await queueFetchSucceeds(returning: [])
        let stateAfterEmptyFetch = await inAppMessageManager.state
        XCTAssertTrue(stateAfterEmptyFetch.failedInboxDeletes.isEmpty)

        await queueFetchSucceeds(returning: [keep, doomed])

        let state = await inAppMessageManager.state
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 1)
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
        XCTAssertTrue(state.failedInboxDeletes.isEmpty)
    }

    func test_recordFailedInboxDelete_givenEmptyListAfterRetrySent_expectNotRecordedOrRetried() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }

        // The retry can reach the store before the fetch's empty inbox list
        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: []))
        await inAppMessageManager.dispatchAsync(action: .recordFailedInboxDelete(failedDelete: FailedInboxDelete(message: doomed, retries: 1)))
        let stateAfterLateFailure = await inAppMessageManager.state
        XCTAssertTrue(stateAfterLateFailure.failedInboxDeletes.isEmpty)

        await queueFetchSucceeds(returning: [keep, doomed])

        let state = await inAppMessageManager.state
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
    }

    func test_restoreInboxMessage_givenEmptyListWhileThirdRetryInFlight_expectMessageNotRestored() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"]?.retries == 0 }
        for retry in 1 ... 2 {
            await queueFetchSucceeds(returning: [keep, doomed])
            failInboxDelete(retry)
            _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"]?.retries == retry }
        }
        await queueFetchSucceeds(returning: [keep, doomed])
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 4)

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: []))
        await inAppMessageManager.dispatchAsync(action: .restoreInboxMessage(message: doomed))

        let state = await inAppMessageManager.state
        XCTAssertTrue(state.inboxMessages.isEmpty, "the server reported an empty inbox, so a late restore must not bring the message back")
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"))
        XCTAssertTrue(state.failedInboxDeletes.isEmpty)
    }

    func test_retryFailedInboxDeletes_givenLaterFetchNoLongerListsMessage_expectNoRetry() async {
        let keep = makeInboxMessage(queueId: "keep-1")
        let doomed = makeInboxMessage(queueId: "doomed-1")
        await seedInboxAndDelete([keep, doomed], deleting: doomed)
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }

        await queueFetchSucceeds(returning: [keep])

        let state = await inAppMessageManager.state
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 1)
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
        XCTAssertTrue(state.failedInboxDeletes.isEmpty)
    }

    // MARK: - Failed inbox delete through the cached queue body

    // Its own network mock, so a fetch the store-subscribed Gist starts is never answered
    private let cachedQueueNetwork = GistQueueNetworkMock()
    private lazy var cachingQueueManager = QueueManager(
        keyValueStore: diGraphShared.sharedKeyValueStorage,
        gistQueueNetwork: cachedQueueNetwork,
        inAppMessageManager: inAppMessageManager,
        anonymousMessageManager: diGraphShared.anonymousMessageManager,
        inboxMessageCache: diGraphShared.inboxMessageCacheManager,
        visualInboxRepository: diGraphShared.visualInboxRepository,
        logger: diGraphShared.logger
    )

    private func inboxListJson(_ queueIds: [String]) -> String {
        let messages = queueIds.enumerated().map { index, queueId in
            #"{"queueId":"\#(queueId)","deliveryId":"d-\#(queueId)","sentAt":"2026-01-0\#(index + 1)T00:00:00.000Z","topics":["cio_inbox"],"type":"card","opened":false}"#
        }
        return "[\(messages.joined(separator: ","))]"
    }

    private func inboxQueueBody(_ queueIds: [String]) -> Data {
        #"{"inAppMessages":[],"inboxMessages":\#(inboxListJson(queueIds))}"#.data(using: .utf8)!
    }

    /// Queue ids in the cached body's inbox list, the list a 304 replays.
    private func cachedInboxQueueIds() async -> [String]? {
        let state = await inAppMessageManager.state
        let cachedBody = QueueFetchKey(state: state).flatMap { cachingQueueManager.cachedResponse(for: $0.cacheOwner) }
        let cachedInbox = cachedBody.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }?["inboxMessages"] as? [[String: Any]]
        return cachedInbox?.compactMap { $0["queueId"] as? String }
    }

    private func fetchQueue(statusCode: Int, queueIds: [String] = []) async {
        let body = statusCode == 304 ? Data() : inboxQueueBody(queueIds)
        cachedQueueNetwork.requestClosure = { _, _, completionHandler in
            let response = HTTPURLResponse(url: URL(string: "https://test.com")!, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
            completionHandler(.success((body, response)))
        }
        let state = await inAppMessageManager.state
        let fetcher = cachingQueueManager
        await withCheckedContinuation { continuation in
            fetcher.fetchUserQueue(state: state) { _ in continuation.resume() }
        }
    }

    // The delete of doomed-1 fails, then a new message makes the server send a 200 that later 304s replay
    private func failDeleteThenCacheNewMessage() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: makeInboxMessage(queueId: "doomed-1"))))
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }

        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1", "fresh-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "fresh-1"] }
    }

    // A 304 replay applies the cached opened status, which marks when it has reached the store
    private func fetchNotModified() async -> InAppMessageState {
        diGraphShared.inboxMessageCacheManager.saveOpenedStatus(queueId: "keep-1", opened: true)
        await fetchQueue(statusCode: 304)
        return await inAppMessageManager.waitForState { $0.inboxMessages.contains { $0.queueId == "keep-1" && $0.opened } }
    }

    func test_retryFailedInboxDeletes_givenNewMessageThenNotModified_expectRetryKeptAndMessageHidden() async {
        await failDeleteThenCacheNewMessage()
        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        failInboxDelete(1)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"]?.retries == 1 }

        let stateAfterReplay = await fetchNotModified()
        XCTAssertEqual(stateAfterReplay.failedInboxDeletes["doomed-1"]?.retries, 1)
        XCTAssertEqual(Set(stateAfterReplay.inboxMessages.map(\.queueId)), ["keep-1", "fresh-1"])

        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 3)

        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1", "fresh-1"])
        let state = await inAppMessageManager.waitForState { $0.inboxMessages.contains { $0.queueId == "keep-1" && !$0.opened } }
        XCTAssertEqual(Set(state.inboxMessages.map(\.queueId)), ["keep-1", "fresh-1"])
    }

    func test_retryFailedInboxDeletes_givenOkCachedWhileFirstDeleteInFlightThenNotModified_expectRetryKeptAndMessageHidden() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: makeInboxMessage(queueId: "doomed-1"))))

        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1", "fresh-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "fresh-1"] }
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }

        let stateAfterReplay = await fetchNotModified()
        XCTAssertNotNil(stateAfterReplay.failedInboxDeletes["doomed-1"])
        XCTAssertEqual(Set(stateAfterReplay.inboxMessages.map(\.queueId)), ["keep-1", "fresh-1"])

        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)
    }

    func test_retryFailedInboxDeletes_givenSseListCachedWhileFirstDeleteInFlightThenNotModified_expectRetryKeptAndMessageHidden() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: makeInboxMessage(queueId: "doomed-1"))))

        let state = await inAppMessageManager.state
        let sseIds = ["keep-1", "doomed-1", "fresh-1"]
        cachingQueueManager.cacheSseMessages(.inbox, messagesJson: inboxListJson(sseIds), streamKey: QueueFetchKey(state: state), currentState: state)
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: sseIds.map { makeInboxMessage(queueId: $0) }, streamKey: QueueFetchKey(state: state)))
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }
        let cachedIds = await cachedInboxQueueIds()
        XCTAssertEqual(cachedIds, sseIds)

        let stateAfterReplay = await fetchNotModified()
        XCTAssertNotNil(stateAfterReplay.failedInboxDeletes["doomed-1"])
        XCTAssertEqual(Set(stateAfterReplay.inboxMessages.map(\.queueId)), ["keep-1", "fresh-1"])

        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        XCTAssertEqual(inboxDeleteCompletions(queueId: "doomed-1").count, 2)
    }

    func test_restoreInboxMessage_givenOkCachedWhileFirstDeleteInFlightThenNotModified_expectRestoredMessageStaysListed() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: makeInboxMessage(queueId: "doomed-1"))))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1", "fresh-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "fresh-1"] }
        failInboxDelete(0)
        _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"] != nil }
        for retry in 1 ... 2 {
            await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
            failInboxDelete(retry)
            _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"]?.retries == retry }
        }
        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        failInboxDelete(3)
        _ = await inAppMessageManager.waitForState { $0.inboxMessages.contains { $0.queueId == "doomed-1" } }

        let state = await fetchNotModified()
        XCTAssertEqual(Set(state.inboxMessages.map(\.queueId)), ["keep-1", "doomed-1", "fresh-1"])
    }

    func test_deleteMessage_givenOkCachedWhileDeleteInFlight_expectCachedBodyDropsMessageOnceAccepted() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: makeInboxMessage(queueId: "doomed-1"))))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        var cachedIds = await cachedInboxQueueIds()
        XCTAssertEqual(cachedIds, ["keep-1", "doomed-1"])

        acceptInboxDelete(0)
        cachedIds = await cachedInboxQueueIds()
        XCTAssertEqual(cachedIds, ["keep-1"])

        // The server can still list it for a while
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1", "fresh-1"])
        cachedIds = await cachedInboxQueueIds()
        XCTAssertEqual(cachedIds, ["keep-1", "fresh-1"])
    }

    func test_deleteMessage_givenAcceptedThenNotModifiedThenServerStillListsIt_expectMessageStaysDeleted() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        _ = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "doomed-1"] }
        await inAppMessageManager.dispatchAsync(action: .inboxAction(action: .deleteMessage(message: makeInboxMessage(queueId: "doomed-1"))))
        acceptInboxDelete(0)

        let stateAfterReplay = await fetchNotModified()
        XCTAssertTrue(stateAfterReplay.deletedInboxMessageIds.contains("doomed-1"))

        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1"])
        let state = await inAppMessageManager.waitForState { $0.inboxMessages.contains { $0.queueId == "keep-1" && !$0.opened } }
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["keep-1"])
    }

    func test_restoreInboxMessage_givenNewMessageThenNotModified_expectRestoredMessageStaysListed() async {
        await failDeleteThenCacheNewMessage()
        for retry in 1 ... 2 {
            await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
            failInboxDelete(retry)
            _ = await inAppMessageManager.waitForState { $0.failedInboxDeletes["doomed-1"]?.retries == retry }
        }
        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        failInboxDelete(3)
        _ = await inAppMessageManager.waitForState { $0.inboxMessages.contains { $0.queueId == "doomed-1" } }

        let state = await fetchNotModified()
        XCTAssertEqual(Set(state.inboxMessages.map(\.queueId)), ["keep-1", "doomed-1", "fresh-1"])
    }

    func test_retryFailedInboxDeletes_givenRetrySucceedsThenRelaunch_expectMessageStaysDeleted() async {
        await failDeleteThenCacheNewMessage()
        await inAppMessageManager.dispatchAsync(action: .retryFailedInboxDeletes)
        acceptInboxDelete(1)
        _ = await inAppMessageManager.waitForState { $0.deletedInboxMessageIds.contains("doomed-1") }

        await fetchQueue(statusCode: 200, queueIds: ["keep-1", "doomed-1", "fresh-1", "later-1"])
        let state = await inAppMessageManager.waitForState { Set($0.inboxMessages.map(\.queueId)) == ["keep-1", "fresh-1", "later-1"] }
        XCTAssertTrue(state.deletedInboxMessageIds.contains("doomed-1"))
        XCTAssertNil(state.failedInboxDeletes["doomed-1"])
        let cachedBody = QueueFetchKey(state: state).flatMap { cachingQueueManager.cachedResponse(for: $0.cacheOwner) }
        let cachedInbox = cachedBody.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }?["inboxMessages"] as? [[String: Any]]
        XCTAssertEqual(cachedInbox?.compactMap { $0["queueId"] as? String }, ["keep-1", "fresh-1", "later-1"])

        // Relaunch: a new store for the same user, with only the persisted queue body
        inAppMessageManager = InAppMessageStoreManager(
            logger: diGraphShared.logger,
            threadUtil: diGraphShared.threadUtil,
            logManager: diGraphShared.logManager,
            gistDelegate: diGraphShared.gistDelegate,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            eventBusHandler: diGraphShared.eventBusHandler
        )
        cachingQueueManager = QueueManager(
            keyValueStore: diGraphShared.sharedKeyValueStorage,
            gistQueueNetwork: cachedQueueNetwork,
            inAppMessageManager: inAppMessageManager,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            inboxMessageCache: diGraphShared.inboxMessageCacheManager,
            visualInboxRepository: diGraphShared.visualInboxRepository,
            logger: diGraphShared.logger
        )
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: state.userId!))

        let stateAfterRelaunch = await fetchNotModified()
        XCTAssertEqual(Set(stateAfterRelaunch.inboxMessages.map(\.queueId)), ["keep-1", "fresh-1", "later-1"])
    }

    // MARK: - SSE inbox snapshot vs. queue responses

    func test_processInboxMessages_givenResponseRequestedBeforeSseSnapshot_expectSseInboxKept() async {
        let requestedAt = await requestThenReceiveSseInbox()

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "poll-1")], expectedSseRevision: requestedAt))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["sse-1"])
    }

    // A 204 publishes an empty inbox.
    func test_processInboxMessages_givenNoContentRequestedBeforeSseSnapshot_expectSseInboxKept() async {
        let requestedAt = await requestThenReceiveSseInbox()

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [], expectedSseRevision: requestedAt))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["sse-1"])
    }

    func test_processInboxMessages_givenResponseRequestedAfterSseSnapshot_expectResponseApplied() async {
        _ = await requestThenReceiveSseInbox()
        let requestedAt = await inAppMessageManager.state.sseInboxRevision

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "poll-1")], expectedSseRevision: requestedAt))
        var state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["poll-1"])

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [], expectedSseRevision: requestedAt))
        state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages, [])
    }

    // user-a's late snapshot must not advance the revision, or user-b's own queue response would be dropped as older.
    func test_processInboxMessages_givenSnapshotFromStreamOfPreviousUser_expectNextResponseApplied() async {
        let userAStream = await identify("user-a")
        _ = await identify("user-b")
        let requestedAt = await inAppMessageManager.state.sseInboxRevision

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "a-1")], streamKey: userAStream))
        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "b-1")], expectedSseRevision: requestedAt))

        let state = await inAppMessageManager.state
        XCTAssertEqual(state.sseInboxRevision, requestedAt)
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["b-1"])
    }

    // The person opened `sse-1` after SSE delivered it, while a 304 was in flight. The 304 replays the SSE list SSE
    // wrote to the cache, with that opened status on top, so it must replace the raw SSE list in memory.
    func test_fetchUserQueue_givenSseInboxWhileNotModifiedInFlight_expectReplayWithOpenedStatusApplied() async {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        let state = await inAppMessageManager.state
        setupHttpResponse(code: 200, body: visualInboxQueueBody())
        queueManager.fetchUserQueue(state: state) { _ in }
        _ = await inAppMessageManager.waitForState { $0.inboxMessages.map(\.queueId) == ["inbox-poll-1"] }

        // Hold the 304 until SSE has delivered, so the order doesn't depend on scheduling.
        let pendingResponse = Synchronized<((Result<(Data, HTTPURLResponse), Error>) -> Void)?>(nil)
        gistQueueNetworkMock.requestClosure = { _, _, completion in pendingResponse.wrappedValue = completion }
        queueManager.fetchUserQueue(state: state) { _ in }
        await waitUntil { pendingResponse.wrappedValue != nil }

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "sse-1")]))
        let sseInboxJson = #"[{"queueId":"sse-1","sentAt":"2026-11-25T07:07:31.000Z","topics":["cio_inbox"],"opened":false}]"#
        queueManager.cacheSseMessages(.inbox, messagesJson: sseInboxJson, streamKey: QueueFetchKey(state: state), currentState: await inAppMessageManager.state)
        diGraphShared.inboxMessageCacheManager.saveOpenedStatus(queueId: "sse-1", opened: true)

        let notModified = HTTPURLResponse(url: URL(string: "https://test.com")!, statusCode: 304, httpVersion: nil, headerFields: nil)!
        pendingResponse.wrappedValue?(.success((Data(), notModified)))

        let applied = await inAppMessageManager.waitForState { $0.inboxMessages.first?.opened == true }
        XCTAssertEqual(applied.inboxMessages.map(\.queueId), ["sse-1"])
    }

    /// Starts a queue request (returns the inbox revision it carries), then SSE delivers inbox message `sse-1`.
    private func requestThenReceiveSseInbox() async -> Int {
        await inAppMessageManager.dispatchAsync(action: .initialize(siteId: .random, dataCenter: .random, environment: .production))
        await inAppMessageManager.dispatchAsync(action: .setUserIdentifier(user: .random))
        let requestedAt = await inAppMessageManager.state.sseInboxRevision

        await inAppMessageManager.dispatchAsync(action: .processInboxMessages(messages: [makeInboxMessage(queueId: "sse-1")]))
        let state = await inAppMessageManager.state
        XCTAssertEqual(state.inboxMessages.map(\.queueId), ["sse-1"])
        XCTAssertNotEqual(state.sseInboxRevision, requestedAt)
        return requestedAt
    }
}

extension InAppMessageManager {
    func waitForState(
        timeout: TimeInterval = 5.0,
        pollInterval: TimeInterval = 0.2,
        comparator: @escaping (InAppMessageState) -> Bool,
        file: StaticString = #file,
        line: UInt = #line
    ) async -> InAppMessageState {
        let timeoutDate = Date().addingTimeInterval(timeout)

        var lastKnownState: InAppMessageState
        repeat {
            lastKnownState = await state
            // Check if the condition is met
            if comparator(lastKnownState) {
                return lastKnownState
            }

            // Sleep for pollInterval before checking again
            try? await Task.sleep(nanoseconds: UInt64(pollInterval * 1000000000))
        } while Date() < timeoutDate

        XCTFail("Condition not met within \(timeout) seconds.", file: file, line: line)
        return lastKnownState
    }
}
