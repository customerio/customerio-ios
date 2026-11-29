@testable import CioMessagingInApp
import Foundation
import XCTest

/// `queuedAt` is an RFC 3339 time or null, and a message without a readable one is still a message.
class InAppMessageResponseTest: XCTestCase {
    // 2026-11-09T09:10:00.123Z
    private let queuedAtSeconds: TimeInterval = 1794215400.123

    func testInitDictionary_whenQueuedAtPresent_thenReadsIt() throws {
        let response = try XCTUnwrap(InAppMessageResponse(dictionary: item(queuedAt: "2026-11-09T09:10:00.123Z")))

        let queuedAt = try XCTUnwrap(response.queuedAt)
        XCTAssertEqual(queuedAt.timeIntervalSince1970, queuedAtSeconds, accuracy: 0.000_5)
    }

    func testInitDictionary_whenQueuedAtHasNoFraction_thenReadsIt() throws {
        let response = try XCTUnwrap(InAppMessageResponse(dictionary: item(queuedAt: "2026-11-09T09:10:00Z")))

        XCTAssertEqual(response.queuedAt, Date(timeIntervalSince1970: 1794215400))
    }

    func testInitDictionary_whenQueuedAtMissingOrNull_thenMessageReadWithoutIt() throws {
        for queuedAt: Any? in [nil, NSNull()] {
            let response = try XCTUnwrap(InAppMessageResponse(dictionary: item(queuedAt: queuedAt)), "queuedAt: \(String(describing: queuedAt))")

            XCTAssertEqual(response.queueId, "q1")
            XCTAssertNil(response.queuedAt)
        }
    }

    func testInitDictionary_whenQueuedAtUnreadable_thenMessageReadWithoutIt() throws {
        for queuedAt: Any in ["yesterday", "", "2026-11-09", 1794215400123, ["seconds": 1794215400]] {
            let response = try XCTUnwrap(InAppMessageResponse(dictionary: item(queuedAt: queuedAt)), "queuedAt: \(queuedAt)")

            XCTAssertEqual(response.queueId, "q1")
            XCTAssertNil(response.queuedAt, "queuedAt: \(queuedAt)")
        }
    }

    func testToMessage_whenQueuedAtRead_thenMessageCarriesIt() throws {
        let response = try XCTUnwrap(InAppMessageResponse(dictionary: item(queuedAt: "2026-11-09T09:10:00.123Z")))

        let message = response.toMessage()

        XCTAssertEqual(message.queuedAt, response.queuedAt)
        XCTAssertNotNil(message.queuedAt)
    }

    private func item(queuedAt: Any?) -> [String: Any] {
        var item: [String: Any] = ["queueId": "q1", "priority": 10, "messageId": "m1", "properties": [:] as [String: Any]]
        item["queuedAt"] = queuedAt
        return item
    }
}
