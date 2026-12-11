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

    func test_pushSetupStatus_givenOkAfterNoToken_expectReasonAndDetailCleared() {
        dataStore.pushSetupStatus = .noToken(reason: .missingPushEntitlement, detail: "NSCocoaErrorDomain:3000")

        dataStore.pushSetupStatus = .ok

        XCTAssertEqual(dataStore.pushSetupStatus, .ok)
        XCTAssertEqual(diGraphShared.sharedKeyValueStorage.string(.pushSetupReason), "")
        XCTAssertEqual(diGraphShared.sharedKeyValueStorage.string(.pushSetupDetail), "")
    }

    func test_pushSetupStatus_givenUnknownStoredCode_expectNil() {
        diGraphShared.sharedKeyValueStorage.setString("unknown", forKey: .pushSetupStatus)

        XCTAssertNil(dataStore.pushSetupStatus)
    }
}
