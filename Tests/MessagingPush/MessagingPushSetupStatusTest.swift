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

    func test_didFailToRegister_givenNonNetworkUrlError_expectApnsRegistrationFailed() {
        MessagingPush.shared.didFailToRegisterForRemoteNotifications(error: NSError(domain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted))

        XCTAssertEqual(savedStatus, .noToken(reason: .apnsRegistrationFailed, detail: "NSURLErrorDomain:-1202"))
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
