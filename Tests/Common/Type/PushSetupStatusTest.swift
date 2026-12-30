@testable import CioInternalCommon
import Foundation
import SharedTests
import XCTest

class PushSetupStatusTest: UnitTest {
    // The reasons are a contract with Android and the backend. Formatters strip raw values that match a case name,
    // so these are pinned here.
    func test_reason_expectValuesSharedWithAndroid() {
        XCTAssertEqual(Set(PushSetupStatus.Reason.allCases.map(\.rawValue)), [
            "missing_push_entitlement",
            "apns_registration_failed",
            "apns_token_missing",
            "firebase_not_configured",
            "firebase_bad_config",
            "fcm_auth_failed",
            "play_services_unavailable",
            "service_unavailable",
            "token_fetch_failed"
        ])
    }

    func test_attributes_givenOk_expectEmptyReasonAndDetail() {
        let status = PushSetupStatus.ok

        XCTAssertEqual(status.status, "ok")
        XCTAssertEqual(status.reason, "")
        XCTAssertEqual(status.detail, "")
    }

    func test_attributes_givenNoToken_expectReasonAndDetail() {
        let status = PushSetupStatus.noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009")

        XCTAssertEqual(status.status, "no_token")
        XCTAssertEqual(status.reason, "service_unavailable")
        XCTAssertEqual(status.detail, "NSURLErrorDomain:-1009")
    }

    func test_init_givenStoredNoTokenWithUnknownReason_expectTokenFetchFailed() {
        XCTAssertEqual(
            PushSetupStatus(status: "no_token", reason: "removed_reason", detail: "domain:1"),
            .noToken(reason: .tokenFetchFailed, detail: "domain:1")
        )
    }
}
