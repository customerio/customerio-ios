@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@_spi(Internal) @testable import CioMessagingPush
import Foundation
import SharedTests
import XCTest

class MessagingPushDeviceTokenTest: UnitTest {
    private let eventBusHandlerMock = EventBusHandlerMock()
    private let globalDataStoreMock = GlobalDataStoreMock()

    override func setUpDependencies() {
        super.setUpDependencies()

        mockCollection.add(mocks: [eventBusHandlerMock, globalDataStoreMock])

        diGraphShared.override(value: eventBusHandlerMock, forType: EventBusHandler.self)
        diGraphShared.override(value: globalDataStoreMock, forType: GlobalDataStore.self)
    }

    private var postedRegisterEvents: [RegisterDeviceTokenEvent] {
        eventBusHandlerMock.postEventReceivedInvocations.compactMap { $0 as? RegisterDeviceTokenEvent }
    }

    private var postedSetupStatusEvents: [PushSetupStatusChangedEvent] {
        eventBusHandlerMock.postEventReceivedInvocations.compactMap { $0 as? PushSetupStatusChangedEvent }
    }

    private let missingEntitlementError = NSError(domain: NSCocoaErrorDomain, code: 3000)

    func test_registerDeviceToken_givenType_expectEventWithType() {
        MessagingPush.shared.registerDeviceToken("fid-value", tokenType: .fid)

        XCTAssertEqual(postedRegisterEvents.count, 1)
        XCTAssertEqual(postedRegisterEvents.first?.token, "fid-value")
        XCTAssertEqual(postedRegisterEvents.first?.tokenType, .fid)
    }

    func test_registerDeviceToken_givenNoType_expectEventWithoutType() {
        MessagingPush.shared.registerDeviceToken("customer-token")

        XCTAssertEqual(postedRegisterEvents.count, 1)
        XCTAssertNil(postedRegisterEvents.first?.tokenType)
    }

    func test_registerDeviceToken_givenStoredTokenAndType_expectSkipped() {
        globalDataStoreMock.underlyingPushDeviceToken = "fcm-token"
        globalDataStoreMock.underlyingPushDeviceTokenType = .token

        MessagingPush.shared.registerDeviceToken("fcm-token", tokenType: .token)
        MessagingPush.shared.registerDeviceToken("fcm-token")

        XCTAssertTrue(postedRegisterEvents.isEmpty)
    }

    func test_registerDeviceToken_givenStoredTokenWithoutType_expectRegisteredWithType() {
        // e.g. a token stored by an SDK version that didn't save types
        globalDataStoreMock.underlyingPushDeviceToken = "fcm-token"

        MessagingPush.shared.registerDeviceToken("fcm-token", tokenType: .token)

        XCTAssertEqual(postedRegisterEvents.count, 1)
        XCTAssertEqual(postedRegisterEvents.first?.tokenType, .token)
    }

    func test_registerDeviceToken_givenModuleNotInitialized_expectTokenAndTypeStored() {
        MessagingPush.shared._implementation = nil

        MessagingPush.shared.registerDeviceToken("fid-value", tokenType: .fid)

        XCTAssertTrue(postedRegisterEvents.isEmpty)
        XCTAssertEqual(globalDataStoreMock.underlyingPushDeviceToken, "fid-value")
        XCTAssertEqual(globalDataStoreMock.underlyingPushDeviceTokenType, .fid)
    }

    // MARK: - Push setup status

    func test_registerDeviceToken_givenNewToken_expectStatusOkWithoutStatusEvent() {
        MessagingPush.shared.registerDeviceToken("apns-token")

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertEqual(postedRegisterEvents.count, 1)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_registerDeviceToken_givenStoredTokenAndStatusChanged_expectStatusEvent() {
        globalDataStoreMock.underlyingPushDeviceToken = "apns-token"
        globalDataStoreMock.underlyingPushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")

        MessagingPush.shared.registerDeviceToken("apns-token")

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(postedRegisterEvents.isEmpty)
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_registerDeviceToken_givenStoredTokenAndNoStatus_expectOkSavedForNextDeviceUpdate() {
        // e.g. the first launch after an upgrade; the next device update carries it, at the latest the next launch's
        globalDataStoreMock.underlyingPushDeviceToken = "apns-token"

        MessagingPush.shared.registerDeviceToken("apns-token")

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(eventBusHandlerMock.postEventReceivedInvocations.isEmpty)
    }

    func test_registerDeviceToken_givenBlankToken_expectStatusKept() {
        globalDataStoreMock.underlyingPushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")

        MessagingPush.shared.registerDeviceToken(" ")

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_registerDeviceToken_givenStoredTokenAndStatusOk_expectNoEvents() {
        globalDataStoreMock.underlyingPushDeviceToken = "apns-token"
        globalDataStoreMock.underlyingPushSetupStatus = .ok

        MessagingPush.shared.registerDeviceToken("apns-token")

        XCTAssertTrue(eventBusHandlerMock.postEventReceivedInvocations.isEmpty)
    }

    func test_didFailToRegister_givenNewFailure_expectNoTokenStatusAndStatusEvent() {
        MessagingPush.shared.didFailToRegisterForRemoteNotifications(error: missingEntitlementError)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_didFailToRegister_givenSameFailureAgain_expectOneStatusEvent() {
        MessagingPush.shared.didFailToRegisterForRemoteNotifications(error: missingEntitlementError)
        MessagingPush.shared.didFailToRegisterForRemoteNotifications(error: missingEntitlementError)

        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_didFailToRegister_givenTokenThenFailure_expectStatusChangedToNoToken() {
        MessagingPush.shared.registerDeviceToken("apns-token")
        MessagingPush.shared.didFailToRegisterForRemoteNotifications(error: missingEntitlementError)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_reportPushSetupFailure_givenStoredTokenAndServiceUnavailable_expectNothingSentAndOkKept() {
        globalDataStoreMock.underlyingPushDeviceToken = "fcm-token"
        globalDataStoreMock.underlyingPushSetupStatus = .ok

        MessagingPush.shared.reportPushSetupFailure(.noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009"))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_reportPushSetupFailure_givenNoStoredTokenAndServiceUnavailable_expectStatusSent() {
        let failure = PushSetupStatus.noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009")

        MessagingPush.shared.reportPushSetupFailure(failure)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, failure)
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_reportPushSetupFailure_givenStoredTokenAndSetupFailure_expectStatusSent() {
        globalDataStoreMock.underlyingPushDeviceToken = "fcm-token"
        globalDataStoreMock.underlyingPushSetupStatus = .ok
        let failure = PushSetupStatus.noToken(reason: .fcmAuthFailed, detail: "com.google.fcm:0:AUTHENTICATION_FAILED")

        MessagingPush.shared.reportPushSetupFailure(failure)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, failure)
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_reportPushSetupFailure_givenConfigFailureThenOutage_expectConfigFailureKeptAndNothingSent() {
        for configFailure in [PushSetupStatus.noToken(reason: .firebaseBadConfig, detail: "com.firebase.installations:0:400"), .noToken(reason: .firebaseNotConfigured, detail: "")] {
            globalDataStoreMock.underlyingPushSetupStatus = configFailure
            eventBusHandlerMock.resetMock()

            // e.g. Firebase's backoff after rejecting the config
            MessagingPush.shared.reportPushSetupFailure(.noToken(reason: .serviceUnavailable, detail: "com.firebase.installations:2"))

            XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, configFailure)
            XCTAssertTrue(postedSetupStatusEvents.isEmpty)
        }
    }

    func test_reportPushSetupFailure_givenConfigFailureThenOtherFailureOrOk_expectReplaced() {
        let configFailure = PushSetupStatus.noToken(reason: .firebaseBadConfig, detail: "com.firebase.installations:0:400")
        globalDataStoreMock.underlyingPushSetupStatus = configFailure
        let otherFailure = PushSetupStatus.noToken(reason: .fcmAuthFailed, detail: "com.google.fcm:0:AUTHENTICATION_FAILED")

        MessagingPush.shared.reportPushSetupFailure(otherFailure)
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, otherFailure)
        XCTAssertEqual(postedSetupStatusEvents.count, 1)

        globalDataStoreMock.underlyingPushSetupStatus = configFailure
        globalDataStoreMock.underlyingPushDeviceToken = "fcm-token"
        MessagingPush.shared.registerDeviceToken("fcm-token")
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertEqual(postedSetupStatusEvents.count, 2)
    }

    func test_reportPushSetupFailure_givenOtherFailureThenOutage_expectOutageSent() {
        globalDataStoreMock.underlyingPushSetupStatus = .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:501")
        let outage = PushSetupStatus.noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009")

        MessagingPush.shared.reportPushSetupFailure(outage)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, outage)
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_didFailToRegister_givenNetworkErrors_expectStatusKeptAndNoEvent() {
        globalDataStoreMock.underlyingPushSetupStatus = .ok
        let transientErrors = [
            NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet),
            NSError(domain: NSURLErrorDomain, code: NSURLErrorTimedOut),
            NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotFindHost)
        ]

        for error in transientErrors {
            MessagingPush.shared.didFailToRegisterForRemoteNotifications(error: error)
        }

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }
}
