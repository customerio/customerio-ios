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

    func test_init_givenEmptyCardText_expectReadAsAbsentAndThePushLinkUsed() throws {
        var payload = PushCarouselFixtures.payload("valid_two_cards_minimal")
        var cio = payload["CIO"] as? [String: Any] ?? [:]
        var push = cio["push"] as? [String: Any] ?? [:]
        var carousel = push["carousel"] as? [String: Any] ?? [:]
        var cards = carousel["cards"] as? [[String: Any]] ?? []
        cards[0].merge(["title": "", "subtitle": "", "link": ""]) { _, empty in empty }
        carousel["cards"] = cards
        push["carousel"] = carousel
        cio["push"] = push
        payload["CIO"] = cio

        let card = try XCTUnwrap(PushCarousel(userInfo: payload)?.cards.first)

        XCTAssertNil(card.title)
        XCTAssertNil(card.subtitle)
        XCTAssertEqual(card.link, "app://picks")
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
