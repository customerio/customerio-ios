@testable import CioInternalCommon
@testable import CioMessagingInApp
import SharedTests
import UserNotifications
import XCTest

class PushPermissionActionsTests: UnitTest {
    private var system: PushPermissionSystemFake!
    private var actions: PushPermissionActions!

    override func setUp() {
        super.setUp()
        system = PushPermissionSystemFake()
        actions = PushPermissionActions(system: system, threadUtil: threadUtilStub, logger: log)
    }

    // MARK: - requestPermission

    func test_requestPermission_givenNotDetermined_expectSystemPrompt() {
        system.state = .notDetermined

        actions.requestPermission()

        XCTAssertEqual(system.requestCount, 1)
        XCTAssertEqual(system.openSettingsCount, 0)
    }

    func test_requestPermission_givenProvisional_expectSystemPrompt() {
        system.state = .provisional

        actions.requestPermission()

        XCTAssertEqual(system.requestCount, 1)
        XCTAssertEqual(system.openSettingsCount, 0)
    }

    func test_requestPermission_givenDenied_expectNotificationSettingsOpened() {
        system.state = .denied

        actions.requestPermission()

        XCTAssertEqual(system.requestCount, 0)
        XCTAssertEqual(system.openSettingsCount, 1)
    }

    func test_requestPermission_givenGranted_expectNothing() {
        system.state = .granted

        actions.requestPermission()

        XCTAssertEqual(system.requestCount, 0)
        XCTAssertEqual(system.openSettingsCount, 0)
    }

    // MARK: - openNotificationSettings

    func test_openNotificationSettings_expectSettingsOpenedWithoutPermissionRead() {
        actions.openNotificationSettings()

        XCTAssertEqual(system.openSettingsCount, 1)
        XCTAssertEqual(system.fetchCount, 0)
        XCTAssertEqual(system.requestCount, 0)
    }

    // MARK: - Links

    func test_requestPushPermissionLink_expectAskedOnlyWhenTheWorkRuns() throws {
        let work = try prepare("customerio://request-push-permission")
        XCTAssertEqual(system.fetchCount, 0)

        work()

        XCTAssertEqual(system.requestCount, 1)
    }

    func test_wrappedOpenNotificationSettingsLink_expectSettingsOpened() throws {
        try prepare("gist://loadPage?url=customerio://open-notification-settings")()

        XCTAssertEqual(system.openSettingsCount, 1)
        XCTAssertEqual(system.requestCount, 0)
    }

    private func prepare(_ link: String) throws -> () -> Void {
        let performer = ReservedActionPerformer(pushPermissionActions: actions)
        return try XCTUnwrap(performer.prepare(XCTUnwrap(ReservedAction(action: link)), message: Message(messageId: "message-1")))
    }

    // MARK: - PushPermissionState

    func test_pushPermissionState_givenAuthorizationStatus_expectMapped() {
        XCTAssertEqual(PushPermissionState(.notDetermined), .notDetermined)
        XCTAssertEqual(PushPermissionState(.denied), .denied)
        XCTAssertEqual(PushPermissionState(.authorized), .granted)
        XCTAssertEqual(PushPermissionState(.ephemeral), .granted)
        XCTAssertEqual(PushPermissionState(.provisional), .provisional)
    }

    func test_canShowSystemPrompt_expectOnlyNotDeterminedAndProvisional() {
        XCTAssertTrue(PushPermissionState.notDetermined.canShowSystemPrompt)
        XCTAssertTrue(PushPermissionState.provisional.canShowSystemPrompt)
        XCTAssertFalse(PushPermissionState.denied.canShowSystemPrompt)
        XCTAssertFalse(PushPermissionState.granted.canShowSystemPrompt)
    }
}

final class PushPermissionSystemFake: PushPermissionSystem {
    var state: PushPermissionState = .notDetermined
    var grantOnRequest = true
    private(set) var fetchCount = 0
    private(set) var requestCount = 0
    private(set) var openSettingsCount = 0

    /// When true, reads complete only when a test calls `completeRead(_:with:)`, in any order.
    var defersReads = false
    private var pendingReads: [(PushPermissionState) -> Void] = []

    func fetchPermission(completion: @escaping (PushPermissionState) -> Void) {
        fetchCount += 1
        if defersReads {
            pendingReads.append(completion)
        } else {
            completion(state)
        }
    }

    /// Completes the deferred read at `index` (0 is the first read started) with `state`.
    func completeRead(_ index: Int, with state: PushPermissionState) {
        pendingReads[index](state)
    }

    func requestPermission(completion: @escaping (Bool) -> Void) {
        requestCount += 1
        completion(grantOnRequest)
    }

    func openNotificationSettings() {
        openSettingsCount += 1
    }
}
