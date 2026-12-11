@testable import CioAnalytics
@testable import CioDataPipelinesMocks
@testable import CioDataPipelines
@testable import CioInternalCommon
import Foundation
@testable import SharedTests
import XCTest

class DataPipelinePushSetupStatusTests: IntegrationTest {
    private var outputReader: OutputReaderPlugin!

    private let deviceAttributesMock = DeviceAttributesProviderMock()

    private var eventBusHandler: EventBusHandler {
        diGraphShared.eventBusHandler
    }

    override func setUpDependencies() {
        super.setUpDependencies()

        mockCollection.add(mocks: [deviceAttributesMock])

        deviceAttributesMock.getDefaultDeviceAttributesClosure = { $0(["push_enabled": "true"]) }
        diGraphShared.override(value: deviceAttributesMock, forType: DeviceAttributesProvider.self)
    }

    override func setUp() {
        super.setUp(modifySdkConfig: nil)
        outputReader = (customerIO.add(plugin: OutputReaderPlugin()) as? OutputReaderPlugin)
    }

    private func storePushSetupStatus(_ status: PushSetupStatus?) {
        var globalDataStore = diGraphShared.globalDataStore
        globalDataStore.pushSetupStatus = status
    }

    private var pushSetupFailedEvents: [TrackEvent] {
        outputReader.events
            .compactMap { $0 as? TrackEvent }
            .filter { $0.event == "Push Setup Failed" }
    }

    // MARK: - Device update attributes

    func test_registerDeviceToken_givenStatusOk_expectStatusWithEmptyReasonAndDetail() {
        storePushSetupStatus(.ok)

        customerIO.registerDeviceToken(String.random)

        let properties = outputReader.deviceUpdateEvents.last?.properties
        XCTAssertEqual(properties?["cio_push_setup_status"]?.stringValue, "ok")
        XCTAssertEqual(properties?["cio_push_setup_reason"]?.stringValue, "")
        XCTAssertEqual(properties?["cio_push_setup_detail"]?.stringValue, "")
        XCTAssertEqual(properties?["push_enabled"]?.stringValue, "true")
    }

    func test_registerDeviceToken_givenStatusNoToken_expectStatusReasonAndDetail() {
        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))

        customerIO.registerDeviceToken(String.random)

        let properties = outputReader.deviceUpdateEvents.last?.properties
        XCTAssertEqual(properties?["cio_push_setup_status"]?.stringValue, "no_token")
        XCTAssertEqual(properties?["cio_push_setup_reason"]?.stringValue, "missing_push_entitlement")
        XCTAssertEqual(properties?["cio_push_setup_detail"]?.stringValue, "NSCocoaErrorDomain:3000")
    }

    func test_registerDeviceToken_givenNoStatus_expectNoStatusAttributes() {
        customerIO.registerDeviceToken(String.random)

        let properties = outputReader.deviceUpdateEvents.last?.properties
        XCTAssertNotNil(properties)
        XCTAssertNil(properties?["cio_push_setup_status"])
        XCTAssertNil(properties?["cio_push_setup_reason"])
        XCTAssertNil(properties?["cio_push_setup_detail"])
    }

    // MARK: - Status changed

    func test_statusChanged_givenTokenAndIdentified_expectOneDeviceUpdateWithNewStatus() async {
        let givenToken = String.random
        customerIO.identify(userId: String.random)
        customerIO.registerDeviceToken(givenToken)
        outputReader.resetPlugin()

        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        await eventBusHandler.postEventAndWait(PushSetupStatusChangedEvent())

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.deviceToken, givenToken)
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.properties?["cio_push_setup_status"]?.stringValue, "no_token")
        XCTAssertTrue(pushSetupFailedEvents.isEmpty)
    }

    func test_statusChanged_givenRecoveryToOk_expectDeviceUpdateClearingReasonAndDetail() async {
        customerIO.identify(userId: String.random)
        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        customerIO.registerDeviceToken(String.random)
        outputReader.resetPlugin()

        storePushSetupStatus(.ok)
        await eventBusHandler.postEventAndWait(PushSetupStatusChangedEvent())

        let properties = outputReader.deviceUpdateEvents.last?.properties
        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
        XCTAssertEqual(properties?["cio_push_setup_status"]?.stringValue, "ok")
        XCTAssertEqual(properties?["cio_push_setup_reason"]?.stringValue, "")
        XCTAssertEqual(properties?["cio_push_setup_detail"]?.stringValue, "")
    }

    func test_statusChanged_givenTokenAndAnonymous_expectNothingSent() async {
        customerIO.registerDeviceToken(String.random)
        outputReader.resetPlugin()

        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        await eventBusHandler.postEventAndWait(PushSetupStatusChangedEvent())

        XCTAssertTrue(outputReader.events.isEmpty)
    }

    func test_statusChanged_givenNoTokenAndFailure_expectProfileEventWithStatus() async {
        customerIO.identify(userId: String.random)
        outputReader.resetPlugin()

        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        await eventBusHandler.postEventAndWait(PushSetupStatusChangedEvent())

        XCTAssertEqual(pushSetupFailedEvents.count, 1)
        let properties = pushSetupFailedEvents.last?.properties
        XCTAssertEqual(properties?["cio_push_setup_status"]?.stringValue, "no_token")
        XCTAssertEqual(properties?["cio_push_setup_reason"]?.stringValue, "missing_push_entitlement")
        XCTAssertEqual(properties?["cio_push_setup_detail"]?.stringValue, "NSCocoaErrorDomain:3000")
        XCTAssertEqual(properties?["platform"]?.stringValue, "ios")
        XCTAssertTrue(outputReader.deviceUpdateEvents.isEmpty)
    }

    func test_statusChanged_givenNoTokenAndOk_expectNothingSent() async {
        customerIO.identify(userId: String.random)
        outputReader.resetPlugin()

        storePushSetupStatus(.ok)
        await eventBusHandler.postEventAndWait(PushSetupStatusChangedEvent())

        XCTAssertTrue(outputReader.events.isEmpty)
    }

    // MARK: - Logout

    func test_clearIdentify_givenNoToken_expectStatusForgotten() {
        customerIO.identify(userId: String.random)
        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))

        customerIO.clearIdentify()

        XCTAssertNil(diGraphShared.globalDataStore.pushSetupStatus)
    }

    func test_clearIdentify_givenToken_expectStatusKept() {
        customerIO.identify(userId: String.random)
        customerIO.registerDeviceToken(String.random)
        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))

        customerIO.clearIdentify()

        XCTAssertEqual(diGraphShared.globalDataStore.pushSetupStatus, .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
    }

    // MARK: - Profile switch

    func test_identifyOtherProfile_givenNoToken_expectStatusForgotten() {
        customerIO.identify(userId: String.random)
        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))

        customerIO.identify(userId: String.random)

        XCTAssertNil(diGraphShared.globalDataStore.pushSetupStatus)
    }

    func test_identifyOtherProfile_givenToken_expectStatusKeptOnNewProfileDevice() {
        customerIO.identify(userId: String.random)
        customerIO.registerDeviceToken(String.random)
        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        outputReader.resetPlugin()

        customerIO.identify(userId: String.random)

        XCTAssertEqual(diGraphShared.globalDataStore.pushSetupStatus, .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.properties?["cio_push_setup_status"]?.stringValue, "no_token")
    }

    func test_identifySameProfileAgain_givenNoToken_expectStatusKept() {
        let userId = String.random
        customerIO.identify(userId: userId)
        storePushSetupStatus(.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))

        customerIO.identify(userId: userId, traits: ["plan": "pro"])

        XCTAssertNotNil(diGraphShared.globalDataStore.pushSetupStatus)
    }
}
