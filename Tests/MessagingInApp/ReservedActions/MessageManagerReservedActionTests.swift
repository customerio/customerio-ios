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
    private let loggerMock = LoggerMock()
    private var performer: ReservedActionPerformerSpy!
    private var manager: ModalMessageManager!

    override func setUpDependencies() {
        super.setUpDependencies()
        mockCollection.add(mocks: [inAppMessageManagerMock, deepLinkUtilMock, loggerMock])
        diGraphShared.override(value: loggerMock, forType: Logger.self)
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.subscribeReturnValue = Task {}
        inAppMessageManagerMock.underlyingState = InAppMessageState()
        diGraphShared.override(value: inAppMessageManagerMock, forType: InAppMessageManager.self)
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
        let action = "gist://loadPage?url=customerio://request-push-permission?source=secret-value"

        manager.tap(name: "customerio://request-push-permission?source=secret-value", action: action, system: false)

        let logged = loggerMock.infoReceivedInvocations.map(\.message) + loggerMock.debugReceivedInvocations.map(\.message)
        XCTAssertTrue(logged.contains { $0.contains("Action triggered: reserved requestPushPermission") }, "\(logged)")
        XCTAssertFalse(logged.contains { $0.contains("secret-value") }, "\(logged)")
    }

    func test_tap_givenReservedDeepLink_expectRunInSdkNotPassedToHost() {
        manager.tap(name: "Allow", action: "customerio://request-push-permission", system: true)

        XCTAssertEqual(performer.performed, [.requestPushPermission])
        XCTAssertFalse(deepLinkUtilMock.handleDeepLinkCalled)
        XCTAssertEqual(tapDispatches.count, 1, "the tap is recorded once, like a normal button tap")
        XCTAssertEqual(dismissDispatches.count, 1)
    }

    func test_tap_givenReservedCustomAction_expectRun() {
        manager.tap(name: "Settings", action: "customerio://open-notification-settings", system: false)

        XCTAssertEqual(performer.performed, [.openNotificationSettings])
        XCTAssertEqual(tapDispatches.count, 1)
    }

    func test_tap_givenLoadPageWrappedReservedLink_expectRun() {
        manager.tap(name: "", action: "gist://loadPage?url=customerio://request-push-permission", system: false)

        XCTAssertEqual(performer.performed, [.requestPushPermission])
        XCTAssertEqual(tapDispatches.count, 1)
        XCTAssertEqual(dismissDispatches.count, 1)
    }

    func test_tap_givenRepeatReservedTap_expectIgnored() {
        manager.tap(name: "Allow", action: "customerio://request-push-permission", system: true)
        manager.tap(name: "Allow", action: "customerio://request-push-permission", system: true)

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
