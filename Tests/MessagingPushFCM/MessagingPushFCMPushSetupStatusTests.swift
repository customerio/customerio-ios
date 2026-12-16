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

// Shaped like Firebase's FIRInstallationsHTTPError: Installations' Unknown code, with the response as a property.
private class InstallationsHTTPError: NSError {
    @objc let HTTPResponse: HTTPURLResponse? // swiftlint:disable:this identifier_name

    init(statusCode: Int) {
        self.HTTPResponse = HTTPURLResponse(url: URL(string: "https://firebaseinstallations.googleapis.com")!, statusCode: statusCode, httpVersion: nil, headerFields: nil)
        super.init(domain: "com.firebase.installations", code: 0, userInfo: nil)
    }

    required init?(coder: NSCoder) {
        nil
    }
}

// An error class with a property of another name, which must not be read as the response
private class OtherPropertyError: NSError {
    @objc let response = "not a response"

    init() {
        super.init(domain: "com.firebase.installations", code: 0, userInfo: nil)
    }

    required init?(coder: NSCoder) {
        nil
    }
}

class MessagingPushFCMPushSetupStatusTests: XCTestCase {
    private let globalDataStoreMock = GlobalDataStoreMock()
    private let eventBusHandlerMock = EventBusHandlerMock()
    private let messagingPushInstanceMock = MessagingPushInstanceMock()
    private var firebaseService: MockFirebaseService!
    private var retryDelays: [TimeInterval] = []
    private let defaultScheduleRetry = MessagingPushFCM.shared.scheduleRetry
    private let offline = NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet)
    // How Installations passes a network failure: Unknown, with the URL error underneath
    private lazy var installationsOffline = NSError(domain: "com.firebase.installations", code: 0, userInfo: [NSUnderlyingErrorKey: offline])

    override func setUp() {
        super.setUp()

        DIGraphShared.shared.override(value: eventBusHandlerMock, forType: EventBusHandler.self)
        DIGraphShared.shared.override(value: globalDataStoreMock, forType: GlobalDataStore.self)
        MessagingPush.setUpSharedInstanceForUnitTest(
            implementation: messagingPushInstanceMock,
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

    // MARK: - Firebase errors

    private func serverError(_ reason: String) -> NSError {
        NSError(domain: "com.google.fcm", code: 0, userInfo: [NSLocalizedFailureReasonErrorKey: reason])
    }

    func test_didFailToGetPushToken_givenMissingApnsToken_expectApnsTokenMissing() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: NSError(domain: "com.google.fcm", code: 505))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .apnsTokenMissing, detail: "com.google.fcm:505"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_didFailToGetPushToken_givenServerAuthError_expectFcmAuthFailed() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: serverError("AUTHENTICATION_FAILED"))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .fcmAuthFailed, detail: "com.google.fcm:0:AUTHENTICATION_FAILED"))
    }

    func test_didFailToGetPushToken_givenOtherServerError_expectTokenFetchFailed() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: serverError("Empty response."))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:0"))
    }

    func test_didFailToGetPushToken_givenInstallationsErrorWithoutResponseOrCause_expectTokenFetchFailed() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: NSError(domain: "com.firebase.installations", code: 0))
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.firebase.installations:0"))

        MessagingPushFCM.shared.didFailToGetPushToken(error: OtherPropertyError())
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.firebase.installations:0"))
    }

    func test_didFailToGetPushToken_givenUnmappedServerErrorCode_expectCodeInDetail() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: serverError("TOO_MANY_REGISTRATIONS"))
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:0:TOO_MANY_REGISTRATIONS"))

        MessagingPushFCM.shared.didFailToGetPushToken(error: serverError("InternalServerError"))
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .serviceUnavailable, detail: "com.google.fcm:0:InternalServerError"))
    }

    // How FCM passes a failed FID registration, after its own retries for 5xx
    private func fidRegistrationError(statusCode: Int) -> NSError {
        let reason = "Server returned status code \(statusCode): {\"error\": {\"message\": \"user@example.com\"}}"
        return NSError(domain: "com.google.fcm", code: 0, userInfo: [NSLocalizedFailureReasonErrorKey: reason])
    }

    func test_didFailToGetPushToken_givenFidRegistrationServerError_expectServiceUnavailableWithStatusOnly() {
        XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(fidRegistrationError(statusCode: 503)))
        XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(fidRegistrationError(statusCode: 429)))

        MessagingPushFCM.shared.didFailToGetPushToken(error: fidRegistrationError(statusCode: 503))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .serviceUnavailable, detail: "com.google.fcm:0:503"))
    }

    func test_didFailToGetPushToken_givenFidRegistrationClientError_expectTokenFetchFailedWithStatusOnly() {
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(fidRegistrationError(statusCode: 400)))

        MessagingPushFCM.shared.didFailToGetPushToken(error: fidRegistrationError(statusCode: 400))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:0:400"))
    }

    func test_fetchInstallationId_givenOfflineThenFid_expectRetriedAndNoStatusSaved() {
        firebaseService.mockIsInstallationIdEnabled = true
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        firebaseService.simulateInstallationIdError(installationsOffline)
        firebaseService.simulateInstallationIdSuccess("fid-value")

        XCTAssertEqual(firebaseService.fetchInstallationIdCallCount, 2)
        XCTAssertEqual(retryDelays, [30])
        XCTAssertNil(globalDataStoreMock.underlyingPushSetupStatus)
    }

    func test_fetchToken_givenAppRegistersTokenThroughMessagingPushWhileRetryPending_expectRetryDroppedAndOkKept() {
        var pendingRetries: [() -> Void] = []
        MessagingPushFCM.shared.scheduleRetry = { _, retry in pendingRetries.append(retry) }
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, offline)

        MessagingPush.shared.registerDeviceToken("app-token")
        pendingRetries.forEach { $0() }

        XCTAssertEqual(firebaseService.fetchTokenCallCount, 1)
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
    }

    func test_didFailToGetPushToken_givenUnmappedError_expectTokenFetchFailedWithDetail() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: NSError(domain: "com.google.fcm", code: 501))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:501"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_didFailToGetPushToken_givenNoError_expectTokenFetchFailedWithoutDetail() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: nil)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: ""))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_didFailToGetPushToken_givenUntrustedCertificate_expectTokenFetchFailed() {
        MessagingPushFCM.shared.didFailToGetPushToken(error: NSError(domain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "NSURLErrorDomain:-1202"))
    }

    func test_didFailToGetPushToken_givenTransientError_expectServiceUnavailable() {
        let transientErrors = [
            offline,
            NSError(domain: "com.firebase.installations", code: 2),
            installationsOffline,
            InstallationsHTTPError(statusCode: 429),
            InstallationsHTTPError(statusCode: 503),
            NSError(domain: "com.google.fcm", code: 3),
            NSError(domain: "com.google.fcm", code: 4),
            NSError(domain: "com.google.fcm", code: 5),
            serverError("SERVICE_NOT_AVAILABLE"),
            serverError("INTERNAL_SERVER_ERROR"),
            serverError("InternalServerError"),
            serverError("TIMEOUT")
        ]

        for error in transientErrors {
            MessagingPushFCM.shared.didFailToGetPushToken(error: error)

            XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus?.reason, "service_unavailable", "\(error)")
        }
    }

    func test_didFailToGetPushToken_givenSetupErrorInTransientDomain_expectFirebaseBadConfig() {
        for statusCode in [400, 403, 404] {
            MessagingPushFCM.shared.didFailToGetPushToken(error: InstallationsHTTPError(statusCode: statusCode))

            XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .firebaseBadConfig, detail: "com.firebase.installations:0:\(statusCode)"), "\(statusCode)")
        }
        // Each status differs in its detail, so each is sent once
        XCTAssertEqual(postedSetupStatusEvents.count, 3)
    }

    func test_isTransientFirebaseError_givenTransientErrors_expectTrue() {
        XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(offline))
        XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(NSError(domain: "com.firebase.installations", code: 2)))
        XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(installationsOffline))
        for statusCode in [429, 500, 503, 599] {
            XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(InstallationsHTTPError(statusCode: statusCode)), "\(statusCode)")
        }
        for code in [3, 4, 5] {
            XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(NSError(domain: "com.google.fcm", code: code)), "\(code)")
        }
        for reason in ["SERVICE_NOT_AVAILABLE", "INTERNAL_SERVER_ERROR", "InternalServerError", "TIMEOUT"] {
            XCTAssertTrue(MessagingPushFCM.isTransientFirebaseError(serverError(reason)), reason)
        }
    }

    func test_isTransientFirebaseError_givenSetupOrUnknownErrors_expectFalse() {
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(serverError("AUTHENTICATION_FAILED")))
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(serverError("Empty response.")))
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(NSError(domain: "com.firebase.installations", code: 0)))
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(OtherPropertyError()))
        for statusCode in [400, 401, 403, 404] {
            XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(InstallationsHTTPError(statusCode: statusCode)), "\(statusCode)")
        }
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(NSError(domain: "com.firebase.installations", code: 0, userInfo: [NSUnderlyingErrorKey: NSError(domain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted)])))
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(NSError(domain: "com.google.fcm", code: 505)))
        XCTAssertFalse(MessagingPushFCM.isTransientFirebaseError(NSError(domain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted)))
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

    // Firebase makes a fetched token its current one before calling back, so the last fetch to finish has the current token.
    // Fetches only return different tokens when the APNs token changed between them.
    private func startRegisteringFetch(apnsToken: Data = Data([0x01])) -> ((String?, Error?) -> Void)? {
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: apnsToken) { token, type in
            MessagingPushFCM.shared.registerFirebaseDeviceToken(token, tokenType: type)
        }
        return firebaseService.mockTokenCompletion
    }

    func test_fetchToken_givenOlderThenNewerFetchSucceeds_expectNewerTokenRegisteredLast() {
        let olderFetch = startRegisteringFetch(apnsToken: Data([0x01]))
        let newerFetch = startRegisteringFetch(apnsToken: Data([0x02]))

        olderFetch?("first-token", nil)
        newerFetch?("current-token", nil)

        XCTAssertEqual(messagingPushInstanceMock.registerDeviceTokenReceivedInvocations.last, "current-token")
    }

    func test_fetchToken_givenNewerThenOlderFetchSucceeds_expectLastFinishedTokenRegisteredLast() {
        let olderFetch = startRegisteringFetch(apnsToken: Data([0x01]))
        let newerFetch = startRegisteringFetch(apnsToken: Data([0x02]))

        newerFetch?("first-token", nil)
        olderFetch?("current-token", nil)

        XCTAssertEqual(messagingPushInstanceMock.registerDeviceTokenReceivedInvocations.last, "current-token")
    }

    func test_fetchToken_givenDelegateTokenWhileFetchInFlight_expectFetchedTokenRegisteredLast() {
        let fetch = startRegisteringFetch()

        MessagingPushFCM.shared.messaging("", didReceiveRegistrationToken: "first-token")
        fetch?("current-token", nil)

        XCTAssertEqual(messagingPushInstanceMock.registerDeviceTokenReceivedInvocations.last, "current-token")
    }

    func test_fetchToken_givenNewerFetchFailedWhileOlderInFlight_expectOlderTokenRegistered() {
        let olderFetchCompletion = startRegisteringFetch()
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, NSError(domain: "com.google.fcm", code: 501))

        olderFetchCompletion?("fcm-token", nil)

        // A newer fetch's failure must not drop a token an older fetch returned
        XCTAssertEqual(messagingPushInstanceMock.registerDeviceTokenReceivedInvocations, ["fcm-token"])
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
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

    func test_fetchToken_givenNewerFetchWhileRetryPending_expectOnlyNewerRetried() {
        var pendingRetries: [() -> Void] = []
        MessagingPushFCM.shared.scheduleRetry = { _, retry in pendingRetries.append(retry) }
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, offline)
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        firebaseService.mockTokenCompletion?(nil, offline)

        pendingRetries.forEach { $0() }

        XCTAssertEqual(firebaseService.fetchTokenCallCount, 3)
    }

    func test_fetchToken_givenOlderFetchFailsAfterNewerStarts_expectOnlyNewerReported() {
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }
        let olderCompletion = firebaseService.mockTokenCompletion
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        olderCompletion?(nil, NSError(domain: "com.google.fcm", code: 501))
        XCTAssertNil(globalDataStoreMock.underlyingPushSetupStatus)

        firebaseService.mockTokenCompletion?(nil, NSError(domain: "com.google.fcm", code: 502))
        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:502"))
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
    }

    func test_scheduleRetry_givenDefault_expectRetryOnMain() {
        let retried = expectation(description: "retried")
        let scheduleRetry = MessagingPushFCM().scheduleRetry

        DispatchQueue.global().async {
            scheduleRetry(0.01) {
                XCTAssertTrue(Thread.isMainThread)
                retried.fulfill()
            }
        }

        wait(for: [retried], timeout: 2)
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

    func test_fetchInstallationId_givenBadConfig_expectFirebaseBadConfig() {
        firebaseService.mockIsInstallationIdEnabled = true
        MessagingPushFCM.shared.fetchFirebaseRegistration(apnsToken: Data([0x01])) { _, _ in }

        firebaseService.simulateInstallationIdError(InstallationsHTTPError(statusCode: 400))

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .noToken(reason: .firebaseBadConfig, detail: "com.firebase.installations:0:400"))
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

    // MARK: - Auto-fetch off: Firebase doesn't send its cached token again once it has the APNs token

    private func registerForRemoteNotificationsWithAutoFetchOff() {
        let appDelegate = CioAppDelegate(
            messagingPush: MessagingPush.shared,
            config: { MessagingPushConfigBuilder().autoFetchDeviceToken(false).build() },
            logger: DIGraphShared.shared.logger
        )
        appDelegate.application(UIApplication.shared, didRegisterForRemoteNotificationsWithDeviceToken: Data([0x01]))
    }

    func test_registerForRemoteNotifications_givenAutoFetchOffAndStoredTokenAndApnsToken_expectStatusOk() {
        globalDataStoreMock.underlyingPushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")
        globalDataStoreMock.underlyingPushDeviceToken = "cached-token"
        globalDataStoreMock.underlyingPushDeviceTokenType = .token
        // Set by the app or Firebase's own app delegate proxy, before the SDK's handler runs
        firebaseService.apnsToken = Data([0x01])

        registerForRemoteNotificationsWithAutoFetchOff()

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertEqual(postedSetupStatusEvents.count, 1)
        XCTAssertEqual(firebaseService.fetchTokenCallCount, 0)
    }

    func test_registerForRemoteNotifications_givenAutoFetchOffAndStoredToken_expectTokenNotRegisteredAgain() {
        // Registering the stored value again could replace a newer token whose save is still on the event bus
        globalDataStoreMock.underlyingPushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")
        globalDataStoreMock.underlyingPushDeviceToken = "cached-token"
        firebaseService.apnsToken = Data([0x01])
        let registeredTokensBefore = MessagingPush.registeredTokenCount.wrappedValue

        registerForRemoteNotificationsWithAutoFetchOff()

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertEqual(MessagingPush.registeredTokenCount.wrappedValue, registeredTokensBefore)
    }

    func test_registerForRemoteNotifications_givenAutoFetchOffAndNoFirebaseApnsToken_expectFailureKept() {
        let failure = PushSetupStatus.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")
        globalDataStoreMock.underlyingPushSetupStatus = failure
        globalDataStoreMock.underlyingPushDeviceToken = "cached-token"
        globalDataStoreMock.underlyingPushDeviceTokenType = .token

        registerForRemoteNotificationsWithAutoFetchOff()

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, failure)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_registerForRemoteNotifications_givenAutoFetchOffAndNoStoredToken_expectFailureKept() {
        let failure = PushSetupStatus.noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")
        globalDataStoreMock.underlyingPushSetupStatus = failure
        firebaseService.apnsToken = Data([0x01])

        registerForRemoteNotificationsWithAutoFetchOff()

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, failure)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
    }

    func test_registerDeviceToken_givenNilFcmToken_expectNothingReported() {
        globalDataStoreMock.underlyingPushSetupStatus = .ok

        MessagingPushFCM.shared.registerDeviceToken(fcmToken: nil)

        XCTAssertEqual(globalDataStoreMock.underlyingPushSetupStatus, .ok)
        XCTAssertTrue(postedSetupStatusEvents.isEmpty)
        XCTAssertTrue(retryDelays.isEmpty)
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
