@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import XCTest

/// Inline messages share the tap path of modal messages, so their reserved actions reach the router too.
class InlineMessageManagerReservedActionTests: UnitTest {
    private let inAppMessageManagerMock = InAppMessageManagerMock()
    private let deepLinkUtilMock = DeepLinkUtilMock()
    private let gistProviderMock = GistProviderMock()
    private let host = InlineHostSpy()
    private var performer: ReservedActionPerformerSpy!
    private var manager: InlineMessageManager!
    private var steps: [String] = []

    override func setUpDependencies() {
        super.setUpDependencies()
        mockCollection.add(mocks: [inAppMessageManagerMock, deepLinkUtilMock, gistProviderMock])
        stubInAppMessageManager()
        diGraphShared.override(value: inAppMessageManagerMock, forType: InAppMessageManager.self)
        // The real provider starts background work that would outlive the mocks
        diGraphShared.override(value: gistProviderMock, forType: GistProvider.self)
    }

    // The base class uses the mock while it sets up, and may reset it afterwards
    private func stubInAppMessageManager() {
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.subscribeReturnValue = Task {}
        inAppMessageManagerMock.unsubscribeReturnValue = Task {}
        inAppMessageManagerMock.underlyingState = InAppMessageState()
    }

    override func setUp() {
        super.setUp()
        stubInAppMessageManager()
        steps = []
        performer = ReservedActionPerformerSpy()
        performer.onPrepare = { [weak self] _ in self?.steps.append("prepared") }
        host.onAction = { [weak self] in self?.steps.append("host") }
        let message = Message(messageId: "message-1", queueId: "queue-1", properties: ["gist": ["elementId": "banner"]])
        manager = InlineMessageManager(state: InAppMessageState(), message: message)
        manager.deeplinkUtil = deepLinkUtilMock
        manager.inlineMessageDelegate = host
        // Reading the view is what makes the manager the view's delegate, as the inline view does
        _ = manager.inlineMessageView
        manager.reservedActionRouter = ReservedActionRouter(performer: performer, logger: log) { [weak self] _ in self?.steps.append("dismissed") }
    }

    override func tearDown() {
        manager = nil
        super.tearDown()
    }

    func test_tap_givenReservedLink_expectHostToldThenActionRunThenDismissed() {
        manager.tap(name: "Save", action: "gist://loadPage?url=customerio://first-action", system: false)

        XCTAssertEqual(performer.performed, [.firstAction])
        XCTAssertEqual(steps, ["prepared", "host", "dismissed"])
        XCTAssertFalse(deepLinkUtilMock.handleDeepLinkCalled)
    }

    func test_tap_givenHostHandledTheTap_expectReservedActionStillRun() {
        host.handlesAction = true

        manager.tap(name: "Save", action: "customerio://first-action", system: false)

        XCTAssertEqual(performer.performed, [.firstAction])
    }

    func test_tap_givenHostDidNotHandleTheTap_expectReservedActionRunOnce() {
        host.handlesAction = false

        manager.tap(name: "Save", action: "customerio://first-action", system: false)

        XCTAssertEqual(performer.performed, [.firstAction])
    }

    func test_tap_givenRepeatReservedTap_expectHostToldOnce() {
        manager.tap(name: "Save", action: "customerio://first-action", system: false)
        manager.tap(name: "Save", action: "customerio://first-action", system: false)

        XCTAssertEqual(performer.performed.count, 1)
        XCTAssertEqual(steps.filter { $0 == "host" }.count, 1)
    }
}

final class InlineHostSpy: InlineMessageManagerDelegate {
    var handlesAction = true
    var onAction: () -> Void = {}

    func sizeChanged(width: CGFloat, height: CGFloat) {}
    func onCloseAction() {}
    func willChangeMessage(newTemplateId: String) {}
    func onInlineButtonAction(message: Message, currentRoute: String, action: String, name: String) -> Bool {
        onAction()
        return handlesAction
    }
}
