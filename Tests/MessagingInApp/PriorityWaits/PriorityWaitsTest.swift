@testable import CioMessagingInApp
import Foundation
import XCTest

/// The `X-CIO-Priority-Waits` header as the contract fixes it: a tier that is missing, negative or
/// not a whole number reads as 0, and a value that isn't a JSON object reads as no waits.
class PriorityWaitsTest: XCTestCase {
    func testInitHeaderValue_whenAllTiersPresent_thenReadsEachTier() {
        let waits = PriorityWaits(headerValue: #"{"high":0,"medium":1800,"low":3600}"#)

        XCTAssertEqual(waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testInitHeaderValue_whenHeaderMissing_thenNoWaits() {
        XCTAssertEqual(PriorityWaits(headerValue: nil), .none)
    }

    func testInitHeaderValue_whenTierMissing_thenThatTierReadsZero() {
        let waits = PriorityWaits(headerValue: #"{"medium":1800}"#)

        XCTAssertEqual(waits, PriorityWaits(high: 0, medium: 1800, low: 0))
    }

    func testInitHeaderValue_whenTierNegative_thenThatTierReadsZero() {
        let waits = PriorityWaits(headerValue: #"{"high":-1,"medium":1800,"low":3600}"#)

        XCTAssertEqual(waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testInitHeaderValue_whenTierNotWholeNumber_thenThatTierReadsZero() {
        let notWholeNumbers = [#"1800.5"#, #""1800""#, "true", "false", "null", "[1800]", #"{"seconds":1800}"#]

        for value in notWholeNumbers {
            let waits = PriorityWaits(headerValue: #"{"high":5,"medium":\#(value),"low":3600}"#)

            XCTAssertEqual(waits, PriorityWaits(high: 5, medium: 0, low: 3600), "medium: \(value)")
        }
    }

    func testInitHeaderValue_whenTierWrittenWithDecimalPoint_thenReadsItsWholeValue() {
        let waits = PriorityWaits(headerValue: #"{"high":0,"medium":1800.0,"low":3.6e3}"#)

        XCTAssertEqual(waits, PriorityWaits(high: 0, medium: 1800, low: 3600))
    }

    func testInitHeaderValue_whenValueNotJsonObject_thenNoWaits() {
        let notObjects = ["", " ", "1800", #""high""#, "[]", #"[{"high":1800}]"#, "null", #"{"high":1800"#, "high=1800"]

        for value in notObjects {
            XCTAssertEqual(PriorityWaits(headerValue: value), .none, "header: \(value)")
        }
    }
}
