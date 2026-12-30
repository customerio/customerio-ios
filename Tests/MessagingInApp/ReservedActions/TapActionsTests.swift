@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInApp
import SharedTests
import XCTest

/// When a tap action reads who tapped, and what it logs. `ReservedActionFixturesTests` covers what each link does.
class TapActionsTests: UnitTest {
    private let eventBusHandlerMock = EventBusHandlerMock()
    private let loggerMock = LoggerMock()
    /// Who DataPipeline reports right now; tests change it to switch profile or log out.
    private var profile: TappingProfile?
    /// The time TapActions reads; tests move it to tell the tap time from a later time.
    private var currentTime = Date(timeIntervalSince1970: 1700000000)
    private var performer: ReservedActionPerformer!

    override func setUp() {
        super.setUp()
        profile = TappingProfile(userId: "user-1", anonymousId: "anonymous-1")
        performer = ReservedActionPerformer(tapActions: TapActions(
            tappingProfile: { [unowned self] in profile },
            now: { [unowned self] in currentTime },
            eventBusHandler: eventBusHandlerMock,
            logger: loggerMock
        ))
    }

    func test_prepare_givenProfileSwitchedBeforeTheWorkRuns_expectTappingProfileAndTapTime() throws {
        let tapTime = currentTime
        let trackEvent = try prepare("customerio://track-event?name=opened_offer")
        let setAttribute = try prepare("customerio://set-profile-attribute?name=tier&value=gold")
        profile = TappingProfile(userId: "user-2", anonymousId: "anonymous-2")
        currentTime = tapTime.addingTimeInterval(60)

        trackEvent()
        setAttribute()

        let track = try XCTUnwrap(posted(TrackInAppActionEvent.self))
        XCTAssertEqual(track.userId, "user-1")
        XCTAssertEqual(track.anonymousId, "anonymous-1")
        XCTAssertEqual(track.timestamp, tapTime)
        let attribute = try XCTUnwrap(posted(SetProfileAttributeInAppActionEvent.self))
        XCTAssertEqual(attribute.userId, "user-1")
        XCTAssertEqual(attribute.timestamp, tapTime)
    }

    func test_prepare_givenAnonymousPersonIdentifiedBeforeTheWorkRuns_expectEventStaysAnonymous() throws {
        profile = TappingProfile(userId: nil, anonymousId: "anonymous-1")
        let trackEvent = try prepare("customerio://track-event?name=opened_offer")
        profile = TappingProfile(userId: "user-1", anonymousId: "anonymous-1")

        trackEvent()

        let track = try XCTUnwrap(posted(TrackInAppActionEvent.self))
        XCTAssertNil(track.userId)
        XCTAssertEqual(track.anonymousId, "anonymous-1")
    }

    // Recording the tap calls the app's action listener, which could identify another profile or log out.
    func test_route_givenAppListenerIdentifiesAnotherProfile_expectEventOfTappingProfile() {
        let router = ReservedActionRouter(performer: performer, logger: log, dismiss: { _ in })

        let handled = router.route(action: "customerio://set-profile-attribute?name=plan&value=%22gold%22", message: Message(messageId: "message-1", queueId: "queue-1")) {
            profile = TappingProfile(userId: "user-2", anonymousId: "anonymous-2")
        }

        XCTAssertTrue(handled)
        XCTAssertEqual(posted(SetProfileAttributeInAppActionEvent.self)?.userId, "user-1")
    }

    func test_prepare_givenWorkNotRun_expectNothingPostedOrLogged() throws {
        _ = try prepare("customerio://track-event?name=opened_offer")
        _ = try prepare("customerio://track-event?name=")

        XCTAssertFalse(eventBusHandlerMock.postEventCalled)
        XCTAssertFalse(loggerMock.infoCalled)
        XCTAssertFalse(loggerMock.debugCalled)
    }

    func test_run_givenDataPipelineNotSetUp_expectNothingPosted() throws {
        profile = nil

        try prepare("customerio://track-event?name=opened_offer")()
        try prepare("customerio://set-profile-attribute?name=tier&value=gold")()

        XCTAssertFalse(eventBusHandlerMock.postEventCalled)
    }

    func test_run_givenIgnoredAction_expectLogWithNameButNoValue() throws {
        profile = TappingProfile(userId: nil, anonymousId: "anonymous-1")

        try prepare("customerio://set-profile-attribute?name=nickname&value=%22secret-value%22")()
        try prepare("customerio://track-event?name=wishlist_added&properties=secret-value")()

        let logged = loggerMock.infoReceivedInvocations.map(\.message)
        XCTAssertEqual(logged.count, 2)
        XCTAssertTrue(logged.first?.contains("nickname") == true, "\(logged)")
        XCTAssertTrue(logged.last?.contains("wishlist_added") == true, "\(logged)")
        XCTAssertFalse(logged.contains { $0.contains("secret-value") }, "\(logged)")
    }

    func test_tappingProfile_givenEmptyUserId_expectAnonymous() {
        XCTAssertNil(TappingProfile(userId: "", anonymousId: "anonymous-1").userId)
    }

    func test_valueJson_expectOnlyValidJsonKept() {
        XCTAssertEqual(TapActionPolicy.valueJson(#"{"a":1}"#), #"{"a":1}"#)
        XCTAssertEqual(TapActionPolicy.valueJson(#"say "hi""#), #""say \"hi\"""#)
        XCTAssertEqual(TapActionPolicy.valueJson("Null"), #""Null""#)
        XCTAssertNil(TapActionPolicy.valueJson("null"))
    }

    // MARK: - Helpers

    private func prepare(_ link: String) throws -> () -> Void {
        try XCTUnwrap(performer.prepare(XCTUnwrap(ReservedAction(action: link)), message: Message(messageId: "message-1")))
    }

    private func posted<E: EventRepresentable>(_ type: E.Type) -> E? {
        eventBusHandlerMock.postEventReceivedInvocations.compactMap { $0 as? E }.last
    }
}
