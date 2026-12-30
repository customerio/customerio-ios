@testable import CioMessagingInApp
import XCTest

/// How a `customerio://` link is read. The Android SDK has the same cases: change both together.
class ReservedActionTests: XCTestCase {
    func test_init_givenPlainLink_expectHostAndDecodedQuery() {
        assertParsed("customerio://track-event?name=a&properties=%7B%22k%22%3A1%7D", host: "track-event", query: ["name": "a", "properties": #"{"k":1}"#])
        assertParsed("customerio://some-action", host: "some-action")
    }

    func test_init_givenMixedCaseSchemeAndHost_expectLowercasedHost() {
        assertParsed("CustomerIO://Some-Action?name=Plan", host: "some-action", query: ["name": "Plan"])
        assertParsed("GIST://LoadPage?url=customerio://some-action", host: "some-action")
    }

    func test_init_givenSurroundingSpaces_expectIgnored() {
        assertParsed("  customerio://some-action?name=a ", host: "some-action", query: ["name": "a"])
        assertParsed("gist://loadPage?url= customerio://some-action?name=a", host: "some-action", query: ["name": "a"])
    }

    func test_init_givenPathAfterHost_expectPathIgnored() {
        assertParsed("customerio://some-action/", host: "some-action")
        assertParsed("customerio://some-action/extra?name=a", host: "some-action", query: ["name": "a"])
    }

    func test_init_givenOtherActions_expectNil() {
        for action in [
            "customerio:some-action",
            "customerio://",
            "https://customer.io/some-action",
            "myapp://some-action",
            "gist://close",
            "gist://showMessage?messageId=abc",
            "gist://loadPage?url=https://customer.io",
            "gist://loadPage?curl=customerio://some-action",
            "gist://loadPage",
            "",
            "not a url"
        ] {
            XCTAssertNil(ReservedAction(action: action), action)
        }
    }

    // Captured on a simulator: the renderer wraps the href and escapes only its `&`.
    func test_init_givenCapturedWrappedLinks_expectValuesDecodedOnce() {
        assertParsed(
            "gist://loadPage?url=customerio://track-event?name=wishlist_added%26properties=%7B%22category%22%3A%22sneakers%22%7D",
            host: "track-event",
            query: ["name": "wishlist_added", "properties": #"{"category":"sneakers"}"#]
        )
        assertParsed(
            "gist://loadPage?url=customerio://set-profile-attribute?name=email%26value=%22blocked%40example.com%22",
            host: "set-profile-attribute",
            query: ["name": "email", "value": #""blocked@example.com""#]
        )
    }

    func test_init_givenEscapedAmpersandInsideWrappedValue_expectAmpersandKept() {
        assertParsed("gist://loadPage?url=customerio://x?name=team%26value=%22R%26D%22", host: "x", query: ["name": "team", "value": #""R&D""#])
        assertParsed(
            "gist://loadPage?url=customerio://x?name=watched%26properties=%7B%22show%22%3A%22Tom%20%26%20Jerry%22%7D",
            host: "x",
            query: ["name": "watched", "properties": #"{"show":"Tom & Jerry"}"#]
        )
    }

    // Only the renderer's wrapping escapes the separators, so in a plain link `%26` always belongs to a value.
    func test_init_givenEscapedKeyInsidePlainLinkValue_expectKeptInValue() {
        assertParsed("customerio://x?name=a&value=b%26name=c", host: "x", query: ["name": "a", "value": "b&name=c"])
    }

    func test_init_givenEscapedAmpersandBeforeKeyInOtherCase_expectNotASeparator() {
        assertParsed("gist://loadPage?url=customerio://x?name=a%26Value=1", host: "x", query: ["name": "a&Value=1"])
    }

    func test_init_givenRawAmpersandInWrappedLink_expectSplit() {
        assertParsed("gist://loadPage?url=customerio://x?name=saved&properties=%7B%22a%22%3A%22x%26y%22%7D", host: "x", query: ["name": "saved", "properties": #"{"a":"x&y"}"#])
    }

    func test_init_givenFullyEncodedWrappedLink_expectValuesDecodedOnce() {
        assertParsed("gist://loadPage?url=customerio%3A%2F%2Fx%3Fname%3Dteam%26value%3D%2522R%2526D%2522", host: "x", query: ["name": "team", "value": #""R&D""#])
        assertParsed("gist://loadPage?url=customerio%3a%2f%2fx%3fname%3dplan", host: "x", query: ["name": "plan"])
    }

    func test_init_givenUrlNotFirstLoadPageParameter_expectRead() {
        assertParsed("gist://loadPage?source=button&url=customerio%3A%2F%2Fx%3Fname%3Dplan%26value%3D42", host: "x", query: ["name": "plan", "value": "42"])
        assertParsed("gist://loadPage?source=button&url=customerio://x?name=plan%26value=42", host: "x", query: ["name": "plan", "value": "42"])
    }

    func test_init_givenEncodedPercentHashEqualsAndPlus_expectEachDecodedOnce() {
        assertParsed("customerio://x?value=%2250%25%20off%20%23deal%20a%3Db%22", host: "x", query: ["value": #""50% off #deal a=b""#])
        assertParsed("customerio://x?value=%2541", host: "x", query: ["value": "%41"])
        assertParsed("customerio://x?name=Added%20to%20cart&value=a%2Bb", host: "x", query: ["name": "Added to cart", "value": "a+b"])
    }

    func test_init_givenRawPlus_expectPlusKept() {
        assertParsed("customerio://x?value=a+b", host: "x", query: ["value": "a+b"])
    }

    func test_init_givenRawFragment_expectFragmentDropped() {
        assertParsed("customerio://x?value=1#section", host: "x", query: ["value": "1"])
    }

    func test_init_givenParameterWithoutEquals_expectMissingAndEmptyValueKept() {
        assertParsed("customerio://x?name=plan&value", host: "x", query: ["name": "plan"])
        assertParsed("customerio://x?name=plan&value=", host: "x", query: ["name": "plan", "value": ""])
    }

    func test_init_givenRepeatedParameter_expectFirstKept() {
        assertParsed("customerio://x?name=a&name=b", host: "x", query: ["name": "a"])
    }

    func test_init_givenBrokenPercentEncoding_expectRawValue() {
        assertParsed("customerio://x?value=100%", host: "x", query: ["value": "100%"])
    }

    func test_describeForLogs_expectNameButNoValue() {
        XCTAssertEqual(ReservedAction(action: "customerio://x?name=plan&value=secret")?.describeForLogs, "x(plan)")
        XCTAssertEqual(ReservedAction(action: "customerio://x?value=secret")?.describeForLogs, "x")
    }

    private func assertParsed(_ action: String, host: String, query: [String: String] = [:], line: UInt = #line) {
        XCTAssertEqual(ReservedAction(action: action), ReservedAction(host: host, query: query), action, line: line)
    }
}
