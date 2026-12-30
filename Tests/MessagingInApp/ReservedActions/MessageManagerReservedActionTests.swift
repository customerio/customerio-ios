@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioInternalCommonMocks
@testable import CioMessagingInAppMocks
import SharedTests
import XCTest

/// The tap hub (`BaseMessageManager.tap`) hands reserved actions to the router before any other handling.
class MessageManagerReservedActionTests: UnitTest {
    private let inAppMessageManagerMock = InAppMessageManagerMock()
    private let deepLinkUtilMock = DeepLinkUtilMock()
    private let gistProviderMock = GistProviderMock()
    private let loggerMock = LoggerMock()
    private var performer: ReservedActionPerformerSpy!
    private var manager: ModalMessageManager!

    override func setUpDependencies() {
        super.setUpDependencies()
        mockCollection.add(mocks: [inAppMessageManagerMock, deepLinkUtilMock, gistProviderMock, loggerMock])
        diGraphShared.override(value: loggerMock, forType: Logger.self)
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.subscribeReturnValue = Task {}
        inAppMessageManagerMock.underlyingState = InAppMessageState()
        diGraphShared.override(value: inAppMessageManagerMock, forType: InAppMessageManager.self)
        // The real provider starts background work that would outlive the mocks
        diGraphShared.override(value: gistProviderMock, forType: GistProvider.self)
    }

    override func setUp() {
        super.setUp()
        performer = ReservedActionPerformerSpy()
        manager = ModalMessageManager(state: InAppMessageState(), message: Message(messageId: "message-1", queueId: "queue-1"))
        manager.deeplinkUtil = deepLinkUtilMock
        let inAppMessageManager = inAppMessageManagerMock
        manager.reservedActionRouter = ReservedActionRouter(performer: performer, logger: log) { message in
            inAppMessageManager.dispatch(action: .dismissMessage(message: message, shouldLog: false))
        }
        inAppMessageManagerMock.resetMock()
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.subscribeReturnValue = Task {}
        inAppMessageManagerMock.underlyingState = InAppMessageState()
    }

    override func tearDown() {
        manager = nil
        super.tearDown()
    }

    func test_tap_givenReservedActionWithValues_expectNoValueOrLinkInLogs() {
        let action = "gist://loadPage?url=customerio://first-action?source=secret-value"

        manager.tap(name: "customerio://first-action?source=secret-value", action: action, system: false)

        let logged = loggerMock.infoReceivedInvocations.map(\.message) + loggerMock.debugReceivedInvocations.map(\.message)
        XCTAssertTrue(logged.contains { $0.contains("Action triggered: reserved first-action") }, "\(logged)")
        XCTAssertFalse(logged.contains { $0.contains("secret-value") }, "\(logged)")
    }

    // The message store logs every action it receives.
    func test_tapActionDescription_expectReservedLinkWithoutValuesAndOtherLinksInFull() {
        let message = Message(messageId: "message-1", queueId: "queue-1")
        let link = "customerio://first-action?name=plan%26value=secret-value"

        let reserved = "\(InAppMessageAction.engineAction(action: .tap(message: message, route: "route", name: link, action: "gist://loadPage?url=\(link)")))"
        let other = "\(InAppMessageAction.engineAction(action: .tap(message: message, route: "route", name: "Shop", action: "https://example.com")))"

        XCTAssertTrue(reserved.contains("first-action(plan)"), reserved)
        XCTAssertFalse(reserved.contains("secret-value"), reserved)
        XCTAssertTrue(other.contains("https://example.com"), other)
    }

    func test_tap_givenReservedDeepLink_expectRunInSdkNotPassedToHost() {
        manager.tap(name: "Allow", action: "customerio://first-action", system: true)

        XCTAssertEqual(performer.performed, [.firstAction])
        XCTAssertFalse(deepLinkUtilMock.handleDeepLinkCalled)
        XCTAssertEqual(tapDispatches.count, 1, "the tap is recorded once, like a normal button tap")
        XCTAssertEqual(dismissDispatches.count, 1)
    }

    func test_tap_givenReservedCustomAction_expectRun() {
        manager.tap(name: "Settings", action: "customerio://second-action", system: false)

        XCTAssertEqual(performer.performed, [.secondAction])
        XCTAssertEqual(tapDispatches.count, 1)
    }

    func test_tap_givenLoadPageWrappedReservedLink_expectRun() {
        manager.tap(name: "", action: "gist://loadPage?url=customerio://first-action", system: false)

        XCTAssertEqual(performer.performed, [.firstAction])
        XCTAssertEqual(tapDispatches.count, 1)
        XCTAssertEqual(dismissDispatches.count, 1)
    }

    func test_tap_givenRepeatReservedTap_expectIgnored() {
        manager.tap(name: "Allow", action: "customerio://first-action", system: true)
        manager.tap(name: "Allow", action: "customerio://first-action", system: true)

        XCTAssertEqual(performer.performed.count, 1)
        XCTAssertEqual(tapDispatches.count, 1)
        XCTAssertEqual(dismissDispatches.count, 1)
    }

    func test_tap_givenHostDeepLink_expectUnchangedHandling() {
        manager.tap(name: "Open", action: "myapp://home", system: true)

        XCTAssertTrue(performer.performed.isEmpty)
        XCTAssertEqual(deepLinkUtilMock.handleDeepLinkCallsCount, 1)
        XCTAssertEqual(tapDispatches.count, 1)
        XCTAssertEqual(dismissDispatches.count, 1)
    }

    func test_tap_givenUnknownCustomerioUrl_expectHandledAsBefore() {
        manager.tap(name: "Open", action: "customerio://not-reserved", system: true)

        XCTAssertTrue(performer.performed.isEmpty)
        XCTAssertEqual(deepLinkUtilMock.handleDeepLinkCallsCount, 1)
    }

    private var tapDispatches: [InAppMessageAction] {
        inAppMessageManagerMock.dispatchReceivedInvocations.map(\.action).filter {
            if case .engineAction(.tap) = $0 { return true }
            return false
        }
    }

    private var dismissDispatches: [InAppMessageAction] {
        inAppMessageManagerMock.dispatchReceivedInvocations.map(\.action).filter {
            if case .dismissMessage = $0 { return true }
            return false
        }
    }
}
