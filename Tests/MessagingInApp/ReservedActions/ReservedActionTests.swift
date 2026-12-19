@testable import CioMessagingInApp
import XCTest

class ReservedActionTests: XCTestCase {
    func test_init_givenRequestPushPermissionUrl_expectRequestPushPermission() {
        XCTAssertEqual(ReservedAction(action: "customerio://request-push-permission"), .requestPushPermission)
    }

    func test_init_givenOpenNotificationSettingsUrl_expectOpenNotificationSettings() {
        XCTAssertEqual(ReservedAction(action: "customerio://open-notification-settings"), .openNotificationSettings)
    }

    func test_init_givenMixedCaseAndQuery_expectRecognized() {
        XCTAssertEqual(ReservedAction(action: "CustomerIO://Request-Push-Permission?source=primer"), .requestPushPermission)
    }

    func test_init_givenLoadPageWrappedUrl_expectUnwrapped() {
        let wrapped = "gist://loadPage?url=customerio://open-notification-settings"
        XCTAssertEqual(ReservedAction(action: wrapped), .openNotificationSettings)
    }

    func test_init_givenLoadPageWrappedEncodedUrl_expectUnwrapped() {
        let wrapped = "gist://loadPage?url=customerio%3A%2F%2Frequest-push-permission"
        XCTAssertEqual(ReservedAction(action: wrapped), .requestPushPermission)
    }

    func test_init_givenNonReservedActions_expectNil() {
        for action in [
            "customerio://unknown-action",
            "customerio:request-push-permission",
            "https://customer.io/request-push-permission",
            "myapp://request-push-permission",
            "gist://close",
            "gist://showMessage?messageId=abc",
            "gist://loadPage?url=https://customer.io",
            "gist://loadPage",
            "",
            "not a url"
        ] {
            XCTAssertNil(ReservedAction(action: action), action)
        }
    }

    // MARK: - ReservedActionUrl.parse

    // Captured on a simulator: the renderer wraps the href and escapes only its `&`.
    func test_parse_givenCapturedTrackEventString_expectPropertiesDecodedOnce() {
        let parts = ReservedActionUrl.parse("gist://loadPage?url=customerio://track-event?name=wishlist_added%26properties=%7B%22category%22%3A%22sneakers%22%7D")
        XCTAssertEqual(parts, .init(host: "track-event", query: ["name": "wishlist_added", "properties": #"{"category":"sneakers"}"#]))
    }

    func test_parse_givenCapturedSetAttributeStrings_expectValuesDecodedOnce() {
        XCTAssertEqual(
            ReservedActionUrl.parse("gist://loadPage?url=customerio://set-profile-attribute?name=interest_sneakers%26value=true")?.query,
            ["name": "interest_sneakers", "value": "true"]
        )
        XCTAssertEqual(
            ReservedActionUrl.parse("gist://loadPage?url=customerio://set-profile-attribute?name=email%26value=%22blocked%40example.com%22")?.query,
            ["name": "email", "value": #""blocked@example.com""#]
        )
    }

    func test_parse_givenEscapedAmpersandInsideValue_expectAmpersandKept() {
        let parts = ReservedActionUrl.parse("gist://loadPage?url=customerio://set-profile-attribute?name=team%26value=%22R%26D%22")
        XCTAssertEqual(parts?.query, ["name": "team", "value": #""R&D""#])
    }

    func test_parse_givenAmpersandInsideJsonProperties_expectWholeObjectKept() {
        let parts = ReservedActionUrl.parse(
            "gist://loadPage?url=customerio://track-event?name=watched%26properties=%7B%22show%22%3A%22Tom%20%26%20Jerry%22%7D"
        )
        XCTAssertEqual(parts?.query["properties"], #"{"show":"Tom & Jerry"}"#)
    }

    func test_parse_givenEncodedPercentHashAndEquals_expectEachDecodedOnce() {
        let parts = ReservedActionUrl.parse("customerio://set-profile-attribute?name=offer&value=%2250%25%20off%20%23deal%20a%3Db%22")
        XCTAssertEqual(parts?.query["value"], #""50% off #deal a=b""#)
        XCTAssertEqual(ReservedActionUrl.parse("customerio://set-profile-attribute?name=code&value=%2541")?.query["value"], "%41")
    }

    func test_parse_givenRawFragment_expectFragmentDropped() {
        XCTAssertEqual(ReservedActionUrl.parse("customerio://set-profile-attribute?name=plan&value=1#section")?.query["value"], "1")
    }

    func test_parse_givenRawAmpersandInWrappedHref_expectSplit() {
        let parts = ReservedActionUrl.parse("gist://loadPage?url=customerio://track-event?name=saved&properties=%7B%22a%22%3A%22x%26y%22%7D")
        XCTAssertEqual(parts?.query, ["name": "saved", "properties": #"{"a":"x&y"}"#])
    }

    func test_parse_givenFullyEncodedWrappedHref_expectValuesDecodedOnce() {
        let parts = ReservedActionUrl.parse(
            "gist://loadPage?url=customerio%3A%2F%2Fset-profile-attribute%3Fname%3Dteam%26value%3D%2522R%2526D%2522"
        )
        XCTAssertEqual(parts, .init(host: "set-profile-attribute", query: ["name": "team", "value": #""R&D""#]))
    }

    func test_parse_givenUrlNotFirstLoadPageParameter_expectReadAsQueryItem() {
        let parts = ReservedActionUrl.parse("gist://loadPage?source=button&url=customerio%3A%2F%2Fset-profile-attribute%3Fname%3Dplan%26value%3D42")
        XCTAssertEqual(parts, .init(host: "set-profile-attribute", query: ["name": "plan", "value": "42"]))
    }
}
