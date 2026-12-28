import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingPushMocks
@testable import CioMessagingPush
import Foundation
import SharedTests
import UserNotifications
import XCTest

class PushClickHandlerTest: IntegrationTest {
    private var pushClickHandler: PushClickHandler!

    private let deepLinkUtilMock = DeepLinkUtilMock()
    private let messagingPushMock = MessagingPushInstanceMock()
    private let commonLoggerMock = SdkCommonLoggerMock()

    override func setUp() {
        super.setUp()

        mockCollection.add(mocks: [deepLinkUtilMock, messagingPushMock, commonLoggerMock])

        pushClickHandler = PushClickHandlerImpl(deepLinkUtil: deepLinkUtilMock, messagingPush: messagingPushMock, pushLogger: PushNotificationLoggerMock(), commonLogger: commonLoggerMock)
    }

    // MARK: handleDeepLink

    func test_handleDeepLink_givenNoDeepLinkAttached_expectDoNotHandleDeepLink() {
        let givenPush = PushNotificationStub.getPushSentFromCIO(imageUrl: "https://example.com/image.png")

        pushClickHandler.handleDeepLink(for: givenPush, carouselSelection: nil)

        XCTAssertFalse(deepLinkUtilMock.mockCalled)
    }

    func test_handleDeepLink_givenDeepLinkAttached_expectHandleDeepLink() {
        let givenDeepLink = "https://example.com/\(String.random)"
        let givenPush = PushNotificationStub.getPushSentFromCIO(deepLink: givenDeepLink, imageUrl: "https://example.com/image.png")

        pushClickHandler.handleDeepLink(for: givenPush, carouselSelection: nil)

        XCTAssertEqual(deepLinkUtilMock.handleDeepLinkCallsCount, 1)
        XCTAssertEqual(deepLinkUtilMock.handleDeepLinkReceivedArguments, URL(string: givenDeepLink))
    }

    func test_handleDeepLink_givenNilDeepLinkAttached_expectLogNotHandled() {
        let givenPush = PushNotificationStub.getPushSentFromCIO(deepLink: nil)

        pushClickHandler.handleDeepLink(for: givenPush, carouselSelection: nil)

        XCTAssertEqual(commonLoggerMock.logDeepLinkWasNotHandledCallsCount, 1)
    }

    // MARK: trackPushMetrics

    func test_trackPushMetrics_expectTrackOpenedEvent() {
        let givenPush = PushNotificationStub.getPushSentFromCIO(imageUrl: "https://example.com/image.png")

        pushClickHandler.trackPushMetrics(for: givenPush, carouselSelection: nil)

        XCTAssertEqual(messagingPushMock.trackMetricCallsCount, 1)
    }
}
