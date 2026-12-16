@_spi(Internal) @testable import CioMessagingPush
import Foundation
import XCTest

class PushCarouselTests: XCTestCase {
    /// Each iOS route's device payload shows what services sent it, and each case's carousel as written (`sdk_input`,
    /// where it differs from `device`) shows what the SDKs must show for it. A carousel that shows has the cards its
    /// payload carries, which services may have finished from what was written (an image with a space arrives
    /// percent-encoded).
    func test_contractFixtures_whenParsed_expectEachCaseShowsWhatItExpects() throws {
        XCTAssertEqual(PushCarouselFixtures.all.count, 27)

        for (name, json) in PushCarouselFixtures.all {
            let fixture = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
            let routes = try XCTUnwrap(fixture["routes"] as? [String: [String: Any]])

            for route in ["ios_apns", "ios_fcm"] {
                let routeCase = try XCTUnwrap(routes[route], "\(name) \(route)")
                try assertParsing(routeCase["device"], shows: routeCase["expect"], "\(name) \(route) device")
                try assertParsing(
                    routeCase["sdk_input"] ?? routeCase["device"],
                    shows: fixture["sdk_expect"],
                    "\(name) \(route) sdk_input"
                )
            }
        }
    }

    func test_init_givenCarouselThisSdkCannotDrawOrTrack_expectNil() {
        let cases: [String: [AnyHashable: Any]] = [
            "carousel isn't an object": ["CIO": ["push": ["carousel": "{\"v\":1}"]]],
            "cards missing": payload(cards: nil),
            "cards isn't a list": payload(cards: card("p-1")),
            "more than 10 cards as written": payload(cards: (1 ... 10).map { card("p-\($0)") as Any } + ["not a card"]),
            "card id missing": payload(cards: [card(nil), card("p-2"), card("p-3")]),
            "card id isn't text": payload(cards: [card(5), card("p-2"), card("p-3")]),
            "card id empty": payload(cards: [card(""), card("p-2"), card("p-3")]),
            "card id repeated by a card without an image": payload(cards: [card("p-1"), card("p-2"), card("p-1", image: nil)]),
            "fewer than 2 cards with an image": payload(cards: [card("p-1"), card("p-2", image: nil)])
        ]

        for (name, userInfo) in cases {
            XCTAssertNil(PushCarousel(userInfo: userInfo), name)
        }
    }

    func test_init_givenCardsWithoutAnImage_expectThemSkippedAndTheRestKeptInOrder() {
        let cards: [Any] = [
            card("p-1"), "not a card", card("p-2", image: nil), card("p-3", image: 5), card("p-4", image: "  "),
            card("p-5"), card("p-6")
        ]

        XCTAssertEqual(PushCarousel(userInfo: payload(cards: cards))?.cards.map(\.id), ["p-1", "p-5", "p-6"])
    }

    func test_init_givenIdsAndImagesInAnyFormat_expectCardsShownAsSent() {
        let carousel = PushCarousel(userInfo: payload(cards: [
            card("Summer Sale!", image: "http://cdn.example.com/1.png"), card("p-2", image: "cards/2.png")
        ]))

        XCTAssertEqual(carousel?.cards.map(\.id), ["Summer Sale!", "p-2"])
        XCTAssertEqual(carousel?.cards.map(\.image.absoluteString), ["http://cdn.example.com/1.png", "cards/2.png"])
    }

    func test_init_givenEmptyOrNonTextCardText_expectReadAsAbsentAndThePushLinkUsed() throws {
        let carousel = PushCarousel(userInfo: payload(cards: [
            card("p-1", text: ["title": "", "subtitle": "", "link": ""]),
            card("p-2", text: ["title": 5, "subtitle": true, "link": ["app://elsewhere"]])
        ]))

        for card in try XCTUnwrap(carousel?.cards) {
            XCTAssertNil(card.title, card.id)
            XCTAssertNil(card.subtitle, card.id)
            XCTAssertEqual(card.link, "app://picks", card.id)
        }
    }

    private func payload(cards: Any?) -> [AnyHashable: Any] {
        var carousel: [String: Any] = ["v": 1]
        carousel["cards"] = cards
        return ["CIO": ["push": ["link": "app://picks", "carousel": carousel]]]
    }

    private func card(_ id: Any?, image: Any? = "https://cdn.example.com/card.png", text: [String: Any] = [:]) -> [String: Any] {
        var card = text
        card["id"] = id
        card["image"] = image
        return card
    }

    private func assertParsing(_ payload: Any?, shows expected: Any?, _ label: String) throws {
        let userInfo = try XCTUnwrap(payload as? [AnyHashable: Any], label)
        let carousel = PushCarousel(userInfo: userInfo)

        switch expected as? String {
        case "carousel":
            let aps = userInfo["aps"] as? [String: Any]
            XCTAssertEqual(aps?["category"] as? String, PushCarousel.category, label)
            let push = (userInfo["CIO"] as? [String: Any])?["push"] as? [String: Any]
            let cards = try XCTUnwrap((push?["carousel"] as? [String: Any])?["cards"] as? [[String: Any]], label)
            XCTAssertEqual(carousel?.cards.map(\.id), cards.map { $0["id"] as? String }, label)
            XCTAssertEqual(carousel?.cards.map(\.image.absoluteString), cards.map { $0["image"] as? String }, label)
            XCTAssertEqual(carousel?.cards.map(\.title), cards.map { $0["title"] as? String }, label)
            XCTAssertEqual(carousel?.cards.map(\.subtitle), cards.map { $0["subtitle"] as? String }, label)
            let pushLink = push?["link"] as? String
            XCTAssertEqual(carousel?.cards.map(\.link), cards.map { $0["link"] as? String ?? pushLink }, label)
        case "fallback":
            XCTAssertNil(carousel, label)
        default:
            XCTFail("\(label): unknown expectation \(String(describing: expected))")
        }
    }
}

extension PushCarouselFixtures {
    /// A direct APNs payload carrying the case's carousel as written, even one services would refuse.
    static func payload(_ name: String) -> [AnyHashable: Any] {
        let fixture = all[name].flatMap { try? JSONSerialization.jsonObject(with: Data($0.utf8)) } as? [String: Any]
        let route = (fixture?["routes"] as? [String: [String: Any]])?["ios_apns"]
        return (route?["sdk_input"] ?? route?["device"]) as? [AnyHashable: Any] ?? [:]
    }
}
