@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@_spi(Internal) @testable import CioMessagingPush
@testable import CioMessagingPushFCM
@testable import CioMessagingPushMocks
import SharedTests
import UIKit
import XCTest

// Swizzling changes a class for the rest of the process, so this class is used by one test only.
private class AppDelegateWithDidFailToRegister: NSObject, UIApplicationDelegate {
    var receivedErrorCount = 0

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        receivedErrorCount += 1
    }
}

class MessagingPushFCMPushSetupStatusTests: XCTestCase {
    private let globalDataStoreMock = GlobalDataStoreMock()
    private let eventBusHandlerMock = EventBusHandlerMock()
    private var firebaseService: MockFirebaseService!
    private var retryDelays: [TimeInterval] = []
    private let defaultScheduleRetry = MessagingPushFCM.shared.scheduleRetry
    private let offline = NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet)

    override func setUp() {
        super.setUp()

        DIGraphShared.shared.override(value: eventBusHandlerMock, forType: EventBusHandler.self)
        DIGraphShared.shared.override(value: globalDataStoreMock, forType: GlobalDataStore.self)
        MessagingPush.setUpSharedInstanceForUnitTest(
            implementation: MessagingPushInstanceMock(),
            diGraphShared: DIGraphShared.shared,
            config: MessagingPushConfigBuilder().build()
        )

        firebaseService = MockFirebaseService()
        MessagingPushFCM.shared.firebaseService = firebaseService
        MessagingPushFCM.shared.scheduleRetry = { [weak self] delay, retry in
            self?.retryDelays.append(delay)
            retry()
        }
    }

    override func tearDown() {
        MessagingPushFCM.shared.scheduleRetry = defaultScheduleRetry
        MessagingPushFCM.shared.firebaseService = nil
        MessagingPush.resetTestEnvironment()
        DIGraphShared.shared.reset()

        super.tearDown()
    }

    private var postedSetupStatusEvents: [PushSetupStatusChangedEvent] {
        eventBusHandlerMock.postEventReceivedInvocations.compactMap { $0 as? PushSetupStatusChangedEvent }
    }

    func test_fetchToken_givenFirebaseError_expectTokenFetchFailedWithDetail() {
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        firebaseService.mockTokenCompletion?(nil, NSError(domain: "com.google.fcm", code: 501))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:501"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_fetchToken_givenOfflineThenOnline_expectRetriedAndNoStatusSaved() {
        var fetched: [String] = []
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { token, _ in fetched.append(token) }

        firebaseService.mockTokenCompletion?(nil, offline)
        firebaseService.mockTokenCompletion?(nil, offline)
        firebaseService.simulateTokenSuccess("fcm-token")

        XCTAssertEqual(firebaseService.fetchTokenCallCount, 3)
        XCTAssertEqual(retryDelays, [30, 60])
        XCTAssertEqual(fetched, ["fcm-token"])
        XCTAssertNil(globalDataStoreMock.underlyingPushSetupStatus)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_fetchToken_givenOfflineThroughEveryRetry_expectNoTokenReportedOnce() {
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        for _ in 0 ..< 3 {
            firebaseService.mockTokenCompletion?(nil, offline)
            XCTAssertNil(globalDataStoreMock.underlyingPushSetupStatus)
        }
        firebaseService.mockTokenCompletion?(nil, offline)

        XCTAssertEqual(firebaseService.fetchTokenCallCount, 4)
        XCTAssertEqual(retryDelays, [30, 60, 120])
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_fetchToken_givenTokenRegisteredWhileRetryPending_expectRetryDroppedAndOkKept() {
        var pendingRetries: [() -> Void] = []
        MessagingPushFCM.shared.scheduleRetry = { _, retry in pendingRetries.append(retry) }
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, offline)

        MessagingPushFCM.shared.messaging("", didReceiveRegistrationToken: "fcm-token")
        pendingRetries.forEach { $0() }

        XCTAssertEqual(firebaseService.fetchTokenCallCount, 1)
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_fetchToken_givenAppRegistersTokenWhileRetryPending_expectRetryDropped() {
        var pendingRetries: [() -> Void] = []
        MessagingPushFCM.shared.scheduleRetry = { _, retry in pendingRetries.append(retry) }
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, offline)

        MessagingPushFCM.shared.registerDeviceToken(fcmToken: "fcm-token")
        pendingRetries.forEach { $0() }

        XCTAssertEqual(firebaseService.fetchTokenCallCount, 1)
    }

    func test_fetchToken_givenBlankTokenWhileRetryPending_expectRetried() {
        var pendingRetries: [() -> Void] = []
        MessagingPushFCM.shared.scheduleRetry = { _, retry in pendingRetries.append(retry) }
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, offline)

        MessagingPushFCM.shared.registerDeviceToken(fcmToken: " ")
        pendingRetries.forEach { $0() }

        XCTAssertEqual(firebaseService.fetchTokenCallCount, 2)
    }

    func test_fetchToken_givenTokenRegisteredBeforeFetchFails_expectFailureDropped() {
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        MessagingPushFCM.shared.messaging("", didReceiveRegistrationToken: "fcm-token")
        firebaseService.mockTokenCompletion?(nil, NSError(domain: "com.google.fcm", code: 501))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_fetchInstallationId_givenServerUnreachableThenFid_expectRetriedAndNoStatusSaved() {
        firebaseService.mockIsInstallationIdEnabled = true
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        firebaseService.simulateInstallationIdError(NSError(domain: "com.firebase.installations", code: 2))
        firebaseService.simulateInstallationIdSuccess("fid-value")

        XCTAssertEqual(firebaseService.fetchInstallationIdCallCount, 2)
        XCTAssertNil(globalDataStoreMock.underlyingPushSetupStatus)
    }

    func test_fetchInstallationId_givenBadConfig_expectFirebaseBadConfig() {
        firebaseService.mockIsInstallationIdEnabled = true
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        firebaseService.simulateInstallationIdError(NSError(domain: "com.firebase.installations", code: 3))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .firebaseBadConfig, detail: "com.firebase.installations:3"))
        XCTAssertTrue(retryDelays.isEmpty)
    }

    func test_didReceiveRegistrationToken_givenNoApnsToken_expectFailureKept() {
        // e.g. Firebase re-sending its cached token on launch after APNs registration failed
        let failure = PushSetupStatus.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")
        globalDataStoreMock.underlyingPushSetupStatus = failure
        globalDataStoreMock.underlyingPushDeviceToken = "cached-token"
        globalDataStoreMock.underlyingPushDeviceTokenType = .token

        MessagingPushFCM.shared.messaging("", didReceiveRegistrationToken: "cached-token")
        MessagingPushFCM.shared.registerDeviceToken(fcmToken: "cached-token")

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, failure)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_didReceiveRegistrationToken_givenApnsToken_expectStatusOk() {
        globalDataStoreMock.underlyingPushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")
        globalDataStoreMock.underlyingPushDeviceToken = "fcm-token"
        globalDataStoreMock.underlyingPushDeviceTokenType = .token
        firebaseService.apnsToken = Data([0x01])

        MessagingPushFCM.shared.messaging("", didReceiveRegistrationToken: "fcm-token")

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_registerDeviceToken_givenNilFcmToken_expectNothingReported() {
        globalDataStoreMock.underlyingPushSetupStatus = .ok

        MessagingPushFCM.shared.registerDeviceToken(fcmToken: nil)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
        XCTAssertTrue(retryDelays.isEmpty)
    }

    func test_didReceiveRegistrationToken_givenNilAfterTokenDeleteThenFetchError_expectOnlyFetchErrorReported() {
        globalDataStoreMock.underlyingPushSetupStatus = .ok

        // Firebase sends nil after deleteToken
        MessagingPushFCM.shared.messaging("", didReceiveRegistrationToken: nil)
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)

        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, NSError(domain: "com.google.fcm", code: 501))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:501"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_autoFetch_givenApnsRegistrationFails_expectAppCodeRunsAndFailureReported() {
        let appDelegate = AppDelegateWithDidFailToRegister()
        MessagingPushFCM.shared.swizzleDidRegisterForRemoteNotifications(of: appDelegate)

        // Through the protocol, as UIKit calls it, so the swizzled implementation runs
        let delegate: UIApplicationDelegate = appDelegate
        delegate.application?(UIApplication.shared, didFailToRegisterForRemoteNotificationsWithError: NSError(domain: NSCocoaErrorDomain, code: 3000))

        XCTAssertEqual(appDelegate.receivedErrorCount, 1)
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }
}
