@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@_spi(Internal) @testable import CioMessagingPush
import Foundation
import SharedTests
import XCTest

/// A tap reaches the app as one notification response; these follow it to the link opened and the metric sent.
class PushCarouselClickTests: IntegrationTest {
    private let eventBusHandlerMock = EventBusHandlerMock()
    private let deepLinkUtilMock = DeepLinkUtilMock()
    private let store = PushCarouselAppGroup(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    private let carouselPush = PushNotificationStub(
        pushId: "request-1",
        deliveryDate: Date(),
        title: "This week's picks",
        body: "Three picks for you",
        data: PushCarouselFixtures.payload("valid_five_cards")
    )

    override func setUpDependencies() {
        super.setUpDependencies()
        diGraphShared.override(value: eventBusHandlerMock, forType: EventBusHandler.self)
        diGraphShared.override(value: deepLinkUtilMock, forType: DeepLinkUtil.self)
        diGraphShared.override(value: store, forType: PushCarouselAppGroup.self)
    }

    func test_pushClick_givenCarouselCardTapped_expectCardLinkOpenedAndOpenedTrackedWithCardId() throws {
        try store.save(cardId: "p-3", forRequestIdentifier: "request-1", userInfo: carouselPush.data)

        try handleClick(on: carouselPush)

        XCTAssertEqual(deepLinkUtilMock.handleDeepLinkReceivedArguments, URL(string: "https://shop.example.com/bags"))
        let opened = try onlyOpen()
        XCTAssertEqual(opened.event, "opened")
        XCTAssertEqual(opened.deliveryID, carouselPush.cioDelivery?.id)
        XCTAssertEqual(opened.params, ["actionName": "p-3"])
    }

    func test_pushClick_givenCarouselOpenedWithoutTappingACard_expectPushLinkAndPlainOpened() throws {
        try handleClick(on: carouselPush)

        XCTAssertEqual(deepLinkUtilMock.handleDeepLinkReceivedArguments, URL(string: "app://picks"))
        let opened = try onlyOpen()
        XCTAssertEqual(opened.event, "opened")
        XCTAssertEqual(opened.params, [:])
    }

    /// The one metric the click sent, so a plain `opened` sent next to the card's can't pass unnoticed.
    private func onlyOpen() throws -> TrackMetricEvent {
        let metrics = eventBusHandlerMock.postEventReceivedInvocations.compactMap { $0 as? TrackMetricEvent }
        XCTAssertEqual(metrics.count, 1)
        return try XCTUnwrap(metrics.first)
    }

    private func handleClick(on push: PushNotification) throws {
        let implementation = try XCTUnwrap(MessagingPush.shared.implementation as? MessagingPushImplementation)
        implementation.manualPushClickHandling(push: push)
    }
}
