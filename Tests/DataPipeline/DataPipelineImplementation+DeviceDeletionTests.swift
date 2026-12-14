@testable import CioAnalytics
@testable import CioDataPipelinesMocks
@testable import CioDataPipelines
@testable import CioInternalCommon
import Foundation
@testable import SharedTests
import XCTest

class DataPipelineDeviceDeletionTests: IntegrationTest {
    private var outputReader: OutputReaderPlugin!

    private let deviceAttributesMock = DeviceAttributesProviderMock()
    // When set, attribute reads finish only when the test runs them, as reads are async in the app
    private let defersDeviceAttributes = Synchronized(false)
    private let pendingDeviceAttributes = Synchronized<[() -> Void]>([])

    override func setUpDependencies() {
        super.setUpDependencies()

        mockCollection.add(mocks: [deviceAttributesMock])

        let defers = defersDeviceAttributes
        let pending = pendingDeviceAttributes
        deviceAttributesMock.getDefaultDeviceAttributesClosure = { onComplete in
            let complete = { onComplete(["push_enabled": "true"]) }
            if defers.wrappedValue {
                pending.mutating { $0.append(complete) }
            } else {
                complete()
            }
        }
        diGraphShared.override(value: deviceAttributesMock, forType: DeviceAttributesProvider.self)
    }

    override func setUp() {
        super.setUp(modifySdkConfig: nil)
        outputReader = (customerIO.add(plugin: OutputReaderPlugin()) as? OutputReaderPlugin)

        customerIO.identify(userId: String.random)
        customerIO.registerDeviceToken(String.random)
        defersDeviceAttributes.wrappedValue = true
    }

    private func finishLoadingDeviceAttributes() {
        defersDeviceAttributes.wrappedValue = false
        pendingDeviceAttributes.atomicSetAndFetch([]).forEach { $0() }
    }

    func test_deleteDeviceToken_givenDeviceUpdateLoading_expectUpdateDropped() {
        customerIO.setDeviceAttributes(["plan": "basic"])
        outputReader.resetPlugin()

        customerIO.deleteDeviceToken()
        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceDeleteEvents.count, 1)
        XCTAssertTrue(outputReader.deviceUpdateEvents.isEmpty)
    }

    func test_clearIdentify_givenDeviceUpdateLoading_expectUpdateDropped() {
        customerIO.setDeviceAttributes(["plan": "basic"])
        outputReader.resetPlugin()

        customerIO.clearIdentify()
        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceDeleteEvents.count, 1)
        XCTAssertTrue(outputReader.deviceUpdateEvents.isEmpty)
    }

    func test_clearIdentify_givenPushSetupStatusUpdateLoading_expectUpdateDropped() async {
        var globalDataStore = diGraphShared.globalDataStore
        globalDataStore.pushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")
        await diGraphShared.eventBusHandler.postEventAndWait(PushSetupStatusChangedEvent())
        outputReader.resetPlugin()

        customerIO.clearIdentify()
        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceDeleteEvents.count, 1)
        XCTAssertTrue(outputReader.deviceUpdateEvents.isEmpty)
    }

    func test_identifyOtherProfile_givenDeviceUpdateLoading_expectOnlyNewProfileUpdate() {
        let newProfile = String.random
        customerIO.setDeviceAttributes(["plan": "basic"])
        outputReader.resetPlugin()

        customerIO.identify(userId: newProfile)
        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceDeleteEvents.count, 1)
        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [newProfile])
    }

    func test_deleteDeviceToken_givenDeviceUpdateStartedAfter_expectUpdateSent() {
        customerIO.deleteDeviceToken()
        customerIO.setDeviceAttributes(["plan": "basic"])
        outputReader.resetPlugin()

        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
    }
}
