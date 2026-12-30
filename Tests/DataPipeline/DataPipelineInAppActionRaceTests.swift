@testable import CioAnalytics
@testable import CioDataPipelines
@testable import CioDataPipelinesMocks
@testable import CioInternalCommon
@testable import CioInternalCommonMocks
import Foundation
@testable import SharedTests
import XCTest

/// An in-app button's write racing a profile change. The write sets data on the profile that tapped; it must never
/// tell the other modules that profile is identified (in-app sets its user token, and Live Activities its user, from
/// `ProfileIdentifiedEvent`), and must never reach the server after another profile is identified or the user logs out.
class DataPipelineInAppActionRaceTests: IntegrationTest {
    private var outputReader: OutputReaderPlugin!
    private var gateway: RacingSegmentGateway!
    private let eventBusHandlerMock = EventBusHandlerMock()
    private let deviceAttributesMock = DeviceAttributesProviderMock()
    private let globalDataStoreMock = GlobalDataStoreMock()
    private let dataPipelinesLoggerMock = DataPipelinesLoggerMock()

    private var implementation: DataPipelineImplementation {
        customerIO.implementation as! DataPipelineImplementation // swiftlint:disable:this force_cast
    }

    /// The profiles other modules were told are identified, in order. The last one is in-app's user token.
    private var profileIdentifiedEvents: [String] {
        eventBusHandlerMock.postEventReceivedInvocations.compactMap { ($0 as? ProfileIdentifiedEvent)?.identifier }
    }

    override func setUpDependencies() {
        super.setUpDependencies()

        mockCollection.add(mocks: [eventBusHandlerMock, deviceAttributesMock, globalDataStoreMock, dataPipelinesLoggerMock])
        diGraphShared.override(value: eventBusHandlerMock, forType: EventBusHandler.self)
        diGraphShared.override(value: deviceAttributesMock, forType: DeviceAttributesProvider.self)
        diGraphShared.override(value: globalDataStoreMock, forType: GlobalDataStore.self)
        diGraphShared.override(value: dataPipelinesLoggerMock, forType: DataPipelinesLogger.self)

        let racing = RacingSegmentGateway()
        gateway = racing
        diGraphShared.override(
            value: SegmentFactory(
                makeAnalytics: SegmentFactory.live.makeAnalytics,
                makeGateway: { analytics in
                    racing.wrapped = AnalyticsSegmentGateway(analytics: analytics)
                    return racing
                }
            ),
            forType: SegmentFactory.self
        )
    }

    override func setUp() {
        super.setUp(modifySdkConfig: nil)
        outputReader = (customerIO.add(plugin: OutputReaderPlugin()) as? OutputReaderPlugin)
        customerIO.identify(userId: "user-a")
        eventBusHandlerMock.resetMock()
        outputReader.resetPlugin()
        gateway.calls = []
    }

    func test_setProfileAttribute_givenIdentifyOnAnotherThreadDuringTheWrite_expectWriteSentBeforeTheNewProfile() {
        givenOnAnotherThreadDuringTheWrite { self.customerIO.identify(userId: "user-b") }

        implementation.setProfileAttributeFromInAppAction(SetProfileAttributeInAppActionEvent(userId: "user-a", name: "plan", valueJson: "1"))
        waitForOtherThread()

        XCTAssertEqual(outputReader.identifyEvents.map(\.userId), ["user-a", "user-b"], "nothing is sent for user-a once user-b is identified")
        XCTAssertEqual(analytics.userId, "user-b")
        XCTAssertEqual(profileIdentifiedEvents, ["user-b"], "in-app's user token ends as user-b")
    }

    func test_trackEvent_givenLogoutOnAnotherThreadDuringTheWrite_expectWriteSentBeforeTheLogout() {
        givenOnAnotherThreadDuringTheWrite { self.customerIO.clearIdentify() }

        implementation.trackInAppAction(TrackInAppActionEvent(userId: "user-a", anonymousId: "anonymous-at-tap", name: "wishlist_added", propertiesJson: nil))
        waitForOtherThread()

        XCTAssertEqual(gateway.calls, ["process", "reset"], "nothing is sent for user-a after the logout")
        XCTAssertNil(analytics.userId)
        XCTAssertTrue(profileIdentifiedEvents.isEmpty)
    }

    // The write only sets an attribute: other modules aren't told user-a is identified (again).
    func test_setProfileAttribute_expectSentWithoutProfileIdentifiedEvent() throws {
        implementation.setProfileAttributeFromInAppAction(SetProfileAttributeInAppActionEvent(userId: "user-a", name: "plan", valueJson: "1"))

        let identifyEvent = try XCTUnwrap(outputReader.identifyEvents.last)
        XCTAssertEqual(identifyEvent.userId, "user-a")
        XCTAssertEqual(identifyEvent.traits?.dictionaryValue?["plan"] as? Int, 1)
        XCTAssertTrue(profileIdentifiedEvents.isEmpty)
    }

    // A real identify still tells the other modules, also right after an attribute write.
    func test_identify_givenAfterAttributeWrite_expectProfileIdentifiedEvent() {
        implementation.setProfileAttributeFromInAppAction(SetProfileAttributeInAppActionEvent(userId: "user-a", name: "plan", valueJson: "1"))

        customerIO.identify(userId: "user-b")

        XCTAssertEqual(profileIdentifiedEvents, ["user-b"])
    }

    // MARK: - Helpers

    private let otherThreadDone = DispatchSemaphore(value: 0)

    /// Runs `change` on another thread once the write reaches Segment, past its identity check, and gives it time to
    /// land there. With the identity lock it can't, and runs once the write is done.
    private func givenOnAnotherThreadDuringTheWrite(_ change: @escaping () -> Void) {
        gateway.beforeFirstProcess = { [otherThreadDone] in
            let landed = DispatchSemaphore(value: 0)
            DispatchQueue.global().async {
                change()
                landed.signal()
                otherThreadDone.signal()
            }
            _ = landed.wait(timeout: .now() + 0.3)
        }
    }

    private func waitForOtherThread() {
        XCTAssertEqual(otherThreadDone.wait(timeout: .now() + 5), .success)
    }
}

/// Passes every call to Segment, records identify, reset and process, and runs `beforeFirstProcess` before the first
/// `process`.
private final class RacingSegmentGateway: SegmentGateway {
    var wrapped: SegmentGateway!
    var beforeFirstProcess: (() -> Void)?
    private let callsLock = NSLock()
    private var _calls: [String] = []
    var calls: [String] {
        get { callsLock.lock()
            defer { callsLock.unlock() }
            return _calls
        }
        set { callsLock.lock()
            _calls = newValue
            callsLock.unlock()
        }
    }

    private func record(_ call: String) {
        callsLock.lock()
        _calls.append(call)
        callsLock.unlock()
    }

    var userId: String? { wrapped.userId }
    var anonymousId: String { wrapped.anonymousId }

    func identify(userId: String, traits: [String: Any]?) {
        record("identify")
        wrapped.identify(userId: userId, traits: traits)
    }

    func identify<T: Codable>(userId: String, traits: T?) {
        record("identify")
        wrapped.identify(userId: userId, traits: traits)
    }

    func identify<T: Codable>(traits: T) {
        wrapped.identify(traits: traits)
    }

    func track(name: String) {
        wrapped.track(name: name)
    }

    func track(name: String, properties: [String: Any]?) {
        wrapped.track(name: name, properties: properties)
    }

    func track<P: Codable>(name: String, properties: P?) {
        wrapped.track(name: name, properties: properties)
    }

    func track(name: String, properties: [String: Any]?, deviceToken: String) {
        wrapped.track(name: name, properties: properties, deviceToken: deviceToken)
    }

    func screen(title: String, category: String?) {
        wrapped.screen(title: title, category: category)
    }

    func screen(title: String, category: String?, properties: [String: Any]?) {
        wrapped.screen(title: title, category: category, properties: properties)
    }

    func screen<P: Codable>(title: String, category: String?, properties: P?) {
        wrapped.screen(title: title, category: category, properties: properties)
    }

    func alias(newId: String) {
        wrapped.alias(newId: newId)
    }

    func reset() {
        record("reset")
        wrapped.reset()
    }

    func process(event: RawEvent) {
        if let hook = beforeFirstProcess {
            beforeFirstProcess = nil
            hook()
        }
        record("process")
        wrapped.process(event: event)
    }
}
