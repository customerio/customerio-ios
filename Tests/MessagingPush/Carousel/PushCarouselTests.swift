@_spi(Internal) @testable import CioMessagingPush
import Foundation
import XCTest

class PushCarouselTests: XCTestCase {
    /// Each iOS route's device payload shows what services sent it, and each case's carousel as written (`sdk_input`,
    /// where it differs from `device`) shows what the SDKs must show for it.
    func test_contractFixtures_whenParsed_expectEachCaseShowsWhatItExpects() throws {
        XCTAssertEqual(PushCarouselFixtures.all.count, 25)

        for (name, json) in PushCarouselFixtures.all {
            let fixture = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
            let carouselAsWritten = try XCTUnwrap(fixture["carousel"] as? [String: Any])
            let routes = try XCTUnwrap(fixture["routes"] as? [String: [String: Any]])

            for route in ["ios_apns", "ios_fcm"] {
                let routeCase = try XCTUnwrap(routes[route], "\(name) \(route)")
                try assertParsing(
                    routeCase["device"],
                    shows: routeCase["expect"],
                    cardsAsWritten: carouselAsWritten["cards"],
                    "\(name) \(route) device"
                )
                try assertParsing(
                    routeCase["sdk_input"] ?? routeCase["device"],
                    shows: fixture["sdk_expect"],
                    cardsAsWritten: carouselAsWritten["cards"],
                    "\(name) \(route) sdk_input"
                )
            }
        }
    }

    private func assertParsing(
        _ payload: Any?,
        shows expected: Any?,
        cardsAsWritten: Any?,
        _ label: String
    ) throws {
        let userInfo = try XCTUnwrap(payload as? [AnyHashable: Any], label)
        let carousel = PushCarousel(userInfo: userInfo)

        switch expected as? String {
        case "carousel":
            let aps = userInfo["aps"] as? [String: Any]
            XCTAssertEqual(aps?["category"] as? String, PushCarousel.category, label)
            let cards = try XCTUnwrap(cardsAsWritten as? [[String: Any]], label)
            XCTAssertEqual(carousel?.cards.map(\.id), cards.map { $0["id"] as? String }, label)
            XCTAssertEqual(carousel?.cards.map(\.image.absoluteString), cards.map { $0["image"] as? String }, label)
            XCTAssertEqual(carousel?.cards.map(\.title), cards.map { $0["title"] as? String }, label)
            XCTAssertEqual(carousel?.cards.map(\.subtitle), cards.map { $0["subtitle"] as? String }, label)
            let pushLink = ((userInfo["CIO"] as? [String: Any])?["push"] as? [String: Any])?["link"] as? String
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
