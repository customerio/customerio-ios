@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInAppMocks
@testable import CioMessagingInApp
import SharedTests
import XCTest

class GistDelegateImplTests: UnitTest {
    var gistDelegate: GistDelegateImpl!
    var mockLogger: LoggerMock!
    var mockEventBusHandler: EventBusHandlerMock!
    var mockEventListener: InAppEventListenerMock!
    var mockThreadUtil: ThreadUtilStub!

    override func setUp() {
        super.setUp()

        mockLogger = LoggerMock()
        mockEventBusHandler = EventBusHandlerMock()
        mockEventListener = InAppEventListenerMock()
        mockThreadUtil = ThreadUtilStub()

        mockCollection.add(mocks: [mockLogger, mockEventBusHandler, mockEventListener])

        // Override the ThreadUtil in the DIGraphShared
        let originalThreadUtil = diGraphShared.threadUtil
        diGraphShared.override(value: mockThreadUtil, forType: ThreadUtil.self)

        gistDelegate = GistDelegateImpl(logger: mockLogger, eventBusHandler: mockEventBusHandler)
        gistDelegate.setEventListener(mockEventListener)

        // Reset the original ThreadUtil after creating the gistDelegate
        diGraphShared.override(value: originalThreadUtil, forType: ThreadUtil.self)
    }

    override func tearDown() {
        mockLogger = nil
        mockEventBusHandler = nil
        mockEventListener = nil
        mockThreadUtil = nil
        gistDelegate = nil

        super.tearDown()
    }

    func testSetEventListener() {
        let newMockEventListener = InAppEventListenerMock()

        gistDelegate.setEventListener(newMockEventListener)

        // Create a test message to verify the event listener is properly set
        let message = Message(messageId: "test-message-id")
        gistDelegate.messageShown(message: message)

        XCTAssertFalse(mockEventListener.messageShownCalled, "Old event listener should not be called")
        XCTAssertTrue(newMockEventListener.messageShownCalled, "New event listener should be called")
    }

    func testMessageShown() {
        let message = Message(messageId: "test-message-id", campaignId: "test-delivery-id")

        gistDelegate.messageShown(message: message)

        XCTAssertTrue(mockEventBusHandler.postEventCalled, "EventBusHandler should post an event")
        XCTAssertTrue(mockThreadUtil.runMainCalled, "ThreadUtil.runMain should be called to dismiss keyboard")
        XCTAssertTrue(mockEventListener.messageShownCalled, "EventListener's messageShown should be called")

        // Verify event bus event details
        if let postedEvent = mockEventBusHandler.postEventArguments as? TrackInAppMetricEvent {
            XCTAssertEqual(postedEvent.deliveryID, "test-delivery-id", "DeliveryID should match campaign ID")
            XCTAssertEqual(postedEvent.event, InAppMetric.opened.rawValue, "Event should be 'opened'")
        } else {
            XCTFail("Event posted should be TrackInAppMetricEvent")
        }

        // Verify event listener details
        XCTAssertEqual(mockEventListener.messageShownReceivedArguments?.messageId, "test-message-id", "Message ID should match")
    }

    func testMessageDismissed() {
        let message = Message(messageId: "test-message-id")

        gistDelegate.messageDismissed(message: message)

        XCTAssertTrue(mockEventListener.messageDismissedCalled, "EventListener's messageDismissed should be called")
        XCTAssertEqual(mockEventListener.messageDismissedReceivedArguments?.messageId, "test-message-id", "Message ID should match")
    }

    func testMessageError() {
        let message = Message(messageId: "test-message-id")
        let error = InAppMessageError(reason: .network, detail: "offline", code: -1009)

        gistDelegate.messageError(message: message, error: error)

        XCTAssertTrue(mockEventListener.errorWithMessageAndErrorCalled, "EventListener's errorWithMessage should be called")
        XCTAssertEqual(mockEventListener.errorWithMessageAndErrorReceivedArguments?.message.messageId, "test-message-id", "Message ID should match")
        XCTAssertEqual(mockEventListener.errorWithMessageAndErrorReceivedArguments?.error, error, "Failure reason should reach the listener")
    }

    /// The reason-less entry point is still part of the public `GistDelegate`, so a failure arriving
    /// through it must still reach the host rather than being dropped for want of a reason.
    func testMessageErrorWithoutReason() {
        let message = Message(messageId: "test-message-id")

        gistDelegate.messageError(message: message)

        XCTAssertTrue(mockEventListener.errorWithMessageAndErrorCalled, "EventListener's errorWithMessage should be called")
        XCTAssertEqual(mockEventListener.errorWithMessageAndErrorReceivedArguments?.error.reason, .internalError)
    }

    func testActionWithNormalAction() {
        let message = Message(messageId: "test-message-id", campaignId: "test-delivery-id")
        let action = "https://customerio.com"
        let name = "Visit Website"

        gistDelegate.action(message: message, currentRoute: "/test", action: action, name: name)

        XCTAssertTrue(mockEventBusHandler.postEventCalled, "EventBusHandler should post an event for non-close actions")
        XCTAssertTrue(mockEventListener.messageActionTakenCalled, "EventListener's messageActionTaken should be called")

        // Verify event bus event details
        if let postedEvent = mockEventBusHandler.postEventArguments as? TrackInAppMetricEvent {
            XCTAssertEqual(postedEvent.deliveryID, "test-delivery-id", "DeliveryID should match campaign ID")
            XCTAssertEqual(postedEvent.event, InAppMetric.clicked.rawValue, "Event should be 'clicked'")

            if let params = postedEvent.params as? [String: String] {
                XCTAssertEqual(params["actionName"], "Visit Website", "Action name should match")
                XCTAssertEqual(params["actionValue"], "https://customerio.com", "Action value should match")
            } else {
                XCTFail("Event params should be a dictionary of [String: String]")
            }
        } else {
            XCTFail("Event posted should be TrackInAppMetricEvent")
        }

        // Verify event listener details
        XCTAssertEqual(mockEventListener.messageActionTakenReceivedArguments?.message.messageId, "test-message-id", "Message ID should match")
        XCTAssertEqual(mockEventListener.messageActionTakenReceivedArguments?.actionValue, "https://customerio.com", "Action value should match")
        XCTAssertEqual(mockEventListener.messageActionTakenReceivedArguments?.actionName, "Visit Website", "Action name should match")
    }

    func testActionWithCloseAction() {
        let message = Message(messageId: "test-message-id", campaignId: "test-delivery-id")
        let action = "gist://close"
        let name = "Close"

        gistDelegate.action(message: message, currentRoute: "/test", action: action, name: name)

        XCTAssertFalse(mockEventBusHandler.postEventCalled, "EventBusHandler should not post an event for close actions")
        XCTAssertTrue(mockEventListener.messageActionTakenCalled, "EventListener's messageActionTaken should be called")

        // Verify event listener details
        XCTAssertEqual(mockEventListener.messageActionTakenReceivedArguments?.message.messageId, "test-message-id", "Message ID should match")
        XCTAssertEqual(mockEventListener.messageActionTakenReceivedArguments?.actionValue, "gist://close", "Action value should match")
        XCTAssertEqual(mockEventListener.messageActionTakenReceivedArguments?.actionName, "Close", "Action name should match")
    }

    func testEmbedMessage() {
        let message = Message(messageId: "test-message-id")
        let elementId = "test-element-id"

        // Reset the mocks to ensure we start clean
        mockEventBusHandler.resetMock()
        mockEventListener.resetMock()

        gistDelegate.embedMessage(message: message, elementId: elementId)

        // Since this is a no-op implementation, verify no events are posted
        // and that the event listener wasn't called
        XCTAssertFalse(mockEventBusHandler.postEventCalled, "No events should be posted")
        XCTAssertFalse(mockEventListener.messageShownCalled, "No event listener methods should be called")
        XCTAssertFalse(mockEventListener.messageDismissedCalled, "No event listener methods should be called")
        XCTAssertFalse(mockEventListener.errorWithMessageCalled, "No event listener methods should be called")
        XCTAssertFalse(mockEventListener.errorWithMessageAndErrorCalled, "No event listener methods should be called")
        XCTAssertFalse(mockEventListener.messageActionTakenCalled, "No event listener methods should be called")
    }

    func test_action_givenReservedActionWithValue_expectValueNotLogged() {
        let message = Message(messageId: "message-1", queueId: "queue-1")

        gistDelegate.action(message: message, currentRoute: "", action: "customerio://request-push-permission?source=secret-value", name: "Allow")

        let logged = mockLogger.debugReceivedInvocations.map(\.message) + mockLogger.infoReceivedInvocations.map(\.message)
        XCTAssertFalse(logged.isEmpty)
        XCTAssertFalse(logged.contains { $0.contains("secret-value") }, "\(logged)")
    }
}
