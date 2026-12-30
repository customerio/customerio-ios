@testable import CioAnalytics
@testable import CioDataPipelines
@testable import CioDataPipelinesMocks
@testable import CioInternalCommon
@testable import CioInternalCommonMocks
import Foundation
@testable import SharedTests
import XCTest

/// Events an in-app message button posts on the event bus (`customerio://track-event`, `customerio://set-profile-attribute`).
class DataPipelineInAppActionEventTests: IntegrationTest {
    private var outputReader: OutputReaderPlugin!

    private var eventBusHandler: EventBusHandler {
        diGraphShared.eventBusHandler
    }

    private let deviceAttributesMock = DeviceAttributesProviderMock()
    private let globalDataStoreMock = GlobalDataStoreMock()
    private let dataPipelinesLoggerMock = DataPipelinesLoggerMock()

    override func setUpDependencies() {
        super.setUpDependencies()

        mockCollection.add(mocks: [deviceAttributesMock, globalDataStoreMock, dataPipelinesLoggerMock])

        diGraphShared.override(value: deviceAttributesMock, forType: DeviceAttributesProvider.self)
        diGraphShared.override(value: globalDataStoreMock, forType: GlobalDataStore.self)
        diGraphShared.override(value: dataPipelinesLoggerMock, forType: DataPipelinesLogger.self)
    }

    override func setUp() {
        super.setUp(modifySdkConfig: nil)
        outputReader = (customerIO.add(plugin: OutputReaderPlugin()) as? OutputReaderPlugin)
    }

    func test_trackInAppActionEvent_givenSameProfile_expectTrackedWithTypedProperties() async throws {
        customerIO.identify(userId: "user-1")

        await eventBusHandler.postEventAndWait(
            TrackInAppActionEvent(userId: "user-1", anonymousId: "anonymous-at-tap", name: "wishlist_added", propertiesJson: #"{"category":"sneakers","count":2,"sale":true}"#)
        )

        let trackEvent = try XCTUnwrap(trackEvent(named: "wishlist_added"))
        XCTAssertEqual(trackEvent.event, "wishlist_added")
        XCTAssertEqual(trackEvent.userId, "user-1")
        let properties = try XCTUnwrap(trackEvent.properties?.dictionaryValue)
        XCTAssertEqual(properties["category"] as? String, "sneakers")
        XCTAssertEqual(properties["count"] as? Int, 2)
        XCTAssertEqual(properties["sale"] as? Bool, true)
    }

    func test_trackInAppActionEvent_givenNoProperties_expectTracked() async throws {
        customerIO.identify(userId: "user-1")

        await eventBusHandler.postEventAndWait(TrackInAppActionEvent(userId: "user-1", anonymousId: "anonymous-at-tap", name: "wishlist_added", propertiesJson: nil))

        let trackEvent = try XCTUnwrap(trackEvent(named: "wishlist_added"))
        XCTAssertEqual(trackEvent.event, "wishlist_added")
    }

    func test_trackInAppActionEvent_givenAnotherProfileIdentifiedSince_expectIgnored() async {
        customerIO.identify(userId: "user-2")
        outputReader.resetPlugin()

        await eventBusHandler.postEventAndWait(TrackInAppActionEvent(userId: "user-1", anonymousId: "anonymous-at-tap", name: "wishlist_added", propertiesJson: nil))

        XCTAssertNil(trackEvent(named: "wishlist_added"))
    }

    func test_trackInAppActionEvent_givenAnonymousTap_expectTrackedUnderAnonymousId() async throws {
        let tapTime = Date(timeIntervalSince1970: 1700000000)
        let anonymousId = analytics.anonymousId

        await eventBusHandler.postEventAndWait(TrackInAppActionEvent(userId: nil, anonymousId: anonymousId, name: "wishlist_added", propertiesJson: nil, timestamp: tapTime))

        let trackEvent = try XCTUnwrap(trackEvent(named: "wishlist_added"))
        XCTAssertNil(trackEvent.userId)
        XCTAssertEqual(trackEvent.anonymousId, anonymousId)
        XCTAssertEqual(trackEvent.timestamp, tapTime.string(format: .iso8601WithMilliseconds))
        XCTAssertNotNil(trackEvent.messageId)
    }

    func test_trackInAppActionEvent_givenAnonymousTapThenIdentified_expectStillTrackedAnonymously() async throws {
        let anonymousId = analytics.anonymousId
        customerIO.identify(userId: "user-1")

        await eventBusHandler.postEventAndWait(TrackInAppActionEvent(userId: nil, anonymousId: anonymousId, name: "wishlist_added", propertiesJson: nil))

        let trackEvent = try XCTUnwrap(trackEvent(named: "wishlist_added"))
        XCTAssertNil(trackEvent.userId)
        XCTAssertEqual(trackEvent.anonymousId, anonymousId)
        XCTAssertEqual(analytics.userId, "user-1", "the current profile is untouched")
    }

    func test_setProfileAttributeInAppActionEvent_givenSameProfile_expectIdentifyWithTypedTrait() async throws {
        customerIO.identify(userId: "user-1")
        outputReader.resetPlugin()

        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "interest_sneakers", valueJson: "true"))

        let identifyEvent = try XCTUnwrap(outputReader.identifyEvents.last)
        XCTAssertEqual(identifyEvent.userId, "user-1")
        XCTAssertEqual(identifyEvent.traits?.dictionaryValue?["interest_sneakers"] as? Bool, true)
    }

    func test_setProfileAttributeInAppActionEvent_givenStringAndNumberValues_expectTypesKept() async throws {
        customerIO.identify(userId: "user-1")

        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "plan", valueJson: #""gold""#))
        let planEvent = try XCTUnwrap(outputReader.identifyEvents.last)
        XCTAssertEqual(planEvent.traits?.dictionaryValue?["plan"] as? String, "gold")

        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "visits", valueJson: "42"))
        let visitsEvent = try XCTUnwrap(outputReader.identifyEvents.last)
        XCTAssertEqual(visitsEvent.traits?.dictionaryValue?["visits"] as? Int, 42)
    }

    func test_setProfileAttributeInAppActionEvent_givenAnotherProfileIdentifiedSince_expectIgnored() async {
        customerIO.identify(userId: "user-2")
        outputReader.resetPlugin()

        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "plan", valueJson: "1"))

        XCTAssertTrue(outputReader.identifyEvents.isEmpty)
    }

    func test_trackInAppActionEvent_givenLoggedOutBeforeDelivery_expectIgnored() async {
        customerIO.identify(userId: "user-1")
        customerIO.clearIdentify()
        outputReader.resetPlugin()

        await eventBusHandler.postEventAndWait(TrackInAppActionEvent(userId: "user-1", anonymousId: "anonymous-at-tap", name: "wishlist_added", propertiesJson: nil))

        XCTAssertNil(trackEvent(named: "wishlist_added"))
    }

    func test_setProfileAttributeInAppActionEvent_givenLoggedOutBeforeDelivery_expectIgnored() async {
        customerIO.identify(userId: "user-1")
        customerIO.clearIdentify()
        outputReader.resetPlugin()

        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "plan", valueJson: "1"))

        XCTAssertTrue(outputReader.identifyEvents.isEmpty)
    }

    // The write is pinned to the tapping user and the tap time, not re-read from the current state when it is sent.
    func test_inAppActionEvents_expectWrittenPinnedToTapTime() async throws {
        customerIO.identify(userId: "user-1")
        outputReader.resetPlugin()
        let tapTime = Date(timeIntervalSince1970: 1700000000)
        let expected = tapTime.string(format: .iso8601WithMilliseconds)

        await eventBusHandler.postEventAndWait(TrackInAppActionEvent(userId: "user-1", anonymousId: "anonymous-at-tap", name: "wishlist_added", propertiesJson: nil, timestamp: tapTime))
        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "plan", valueJson: "1", timestamp: tapTime))

        let trackEvent = try XCTUnwrap(trackEvent(named: "wishlist_added"))
        XCTAssertEqual(trackEvent.userId, "user-1")
        XCTAssertEqual(trackEvent.timestamp, expected)
        let identifyEvent = try XCTUnwrap(outputReader.identifyEvents.last)
        XCTAssertEqual(identifyEvent.userId, "user-1")
        XCTAssertEqual(identifyEvent.timestamp, expected)
        XCTAssertEqual(identifyEvent.traits?.dictionaryValue?["plan"] as? Int, 1)
    }

    // `process` adds neither, so each write sets its own: a message ID the server can drop a re-sent copy by, and the
    // anonymous ID of the tapping user's session, read with the identity check.
    func test_inAppActionEvents_expectOwnMessageIdAndCurrentAnonymousId() async throws {
        customerIO.identify(userId: "user-1")
        let anonymousId = analytics.anonymousId
        outputReader.resetPlugin()

        await eventBusHandler.postEventAndWait(TrackInAppActionEvent(userId: "user-1", anonymousId: "anonymous-at-tap", name: "wishlist_added", propertiesJson: nil))
        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "plan", valueJson: "1"))
        await eventBusHandler.postEventAndWait(SetProfileAttributeInAppActionEvent(userId: "user-1", name: "plan", valueJson: "2"))

        let events: [RawEvent] = try [XCTUnwrap(trackEvent(named: "wishlist_added"))] + outputReader.identifyEvents
        XCTAssertEqual(events.count, 3)
        let messageIds = events.compactMap(\.messageId)
        XCTAssertEqual(messageIds.count, 3, "every write has a message ID")
        XCTAssertEqual(Set(messageIds).count, 3, "message IDs are unique per write")
        XCTAssertEqual(events.map(\.anonymousId), Array(repeating: anonymousId, count: 3))
    }

    private func trackEvent(named name: String) -> TrackEvent? {
        outputReader.events.compactMap { $0 as? TrackEvent }.last { $0.event == name }
    }

    func test_inAppActionEvents_expectNotPersisted() {
        XCTAssertFalse(TrackInAppActionEvent(userId: "u", anonymousId: "anonymous-at-tap", name: "e", propertiesJson: nil).isPersistent)
        XCTAssertFalse(SetProfileAttributeInAppActionEvent(userId: "u", name: "a", valueJson: "1").isPersistent)
    }
}
