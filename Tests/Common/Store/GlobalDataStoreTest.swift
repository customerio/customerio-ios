@testable import CioInternalCommon
import Foundation
import SharedTests
import XCTest

class GlobalDataStoreTest: UnitTest {
    private var dataStore: GlobalDataStore!

    override func setUp() {
        super.setUp()

        dataStore = diGraphShared.globalDataStore
    }

    func test_savePushDeviceToken_givenType_expectTokenAndTypeStored() {
        dataStore.savePushDeviceToken("fid-value", type: .fid)

        XCTAssertEqual(dataStore.pushDeviceToken, "fid-value")
        XCTAssertEqual(dataStore.pushDeviceTokenType, .fid)
    }

    func test_savePushDeviceToken_givenSameTokenWithoutType_expectTypeKept() {
        dataStore.savePushDeviceToken("fcm-token", type: .token)

        dataStore.savePushDeviceToken("fcm-token", type: nil)

        XCTAssertEqual(dataStore.pushDeviceToken, "fcm-token")
        XCTAssertEqual(dataStore.pushDeviceTokenType, .token)
    }

    func test_savePushDeviceToken_givenNewTokenWithoutType_expectTypeCleared() {
        dataStore.savePushDeviceToken("fcm-token", type: .token)

        dataStore.savePushDeviceToken("customer-token", type: nil)

        XCTAssertEqual(dataStore.pushDeviceToken, "customer-token")
        XCTAssertNil(dataStore.pushDeviceTokenType)
    }

    func test_savePushDeviceToken_givenSameTokenWithNewType_expectTypeReplaced() {
        dataStore.savePushDeviceToken("value", type: .token)

        dataStore.savePushDeviceToken("value", type: .fid)

        XCTAssertEqual(dataStore.pushDeviceTokenType, .fid)
    }

    func test_pushDeviceTokenType_givenUnknownStoredValue_expectNil() {
        diGraphShared.sharedKeyValueStorage.setString("unknown", forKey: .pushDeviceTokenType)

        XCTAssertNil(dataStore.pushDeviceTokenType)
    }

    func test_isPushDeviceTokenStored_givenSameTokenWithoutType_expectTrue() {
        dataStore.savePushDeviceToken("value", type: .fid)

        XCTAssertTrue(dataStore.isPushDeviceTokenStored("value", type: nil))
    }

    func test_isPushDeviceTokenStored_givenSameTokenAndType_expectTrue() {
        dataStore.savePushDeviceToken("value", type: .fid)

        XCTAssertTrue(dataStore.isPushDeviceTokenStored("value", type: .fid))
    }

    func test_isPushDeviceTokenStored_givenSameTokenWithNewType_expectFalse() {
        dataStore.savePushDeviceToken("value", type: nil)

        XCTAssertFalse(dataStore.isPushDeviceTokenStored("value", type: .fid))
    }

    func test_isPushDeviceTokenStored_givenSameTokenWithOtherType_expectFalse() {
        dataStore.savePushDeviceToken("value", type: .token)

        XCTAssertFalse(dataStore.isPushDeviceTokenStored("value", type: .fid))
    }

    func test_isPushDeviceTokenStored_givenOtherToken_expectFalse() {
        dataStore.savePushDeviceToken("value", type: .fid)

        XCTAssertFalse(dataStore.isPushDeviceTokenStored("other", type: nil))
    }

    func test_pushSetupStatus_givenNoToken_expectReasonAndDetailKept() {
        dataStore.pushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")

        XCTAssertEqual(dataStore.pushSetupStatus, .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000"))
    }

    func test_pushSetupStatus_givenOkAfterNoToken_expectOk() {
        dataStore.pushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")

        dataStore.pushSetupStatus = .ok

        XCTAssertEqual(dataStore.pushSetupStatus, .ok)
    }

    func test_pushSetupStatus_givenNil_expectNil() {
        dataStore.pushSetupStatus = .ok

        dataStore.pushSetupStatus = nil

        XCTAssertNil(dataStore.pushSetupStatus)
    }

    func test_pushSetupStatus_givenReadsDuringWrites_expectOnlyWholeStatuses() {
        let statuses: [PushSetupStatus] = [
            .noToken(reason: .serviceUnavailable, detail: "NSURLErrorDomain:-1009"),
            .noToken(reason: .firebaseBadConfig, detail: "com.firebase.installations:3")
        ]
        // A class reference, so threads don't write back to the test's protocol-typed property
        let store = CioSharedDataStore(keyValueStorage: diGraphShared.sharedKeyValueStorage)
        store.pushSetupStatus = statuses[0]
        let mixedReads = Synchronized(0)

        DispatchQueue.concurrentPerform(iterations: 8) { index in
            for round in 0 ..< 500 {
                if index == 0 {
                    store.pushSetupStatus = statuses[round % 2]
                } else if let read = store.pushSetupStatus, !statuses.contains(read) {
                    mixedReads.mutating { $0 += 1 }
                }
            }
        }

        XCTAssertEqual(mixedReads.wrappedValue, 0)
    }

    func test_pushSetupStatus_givenUnreadableStoredValue_expectNil() {
        diGraphShared.sharedKeyValueStorage.setString("unknown", forKey: .pushSetupStatus)

        XCTAssertNil(dataStore.pushSetupStatus)
    }

    func test_pushSetupStatus_givenUnknownStoredStatus_expectNil() {
        diGraphShared.sharedKeyValueStorage.setString(#"{"status":"unknown","reason":"","detail":""}"#, forKey: .pushSetupStatus)

        XCTAssertNil(dataStore.pushSetupStatus)
    }
}
