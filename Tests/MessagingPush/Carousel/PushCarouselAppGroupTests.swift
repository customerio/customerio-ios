@_spi(Internal) @testable import CioMessagingPush
import Foundation
import XCTest

class PushCarouselAppGroupTests: XCTestCase {
    private var store: PushCarouselAppGroup!
    private let fiveCardCarousel = PushCarouselFixtures.payload("valid_five_cards")

    override func setUp() {
        super.setUp()
        let folderNotCreatedYet = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        store = PushCarouselAppGroup(directory: folderNotCreatedYet)
    }

    func test_selection_givenCardTappedInThisNotification_expectThatCardAndItsLink() throws {
        try store.save(cardId: "p-2", forRequestIdentifier: "request-1", userInfo: fiveCardCarousel)

        XCTAssertEqual(
            store.selection(forRequestIdentifier: "request-1", userInfo: fiveCardCarousel),
            PushCarouselSelection(cardId: "p-2", deepLink: URL(string: "app://picks/jackets?ref=push&utm=carousel"))
        )
    }

    func test_selection_givenCardTappedInAnotherNotification_expectNoCard() throws {
        try store.save(cardId: "p-2", forRequestIdentifier: "request-1", userInfo: fiveCardCarousel)

        XCTAssertNil(store.selection(forRequestIdentifier: "request-2", userInfo: fiveCardCarousel))
    }

    func test_selection_givenLaterPushReusesTheRequestId_expectNoCard() throws {
        try store.save(cardId: "p-2", forRequestIdentifier: "request-1", userInfo: fiveCardCarousel)
        var laterPush = fiveCardCarousel
        laterPush["CIO-Delivery-ID"] = "a-later-delivery"

        XCTAssertNil(store.selection(forRequestIdentifier: "request-1", userInfo: laterPush))
    }

    func test_selection_givenTappedCardNoLongerInTheCarousel_expectNoCard() throws {
        try store.save(cardId: "p-6", forRequestIdentifier: "request-1", userInfo: fiveCardCarousel)

        XCTAssertNil(store.selection(forRequestIdentifier: "request-1", userInfo: fiveCardCarousel))
    }

    func test_selection_givenTapOlderThanItsLifetime_expectNoCard() throws {
        var now = Date()
        let store = PushCarouselAppGroup(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), now: { now })
        try store.save(cardId: "p-2", forRequestIdentifier: "request-1", userInfo: fiveCardCarousel)

        now += PushCarouselAppGroup.selectionLifetime - 1
        XCTAssertEqual(store.selection(forRequestIdentifier: "request-1", userInfo: fiveCardCarousel)?.cardId, "p-2")
        now += 1
        XCTAssertNil(store.selection(forRequestIdentifier: "request-1", userInfo: fiveCardCarousel))
    }

    func test_save_givenLaterTap_expectItReplacesTheEarlierOne() throws {
        try store.save(cardId: "p-2", forRequestIdentifier: "request-1", userInfo: fiveCardCarousel)
        try store.save(cardId: "p-1", forRequestIdentifier: "request-2", userInfo: fiveCardCarousel)

        XCTAssertNil(store.selection(forRequestIdentifier: "request-1", userInfo: fiveCardCarousel))
        XCTAssertEqual(store.selection(forRequestIdentifier: "request-2", userInfo: fiveCardCarousel)?.cardId, "p-1")
    }
}
