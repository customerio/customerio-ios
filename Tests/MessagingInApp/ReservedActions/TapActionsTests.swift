@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import XCTest

class TapActionsTests: UnitTest {
    /// The identified user DataPipeline reports right now; tests change it to switch or log out.
    private var identifiedUserId: String?
    private var identityReadCount = 0
    private let eventBusHandlerMock = EventBusHandlerMock()
    private var actions: TapActions!

    override func setUp() {
        super.setUp()
        givenProfile(userId: "user-1")
        actions = TapActions(
            identifiedUserId: { [unowned self] in
                identityReadCount += 1
                return identifiedUserId
            },
            eventBusHandler: eventBusHandlerMock,
            logger: log
        )
    }

    // MARK: - ReservedAction parsing

    func test_reservedAction_givenTrackEventUrl_expectNameAndDecodedProperties() {
        let action = ReservedAction(action: "customerio://track-event?name=wishlist_added&properties=%7B%22category%22%3A%22sneakers%22%7D")
        XCTAssertEqual(action, .trackEvent(name: "wishlist_added", properties: #"{"category":"sneakers"}"#))
    }

    func test_reservedAction_givenLoadPageWrappedTrackEventWithQuery_expectWholeQueryKept() {
        let wrapped = "gist://loadPage?url=customerio://track-event?name=wishlist_added&properties=%7B%22a%22%3A1%7D"
        XCTAssertEqual(ReservedAction(action: wrapped), .trackEvent(name: "wishlist_added", properties: #"{"a":1}"#))
    }

    func test_reservedAction_givenLoadPageWrappedEncodedUrl_expectDecoded() {
        let wrapped = "gist://loadPage?url=customerio%3A%2F%2Fset-profile-attribute%3Fname%3Dplan%26value%3D42"
        XCTAssertEqual(ReservedAction(action: wrapped), .setProfileAttribute(name: "plan", value: "42"))
    }

    // The form the renderer sent for the test fixture's `<a href>` buttons: the link escaped `&`, `"` and `@`.
    func test_reservedAction_givenLoadPageWrappedLinkWithEscapedQuery_expectDecodedOnce() {
        let wrapped = "gist://loadPage?url=customerio://set-profile-attribute?name=email%26value=%22blocked%40example.com%22"
        XCTAssertEqual(ReservedAction(action: wrapped), .setProfileAttribute(name: "email", value: #""blocked@example.com""#))
    }

    func test_reservedAction_givenLoadPageWrappedTrackEventWithEscapedQuery_expectPropertiesKept() {
        let wrapped = "gist://loadPage?url=customerio://track-event?name=wishlist_added%26properties=%7B%22category%22%3A%22sneakers%22%7D"
        XCTAssertEqual(ReservedAction(action: wrapped), .trackEvent(name: "wishlist_added", properties: #"{"category":"sneakers"}"#))
    }

    func test_reservedAction_givenLoadPageWrappedEncodedUrlWithEncodedJson_expectJsonDecodedOnce() {
        let wrapped = "gist://loadPage?url=customerio%3A%2F%2Ftrack-event%3Fname%3Dsaved%26properties%3D%257B%2522a%2522%253A1%257D"
        XCTAssertEqual(ReservedAction(action: wrapped), .trackEvent(name: "saved", properties: #"{"a":1}"#))
    }

    func test_reservedAction_givenSetAttributeUrl_expectNameAndRawValue() {
        let action = ReservedAction(action: "customerio://set-profile-attribute?name=interest_sneakers&value=true")
        XCTAssertEqual(action, .setProfileAttribute(name: "interest_sneakers", value: "true"))
    }

    func test_reservedAction_givenMissingParameters_expectEmptyNameAndNilValues() {
        XCTAssertEqual(ReservedAction(action: "customerio://track-event"), .trackEvent(name: "", properties: nil))
        XCTAssertEqual(ReservedAction(action: "customerio://set-profile-attribute?name=plan"), .setProfileAttribute(name: "plan", value: nil))
    }

    func test_describeForLogs_expectNoValues() {
        let action = ReservedAction.setProfileAttribute(name: "plan", value: "secret")
        XCTAssertEqual(action.describeForLogs, "setProfileAttribute(plan)")
        XCTAssertEqual(ReservedAction.trackEvent(name: "e", properties: "{\"a\":1}").describeForLogs, "trackEvent(e)")
    }

    // MARK: - TapActionPolicy

    func test_attributeNameRejection_givenReservedNames_expectRejected() {
        for name in ["", "  ", "id", "email", "Email", "cio_id", "CIO_ID", "cio_anything", "_private"] {
            XCTAssertNotNil(TapActionPolicy.attributeNameRejection(name), name)
        }
    }

    func test_attributeNameRejection_givenNormalNames_expectAccepted() {
        for name in ["interest_sneakers", "plan", "email_opt_in", "identity", "my_cio_flag"] {
            XCTAssertNil(TapActionPolicy.attributeNameRejection(name), name)
        }
    }

    func test_eventNameRejection_expectEmptyRejected() {
        XCTAssertNotNil(TapActionPolicy.eventNameRejection(""))
        XCTAssertNotNil(TapActionPolicy.eventNameRejection("   "))
        XCTAssertNil(TapActionPolicy.eventNameRejection("wishlist_added"))
    }

    func test_valueJson_givenJsonLiterals_expectKept() {
        XCTAssertEqual(TapActionPolicy.valueJson("true"), "true")
        XCTAssertEqual(TapActionPolicy.valueJson("42"), "42")
        XCTAssertEqual(TapActionPolicy.valueJson("4.5"), "4.5")
        XCTAssertEqual(TapActionPolicy.valueJson(#""gold""#), #""gold""#)
        XCTAssertEqual(TapActionPolicy.valueJson("null"), "null")
        XCTAssertEqual(TapActionPolicy.valueJson(#"{"a":1}"#), #"{"a":1}"#)
    }

    func test_valueJson_givenInvalidJson_expectRawTextAsJsonString() {
        XCTAssertEqual(TapActionPolicy.valueJson("gold"), #""gold""#)
        XCTAssertEqual(TapActionPolicy.valueJson(#"say "hi""#), #""say \"hi\"""#)
        XCTAssertEqual(TapActionPolicy.valueJson(""), #""""#)
    }

    func test_valueJson_givenMissing_expectNil() {
        XCTAssertNil(TapActionPolicy.valueJson(nil))
    }

    func test_propertiesJson_expectOnlyJsonObjectsAccepted() {
        XCTAssertEqual(TapActionPolicy.propertiesJson(nil), .success(nil))
        XCTAssertEqual(TapActionPolicy.propertiesJson(""), .success(nil))
        XCTAssertEqual(TapActionPolicy.propertiesJson(#"{"a":1}"#), .success(#"{"a":1}"#))
        for raw in ["[1]", "true", "nope", "{bad"] {
            XCTAssertThrowsError(try TapActionPolicy.propertiesJson(raw).get(), raw)
        }
    }

    // MARK: - TapActions

    func test_trackEvent_givenIdentifiedProfile_expectEventPostedWithUserId() {
        actions.trackEvent(name: "wishlist_added", properties: #"{"category":"sneakers"}"#)

        let event = postedEvent(TrackInAppActionEvent.self)
        XCTAssertEqual(event?.userId, "user-1")
        XCTAssertEqual(event?.name, "wishlist_added")
        XCTAssertEqual(event?.propertiesJson, #"{"category":"sneakers"}"#)
    }

    func test_setProfileAttribute_givenIdentifiedProfile_expectEventPostedWithJsonValue() {
        actions.setProfileAttribute(name: "interest_sneakers", value: "true")

        let event = postedEvent(SetProfileAttributeInAppActionEvent.self)
        XCTAssertEqual(event?.userId, "user-1")
        XCTAssertEqual(event?.name, "interest_sneakers")
        XCTAssertEqual(event?.valueJson, "true")
    }

    func test_tapActions_givenAnonymousProfile_expectNothingPosted() {
        givenProfile(userId: nil)

        actions.trackEvent(name: "wishlist_added", properties: nil)
        actions.setProfileAttribute(name: "plan", value: "gold")

        XCTAssertFalse(eventBusHandlerMock.postEventCalled)
    }

    // The user is read when the button is tapped, and the event carries it, even if another user is identified (or
    // the user logs out) right after, before the event is delivered.
    func test_trackEvent_givenUserSwitchedRightAfterTap_expectEventPinnedToTappingUser() {
        actions.trackEvent(name: "wishlist_added", properties: nil)
        givenProfile(userId: "user-2")

        XCTAssertEqual(postedEvent(TrackInAppActionEvent.self)?.userId, "user-1")
    }

    func test_setProfileAttribute_givenLogoutRightAfterTap_expectEventPinnedToTappingUser() {
        actions.setProfileAttribute(name: "plan", value: "gold")
        givenProfile(userId: nil)

        XCTAssertEqual(postedEvent(SetProfileAttributeInAppActionEvent.self)?.userId, "user-1")
    }

    func test_setProfileAttribute_givenReservedName_expectNothingPosted() {
        actions.setProfileAttribute(name: "email", value: #""blocked@example.com""#)

        XCTAssertFalse(eventBusHandlerMock.postEventCalled)
        XCTAssertEqual(identityReadCount, 0, "rejected before the profile is read")
    }

    func test_setProfileAttribute_givenMissingValue_expectNothingPosted() {
        actions.setProfileAttribute(name: "plan", value: nil)

        XCTAssertFalse(eventBusHandlerMock.postEventCalled)
    }

    func test_trackEvent_givenEmptyNameOrInvalidProperties_expectNothingPosted() {
        actions.trackEvent(name: "", properties: nil)
        actions.trackEvent(name: "wishlist_added", properties: "[1, 2]")

        XCTAssertFalse(eventBusHandlerMock.postEventCalled)
    }

    // MARK: - Helpers

    private func givenProfile(userId: String?) {
        identifiedUserId = userId
    }

    private func postedEvent<E: EventRepresentable>(_ type: E.Type) -> E? {
        eventBusHandlerMock.postEventReceivedInvocations.compactMap { $0 as? E }.last
    }
}
