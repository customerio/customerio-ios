@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingInApp
import Foundation
import SharedTests
import XCTest

/// What each link does, from a file the Android SDK keeps an identical copy of
/// (`SampleDataFiles/InAppReservedActions/fixtures.json`). Change both copies together. Every link runs as written and
/// as the renderer wraps it.
class ReservedActionFixturesTests: UnitTest {
    func test_everyFixture_plainAndWrapped() throws {
        let json = readSampleDataFile(subdirectory: "InAppReservedActions", fileName: "fixtures.json")
        let fixtures = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [[String: Any]])
        XCTAssertFalse(fixtures.isEmpty)

        for fixture in fixtures {
            let link = try XCTUnwrap(fixture["link"] as? String)
            for action in [link, "gist://loadPage?url=" + link.replacingOccurrences(of: "&", with: "%26")] {
                try check(fixture, action: action)
            }
        }
    }

    private func check(_ fixture: [String: Any], action: String) throws {
        let eventBusHandler = EventBusHandlerMock()
        let userId = fixture["anonymous"] == nil ? "user-1" : nil
        let performer = ReservedActionPerformer(tapActions: TapActions(
            tappingProfile: { TappingProfile(userId: userId, anonymousId: "anonymous-1") },
            now: { Date() },
            eventBusHandler: eventBusHandler,
            logger: log
        ))

        let reservedAction = try XCTUnwrap(ReservedAction(action: action), action)
        let work = try XCTUnwrap(performer.prepare(reservedAction, message: Message(messageId: "message-1")), action)
        work()

        let posted = eventBusHandler.postEventReceivedInvocations
        if let name = fixture["event"] as? String {
            let event = try XCTUnwrap(posted.first as? TrackInAppActionEvent, action)
            XCTAssertEqual(event.name, name, action)
            XCTAssertEqual(event.userId, userId, action)
            XCTAssertEqual(event.anonymousId, "anonymous-1", action)
            XCTAssertEqual(try jsonValue(event.propertiesJson ?? "{}"), try XCTUnwrap(fixture["properties"] as? NSDictionary), action)
        } else if let name = fixture["attribute"] as? String {
            let event = try XCTUnwrap(posted.first as? SetProfileAttributeInAppActionEvent, action)
            XCTAssertEqual(event.name, name, action)
            XCTAssertEqual(event.userId, "user-1", action)
            let value = try jsonValue(event.valueJson)
            let expected = try XCTUnwrap(fixture["value"] as? NSObject)
            XCTAssertEqual(value, expected, action)
            XCTAssertEqual(isBoolean(value), isBoolean(expected), "\(action): a boolean and a number are different values")
        } else {
            XCTAssertNotNil(fixture["ignored"], action)
        }
        XCTAssertEqual(posted.count, fixture["ignored"] == nil ? 1 : 0, action)
    }

    private func jsonValue(_ json: String) throws -> NSObject {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8), options: .fragmentsAllowed) as? NSObject)
    }

    /// `NSNumber(1)` equals `NSNumber(true)`, so the type is compared separately.
    private func isBoolean(_ value: NSObject) -> Bool {
        CFGetTypeID(value) == CFBooleanGetTypeID()
    }
}
