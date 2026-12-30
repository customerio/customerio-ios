@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import XCTest

class MessageDisplayTests: IntegrationTest {
    private let engine = EngineWebInstanceMock()
    private let listener = InAppEventListenerMock()
    private let lifecycle = SseLifecycleManagerMock()
    private var manager: InAppMessageManager { diGraphShared.inAppMessageManager }

    override func initializeSDKComponents() -> MessagingInAppInstance? {
        nil // Each test chooses the launch configuration.
    }

    override func setUp() {
        super.setUp()
        engine.underlyingView = UIView()
        let app = ApplicationStateProviderMock()
        app.underlyingApplicationState = .background
        diGraphShared.override(value: app, forType: ApplicationStateProvider.self)
        diGraphShared.override(value: lifecycle, forType: SseLifecycleManager.self)
        diGraphShared.override(value: PushPermissionSystemFake(), forType: PushPermissionSystem.self)
        diGraphShared.override(value: CioThreadUtil(), forType: ThreadUtil.self)
        diGraphShared.override(value: EngineWebProviderStub(engineWebMock: engine), forType: EngineWebProvider.self)
    }

    private func start(_ config: MessagingInAppConfigOptions? = nil, afterInitialize: () -> Void = {}) async {
        MessagingInApp.initialize(withConfig: config ?? messagingInAppConfigOptions)
        afterInitialize()
        MessagingInApp.shared.setEventListener(listener)
        _ = await manager.waitForState { $0.siteId == self.testSiteId }
        await manager.dispatchAsync(action: .setUserIdentifier(user: .random))
        addTeardownBlock { [manager] in
            await manager.dispatchAsync(action: .resetState)
        }
    }

    func test_foregroundFetch_whenStartingPaused_thenOnlyInlineAndInboxAreAvailable() async throws {
        let config = try XCTUnwrap(MessagingInAppConfigBuilder.build(from: [
            "inApp": ["siteId": testSiteId, "messageDisplayPaused": true]
        ]))
        let started = expectation(description: "Foreground fetch registered")
        lifecycle.startClosure = { _ in started.fulfill() }
        await start(config)
        await fulfillment(of: [started], timeout: 3)
        setupHttpResponse(code: 200, body: Data("""
        {
          "inAppMessages": [
            {"queueId":"popup","messageId":"one","priority":1},
            {"queueId":"inline","messageId":"two","priority":2,"properties":{"gist":{"elementId":"banner"}}}
          ],
          "inboxMessages": [
            {"queueId":"inbox","deliveryId":"three","sentAt":"2026-01-01T00:00:00.000Z","topics":[],"type":"card","opened":false}
          ]
        }
        """.utf8))
        let fetch = try XCTUnwrap(lifecycle.startReceivedArguments)
        fetch(await manager.state, true)
        let state = await manager.waitForState { !$0.messagesInQueue.isEmpty && !$0.inboxMessages.isEmpty }
        XCTAssertEqual(state.modalMessageState, .initial)
        let inbox = await MessagingInApp.shared.inbox.getMessages(topic: nil)
        XCTAssertEqual(inbox.map(\.queueId), ["inbox"])
        let inline = try XCTUnwrap(state.embeddedMessagesState.getMessage(forElementId: "banner")?.message)
        await manager.dispatchAsync(action: .displayMessage(message: inline))
        let displayed = await manager.state
        XCTAssertEqual(displayed.shownMessageQueueIds, ["inline"])
        XCTAssertEqual(displayed.messagesInQueue.map(\.queueId), ["popup"])
    }

    func test_resume_afterSignOutAndScreenChange_usesCurrentQueueRouteAndPriority() async {
        await start { MessagingInApp.shared.pauseMessageDisplay() }
        await manager.dispatchAsync(action: .resetState)
        MessagingInApp.initialize(withConfig: messagingInAppConfigOptions)
        await manager.dispatchAsync(action: .setUserIdentifier(user: .random))
        let home = Message(priority: 1, pageRule: "^home$")
        let offers = Message(priority: 2, pageRule: "^offers$")
        await manager.dispatchAsync(action: .processMessageQueue(messages: [Message(priority: 3), offers, home]))
        await manager.dispatchAsync(action: .setPageRoute(route: "offers"))
        let paused = await manager.state
        XCTAssertEqual(paused.modalMessageState, .initial)
        XCTAssertEqual(paused.currentRoute, "offers")

        MessagingInApp.shared.resumeMessageDisplay()
        let resumed = await manager.waitForState { $0.modalMessageState.isLoading }
        XCTAssertEqual(resumed.modalMessageState, .loading(message: offers))
        await manager.dispatchAsync(action: .displayMessage(message: offers))
        MessagingInApp.shared.pauseMessageDisplay()
        await manager.dispatchAsync(action: .setPageRoute(route: "home"))
        let closed = await manager.state
        XCTAssertEqual(closed.modalMessageState, .dismissed(message: offers))
        XCTAssertEqual(listener.messageDismissedCallsCount, 1)
    }

    func test_pause_whileLoading_cleansUpSilentlyAndKeepsPopupEligible() async throws {
        await start()
        let popup = Message(messageId: "broadcast", queueId: "popup", properties: [
            "gist": ["broadcast": ["frequency": ["count": 1, "delay": 0]]]
        ])
        let anonymous = diGraphShared.anonymousMessageManager
        anonymous.updateMessagesLocalStore(messages: [popup])
        let cleaned = expectation(description: "Loading web view removed")
        engine.cleanEngineWebClosure = { cleaned.fulfill() }
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        let loading = await manager.state
        XCTAssertEqual(loading.modalMessageState, .loading(message: popup))

        MessagingInApp.shared.pauseMessageDisplay()
        await fulfillment(of: [cleaned], timeout: 3)
        engine.cleanEngineWebClosure = nil
        await manager.dispatchAsync(action: .displayMessage(message: popup))
        await manager.dispatchAsync(action: .dismissMessage(message: popup, shouldLog: false, viaCloseAction: false))
        await manager.dispatchAsync(action: .engineAction(action: .messageLoadingFailed(message: popup, error: InAppMessageError(reason: .timeout))))
        let held = await manager.state
        XCTAssertEqual(held.modalMessageState, .initial)
        XCTAssertEqual(held.messagesInQueue, [popup])
        XCTAssertFalse(listener.messageShownCalled)
        XCTAssertFalse(listener.messageDismissedCalled)
        XCTAssertFalse(listener.errorWithMessageAndErrorCalled)
        XCTAssertFalse(gistQueueNetworkMock.requestCalled)
        XCTAssertEqual(anonymous.getEligibleMessages().map(\.queueId), ["popup"])

        MessagingInApp.shared.resumeMessageDisplay()
        let resumed = await manager.waitForState { $0.modalMessageState.isLoading }
        let retry = try XCTUnwrap(resumed.modalMessageState.message)
        XCTAssertEqual(retry.queueId, "popup")
        await manager.dispatchAsync(action: .displayMessage(message: popup))
        let pending = await manager.state
        XCTAssertEqual(pending.modalMessageState, .loading(message: retry))
        XCTAssertFalse(listener.messageShownCalled)
        XCTAssertFalse(gistQueueNetworkMock.requestCalled)
        XCTAssertEqual(anonymous.getEligibleMessages().map(\.queueId), ["popup"])

        await manager.dispatchAsync(action: .displayMessage(message: retry))
        let shown = await manager.state
        XCTAssertEqual(shown.shownMessageQueueIds, ["popup"])
        XCTAssertEqual(listener.messageShownCallsCount, 1)
    }

    private func pauseLoadingPopup() async {
        MessagingInApp.shared.pauseMessageDisplay()
        _ = await manager.waitForState { $0.modalMessageState == .initial }
    }

    func test_resume_afterScreenChange_lateDismissalLeavesNewPopupLoading() async {
        await start()
        let home = Message(pageRule: "^home$")
        let offers = Message(pageRule: "^offers$")
        await manager.dispatchAsync(action: .setPageRoute(route: "home"))
        await manager.dispatchAsync(action: .processMessageQueue(messages: [home, offers]))
        await pauseLoadingPopup()
        await manager.dispatchAsync(action: .setPageRoute(route: "offers"))
        MessagingInApp.shared.resumeMessageDisplay()
        _ = await manager.waitForState { $0.modalMessageState == .loading(message: offers) }

        await manager.dispatchAsync(action: .dismissMessage(message: home))
        let state = await manager.state
        XCTAssertEqual(state.modalMessageState, .loading(message: offers))
        XCTAssertFalse(listener.messageDismissedCalled)
    }

    func test_resume_whenRouteReplaysQueueCapturedBeforePause_loadsFreshInstance() async throws {
        await start()
        let popup = Message.random
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        let loading = await manager.state
        await pauseLoadingPopup()

        // Route matching reads the queue before forwarding the action that can cancel the load.
        await manager.dispatchAsync(action: .processMessageQueue(messages: Array(loading.messagesInQueue)))
        MessagingInApp.shared.resumeMessageDisplay()
        let resumed = await manager.waitForState { $0.modalMessageState.isLoading }
        let retry = try XCTUnwrap(resumed.modalMessageState.message)
        await manager.dispatchAsync(action: .displayMessage(message: retry))
        XCTAssertNotEqual(retry.instanceId, popup.instanceId)
        XCTAssertEqual(listener.messageShownCallsCount, 1)
    }

    func test_resume_afterTwoPauses_ignoresFailureFromFirstLoad() async {
        await start()
        let popup = Message.random
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        for _ in 0 ..< 2 {
            await pauseLoadingPopup()
            MessagingInApp.shared.resumeMessageDisplay()
            _ = await manager.waitForState { $0.modalMessageState.isLoading }
        }

        await manager.dispatchAsync(action: .engineAction(action: .messageLoadingFailed(message: popup, error: InAppMessageError(reason: .timeout))))
        let state = await manager.state
        XCTAssertEqual(state.modalMessageState, .loading(message: popup))
        XCTAssertFalse(listener.errorWithMessageAndErrorCalled)
    }

    func test_resume_whenFirstLoadIsLetGoInTheBackgroundLate_leavesRetryLoading() async {
        await start()
        let popup = Message.random
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        await pauseLoadingPopup()
        MessagingInApp.shared.resumeMessageDisplay()
        _ = await manager.waitForState { $0.modalMessageState.isLoading }

        await manager.dispatchAsync(action: .cancelLoadingMessage(message: popup))
        let state = await manager.state
        XCTAssertTrue(state.modalMessageState.isLoading)
    }

    func test_loadLetGoInTheBackground_whenItFailsLater_reportsNoError() async {
        await start()
        let popup = Message.random
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        await manager.dispatchAsync(action: .cancelLoadingMessage(message: popup))

        await manager.dispatchAsync(action: .engineAction(action: .messageLoadingFailed(message: popup, error: InAppMessageError(reason: .webViewCrashed))))
        let state = await manager.state
        XCTAssertEqual(state.modalMessageState, .initial)
        XCTAssertFalse(listener.errorWithMessageAndErrorCalled)
    }

    func test_lateDisplayOfADismissedLoad_whenTheSamePopupLoadsAgain_isIgnoredAlsoWhilePausing() async {
        await start()
        let popup = Message(queueId: "popup")
        let retry = Message(queueId: "popup")
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        await manager.dispatchAsync(action: .dismissMessage(message: popup, shouldLog: false, viaCloseAction: false))
        await manager.dispatchAsync(action: .processMessageQueue(messages: [retry]))

        await manager.dispatchAsync(action: .displayMessage(message: popup))
        let loading = await manager.state
        XCTAssertTrue(loading.modalMessageState.isLoading)

        // The late display reaches the store before the pause does.
        MessagingInAppImplementation.messageDisplayPaused.wrappedValue = true
        await manager.dispatchAsync(action: .displayMessage(message: popup))
        let paused = await manager.state
        XCTAssertEqual(paused.modalMessageState, .initial)
        XCTAssertFalse(listener.messageShownCalled)
    }

    func test_resume_whenCancelledManagerSubscribesDuringRetry_cleansUpOldEngine() async {
        await start()
        let popup = Message.random
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        let loading = await manager.state
        await pauseLoadingPopup()
        MessagingInApp.shared.resumeMessageDisplay()
        _ = await manager.waitForState { $0.modalMessageState.isLoading }

        let cleaned = expectation(description: "Late manager released its engine")
        let lateEngine = EngineWebInstanceMock()
        await MainActor.run {
            lateEngine.underlyingView = UIView()
            lateEngine.cleanEngineWebClosure = { cleaned.fulfill() }
            diGraphShared.override(value: EngineWebProviderStub(engineWebMock: lateEngine), forType: EngineWebProvider.self)
            ModalMessageManager(state: loading, message: popup).showMessage()
        }
        await fulfillment(of: [cleaned], timeout: 3)
        lateEngine.cleanEngineWebClosure = nil
        XCTAssertFalse(listener.messageDismissedCalled)
    }

    func test_pauseAndResume_backToBack_lastCallWins() async {
        await start()
        let popup = Message.random
        await manager.dispatchAsync(action: .processMessageQueue(messages: [popup]))
        DispatchQueue.concurrentPerform(iterations: 50) { _ in
            MessagingInApp.shared.pauseMessageDisplay()
            MessagingInApp.shared.resumeMessageDisplay()
        }
        let resumed = await manager.waitForState { $0.modalMessageState.isLoading }
        XCTAssertEqual(resumed.modalMessageState, .loading(message: popup))

        await pauseLoadingPopup()
        MessagingInApp.shared.resumeMessageDisplay()
        MessagingInApp.shared.pauseMessageDisplay()
        await manager.dispatchAsync(action: .setPageRoute(route: "offers"))
        let paused = await manager.state
        XCTAssertEqual(paused.modalMessageState, .initial)
    }

    func test_pause_whileDisplayed_allowsDismissalAndHoldsNextSsePopup() async {
        await start()
        let first = Message.random
        await manager.dispatchAsync(action: .setSseEnabled(enabled: true))
        await manager.dispatchAsync(action: .processMessageQueue(messages: [first]))
        await manager.dispatchAsync(action: .displayMessage(message: first))
        MessagingInApp.shared.pauseMessageDisplay()
        let next = Message.random
        let key = QueueFetchKey(state: await manager.state)
        await manager.dispatchAsync(action: .processMessageQueue(messages: [next], streamKey: key))
        let open = await manager.state
        XCTAssertEqual(open.modalMessageState, .displayed(message: first))

        MessagingInApp.shared.dismissMessage()
        let closed = await manager.waitForState { $0.modalMessageState == .dismissed(message: first) }
        XCTAssertEqual(closed.messagesInQueue, [next])
    }
}
