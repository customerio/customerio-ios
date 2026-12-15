@testable import CioAnalytics
@testable import CioDataPipelinesMocks
@testable import CioDataPipelines
@testable import CioInternalCommon
import Foundation
@testable import SharedTests
import XCTest

// Records device event names from many threads; OutputReaderPlugin isn't thread-safe
private class DeviceEventRecorder: Plugin {
    let type = PluginType.after
    var analytics: Analytics?
    let deviceEvents = Synchronized<[String]>([])

    func execute<T>(event: T?) -> T? where T: RawEvent {
        if let name = (event as? TrackEvent)?.event, name.hasPrefix("Device ") {
            deviceEvents.mutating { $0.append(name) }
        }
        return event
    }
}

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

    func test_registerDeviceToken_givenNewTokenAfterLogout_expectDeviceUpdateSent() {
        defersDeviceAttributes.wrappedValue = false
        customerIO.clearIdentify()
        let newToken = String.random
        outputReader.resetPlugin()

        customerIO.registerDeviceToken(newToken)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.deviceToken), [newToken])
    }

    func test_identify_givenTokenAfterLogout_expectDeviceUpdateForNewProfile() {
        defersDeviceAttributes.wrappedValue = false
        customerIO.clearIdentify()
        let newProfile = String.random
        outputReader.resetPlugin()

        customerIO.identify(userId: newProfile)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [newProfile])
    }

    func test_deviceUpdatesAndDeletes_givenManyThreads_expectNoDeadlockAndDeleteLast() {
        let loadsFinished = expectation(description: "attribute loads finished")
        loadsFinished.expectedFulfillmentCount = 100
        // Loads finish on another thread, as reading notification settings does in the app
        deviceAttributesMock.getDefaultDeviceAttributesClosure = { onComplete in
            DispatchQueue.global().async {
                onComplete(["push_enabled": "true"])
                loadsFinished.fulfill()
            }
        }
        defersDeviceAttributes.wrappedValue = false
        customerIO.remove(plugin: outputReader)
        let recorder = DeviceEventRecorder()
        _ = customerIO.add(plugin: recorder)

        // Off the test thread, so a deadlock fails the wait instead of hanging the run
        let callsFinished = expectation(description: "calls finished")
        let customerIO: CustomerIO = customerIO
        DispatchQueue.global().async {
            DispatchQueue.concurrentPerform(iterations: 200) { index in
                if index.isMultiple(of: 2) {
                    customerIO.setDeviceAttributes(["index": index])
                } else {
                    customerIO.deleteDeviceToken()
                }
            }
            customerIO.deleteDeviceToken()
            callsFinished.fulfill()
        }
        wait(for: [callsFinished, loadsFinished], timeout: 10)

        XCTAssertEqual(recorder.deviceEvents.wrappedValue.last, "Device Deleted")
    }

    func test_deleteDeviceToken_givenDeviceUpdateStartedAfter_expectUpdateSent() {
        customerIO.deleteDeviceToken()
        customerIO.setDeviceAttributes(["plan": "basic"])
        outputReader.resetPlugin()

        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
    }
}
