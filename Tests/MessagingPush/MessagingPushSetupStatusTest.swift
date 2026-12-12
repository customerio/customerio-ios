@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@_spi(Internal) @testable import CioMessagingPush
import Foundation
import SharedTests
import XCTest

class MessagingPushSetupStatusTest: UnitTest {
    private let eventBusHandlerMock = EventBusHandlerMock()

    override func setUpDependencies() {
        super.setUpDependencies()

        mockCollection.add(mocks: [eventBusHandlerMock])
        diGraphShared.override(value: eventBusHandlerMock, forType: EventBusHandler.self)
    }

    private var savedStatus: PushSetupStatus? {
        MessagingPush.shared.globalDataStore.pushSetupStatus
    }

    override func setUp() {
        super.setUp()

        // A real store, as the stress tests call it from many threads
        MessagingPush.shared.globalDataStore = CioSharedDataStore(keyValueStorage: diGraphShared.sharedKeyValueStorage)
    }

    // MARK: - Reasons

    func test_didFailToRegister_givenOtherApnsError_expectApnsRegistrationFailed() {
        MessagingPush.shared.didFailToRegisterForRemoteNotifications(error: NSError(domain: NSCocoaErrorDomain, code: 3010))

        XCTAssertEqual(savedStatus, .noToken(reason: .apnsRegistrationFailed, detail: "NSCocoaErrorDomain:3010"))
    }

    func test_didFailToGetPushToken_givenMissingApnsToken_expectApnsTokenMissing() {
        MessagingPush.shared.didFailToGetPushToken(error: NSError(domain: "com.google.fcm", code: 505))

        XCTAssertEqual(savedStatus, .noToken(reason: .apnsTokenMissing, detail: "com.google.fcm:505"))
    }

    func test_didFailToGetPushToken_givenServerAuthError_expectFcmAuthFailed() {
        let error = NSError(domain: "com.google.fcm", code: 0, userInfo: [NSLocalizedFailureReasonErrorKey: "AUTHENTICATION_FAILED"])

        MessagingPush.shared.didFailToGetPushToken(error: error)

        XCTAssertEqual(savedStatus, .noToken(reason: .fcmAuthFailed, detail: "com.google.fcm:0"))
    }

    func test_didFailToGetPushToken_givenOtherServerError_expectTokenFetchFailed() {
        let error = NSError(domain: "com.google.fcm", code: 0, userInfo: [NSLocalizedFailureReasonErrorKey: "Empty response."])

        MessagingPush.shared.didFailToGetPushToken(error: error)

        XCTAssertEqual(savedStatus, .noToken(reason: .tokenFetchFailed, detail: "com.google.fcm:0"))
    }

    func test_isTransientTokenError_givenFirebaseServerErrors_expectOnlyServiceErrorsTransient() {
        func serverError(_ reason: String) -> NSError {
            NSError(domain: "com.google.fcm", code: 0, userInfo: [NSLocalizedFailureReasonErrorKey: reason])
        }

        XCTAssertTrue(MessagingPush.isTransientTokenError(serverError("SERVICE_NOT_AVAILABLE")))
        XCTAssertTrue(MessagingPush.isTransientTokenError(serverError("INTERNAL_SERVER_ERROR")))
        XCTAssertTrue(MessagingPush.isTransientTokenError(serverError("InternalServerError")))
        XCTAssertTrue(MessagingPush.isTransientTokenError(serverError("TIMEOUT")))
        XCTAssertFalse(MessagingPush.isTransientTokenError(serverError("AUTHENTICATION_FAILED")))
        XCTAssertFalse(MessagingPush.isTransientTokenError(serverError("Empty response.")))
    }

    func test_didFailToGetPushToken_givenUntrustedCertificate_expectTokenFetchFailed() {
        MessagingPush.shared.didFailToGetPushToken(error: NSError(domain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted))

        XCTAssertEqual(savedStatus, .noToken(reason: .tokenFetchFailed, detail: "NSURLErrorDomain:-1202"))
    }

    func test_didFailToGetPushToken_givenServerErrorAfterRetries_expectServiceUnavailable() {
        let error = NSError(domain: "com.google.fcm", code: 0, userInfo: [NSLocalizedFailureReasonErrorKey: "SERVICE_NOT_AVAILABLE"])

        MessagingPush.shared.didFailToGetPushToken(error: error)

        XCTAssertEqual(savedStatus, .noToken(reason: .serviceUnavailable, detail: "com.google.fcm:0"))
    }

    // MARK: - Concurrency

    func test_savePushSetupStatus_givenSameChangeFromManyThreads_expectOneChangeReported() {
        let failure = PushSetupStatus.noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009")

        for _ in 0 ..< 200 {
            MessagingPush.shared.globalDataStore.pushSetupStatus = .ok
            let changes = Synchronized(0)

            DispatchQueue.concurrentPerform(iterations: 8) { _ in
                if MessagingPush.shared.savePushSetupStatus(failure) {
                    changes.mutating { $0 += 1 }
                }
            }

            XCTAssertEqual(changes.wrappedValue, 1)
        }
    }

    func test_savePushSetupStatus_givenDifferentFailuresFromManyThreads_expectOneWholeStatusSaved() {
        let failures: [PushSetupStatus] = [
            .noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009"),
            .noToken(reason: .firebaseBadConfig, detail: "com.firebase.installations:3")
        ]

        for _ in 0 ..< 200 {
            MessagingPush.shared.globalDataStore.pushSetupStatus = .ok

            DispatchQueue.concurrentPerform(iterations: 8) { index in
                _ = MessagingPush.shared.savePushSetupStatus(failures[index % 2])
            }

            XCTAssertTrue(failures.contains(savedStatus ?? .ok), "Mixed status saved: \(String(describing: savedStatus))")
        }
    }
}
