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
}
