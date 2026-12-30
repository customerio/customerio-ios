@testable import CioAnalytics
@testable import CioDataPipelinesMocks
@testable import CioDataPipelines
@testable import CioInternalCommon
import Foundation
@testable import SharedTests
import XCTest

/// Registering a token that this process already sent, for the current profile and with the same attributes, sends
/// no second device update. Everything that changes what the device update would say still sends one.
class DataPipelineAlreadySentTokenTests: IntegrationTest {
    private var outputReader: OutputReaderPlugin!

    private let deviceAttributesMock = DeviceAttributesProviderMock()
    private let pushEnabled = Synchronized("true")
    // When set, attribute reads finish only when the test runs them, as reads are async in the app
    private let defersDeviceAttributes = Synchronized(false)
    private let pendingDeviceAttributes = Synchronized<[() -> Void]>([])

    private let token = "token-a"
    private let otherToken = "token-b"
    private let userA = "user-a"
    private let userB = "user-b"

    override func setUpDependencies() {
        super.setUpDependencies()

        mockCollection.add(mocks: [deviceAttributesMock])

        let pushEnabled = pushEnabled
        let defers = defersDeviceAttributes
        let pending = pendingDeviceAttributes
        deviceAttributesMock.getDefaultDeviceAttributesClosure = { onComplete in
            let complete = { onComplete(["push_enabled": pushEnabled.wrappedValue]) }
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
    }

    private var dataPipelineImplementation: DataPipelineImplementation {
        customerIO.implementation as! DataPipelineImplementation // swiftlint:disable:this force_cast
    }

    private func finishLoadingDeviceAttributes(newestFirst: Bool = false) {
        defersDeviceAttributes.wrappedValue = false
        let pending = pendingDeviceAttributes.atomicSetAndFetch([])
        (newestFirst ? Array(pending.reversed()) : pending).forEach { $0() }
    }

    // MARK: - Same registration again

    func test_registerDeviceToken_givenSameTokenAgain_expectOneDeviceUpdate() {
        customerIO.registerDeviceToken(token)
        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
    }

    func test_registerDeviceToken_givenSameTokenBeforeAttributesLoad_expectOneDeviceUpdate() {
        defersDeviceAttributes.wrappedValue = true

        customerIO.registerDeviceToken(token)
        customerIO.registerDeviceToken(token)
        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
    }

    func test_registerDeviceToken_givenSameTokenBeforeAttributesLoadNewestFirst_expectOneDeviceUpdate() {
        defersDeviceAttributes.wrappedValue = true

        customerIO.registerDeviceToken(token)
        customerIO.registerDeviceToken(token)
        finishLoadingDeviceAttributes(newestFirst: true)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
    }

    // The usual login: identify, then the app forwards the token it already registered
    func test_identifyThenRegisterSameToken_givenAttributesLoadInOrder_expectOneDeviceUpdateForProfile() {
        customerIO.registerDeviceToken(token)
        defersDeviceAttributes.wrappedValue = true

        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)
        finishLoadingDeviceAttributes()

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [nil, userA])
    }

    func test_identifyThenRegisterSameToken_givenRegistrationAttributesLoadFirst_expectOneDeviceUpdateForProfile() {
        customerIO.registerDeviceToken(token)
        defersDeviceAttributes.wrappedValue = true

        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)
        finishLoadingDeviceAttributes(newestFirst: true)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [nil, userA])
    }

    func test_registerDeviceToken_givenTypedTokenThenAppRegistersIt_expectOneDeviceUpdateAndTypeKept() {
        // e.g. the SDK fetched the token from Firebase, then the app forwards the same token
        dataPipelineImplementation.registerDeviceToken(token, tokenType: .fid)
        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
        XCTAssertEqual(globalDataStore.pushDeviceTokenType, .fid)
    }

    // MARK: - Changes that still send

    func test_registerDeviceToken_givenSameTokenWithAnotherType_expectDeviceUpdateWithNewType() {
        dataPipelineImplementation.registerDeviceToken(token, tokenType: .token)
        dataPipelineImplementation.registerDeviceToken(token, tokenType: .fid)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 2)
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.properties?["cio_token_type"]?.stringValue, "fid")
    }

    func test_registerDeviceToken_givenUntypedTokenThenItsType_expectDeviceUpdateWithType() {
        customerIO.registerDeviceToken(token)
        dataPipelineImplementation.registerDeviceToken(token, tokenType: .token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 2)
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.properties?["cio_token_type"]?.stringValue, "token")
    }

    func test_registerDeviceToken_givenDifferentToken_expectOldDeviceDeletedAndNewOneSent() {
        customerIO.registerDeviceToken(token)
        customerIO.registerDeviceToken(otherToken)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.deviceToken), [token, otherToken])
        XCTAssertEqual(outputReader.deviceDeleteEvents.map(\.deviceToken), [token])
    }

    func test_registerDeviceToken_givenTokenRotatedBackToFirst_expectEachSent() {
        customerIO.registerDeviceToken(token)
        customerIO.registerDeviceToken(otherToken)
        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.deviceToken), [token, otherToken, token])
    }

    func test_registerDeviceToken_givenPushPermissionChanged_expectDeviceUpdateWithNewValue() {
        customerIO.registerDeviceToken(token)
        pushEnabled.wrappedValue = "false"

        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 2)
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.properties?["push_enabled"]?.stringValue, "false")
    }

    func test_registerDeviceToken_givenPushSetupStatusChanged_expectDeviceUpdateWithStatus() {
        customerIO.registerDeviceToken(token)
        var store = globalDataStore
        store.pushSetupStatus = .ok

        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 2)
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.properties?["cio_push_setup_status"]?.stringValue, "ok")
    }

    func test_registerDeviceToken_givenStoredTokenNotSentInThisProcess_expectDeviceUpdate() {
        // Stored by an earlier launch: this process hasn't sent it, so the first registration refreshes the device
        var store = globalDataStore
        store.savePushDeviceToken(token, type: .token)

        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 1)
        XCTAssertEqual(outputReader.deviceUpdateEvents.last?.properties?["cio_token_type"]?.stringValue, "token")
    }

    // MARK: - Profiles

    func test_registerDeviceToken_givenSentAnonymouslyThenIdentified_expectProfileDeviceUpdateAndNoRepeat() {
        customerIO.registerDeviceToken(token)
        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [nil, userA])
    }

    func test_registerDeviceToken_givenProfileSwitch_expectSwitchSendsAndRegistrationDoesNotRepeat() {
        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)
        customerIO.identify(userId: userB)
        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [userA, userB])
        XCTAssertEqual(outputReader.deviceDeleteEvents.count, 1)
    }

    func test_registerDeviceToken_givenSignedOut_expectDeviceUpdateForAnonymousProfile() {
        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)
        customerIO.clearIdentify()

        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [userA, nil])
    }

    func test_registerDeviceToken_givenReset_expectOneDeviceUpdateForNewAnonymousProfile() {
        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)
        customerIO.reset()

        customerIO.registerDeviceToken(token)
        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [userA, nil])
    }

    func test_identify_givenSignedOutThenSameProfileAgain_expectDeviceUpdateForProfile() {
        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)
        customerIO.clearIdentify()

        customerIO.identify(userId: userA)
        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.map(\.userId), [userA, userA])
    }

    func test_registerDeviceToken_givenDeviceDeleted_expectDeviceSentAgain() {
        customerIO.registerDeviceToken(token)
        customerIO.deleteDeviceToken()

        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 2)
    }

    // MARK: - Device attributes

    func test_registerDeviceToken_givenDeviceAttributesSetSinceRegistration_expectNoRepeat() {
        customerIO.registerDeviceToken(token)
        customerIO.setDeviceAttributes(["color": "blue"])

        customerIO.registerDeviceToken(token)

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 2)
    }

    func test_setDeviceAttributes_givenTokenAlreadySent_expectDeviceUpdateEachTime() {
        customerIO.registerDeviceToken(token)

        customerIO.setDeviceAttributes(["color": "blue"])
        customerIO.setDeviceAttributes(["color": "blue"])

        XCTAssertEqual(outputReader.deviceUpdateEvents.count, 3)
    }
}
