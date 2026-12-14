@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import XCTest

class PushPrimerSkipRuleTests: UnitTest {
    override func setUp() {
        super.setUp()
        PushPermissionCache.lastKnown = nil
    }

    override func tearDown() {
        PushPermissionCache.lastKnown = nil
        super.tearDown()
    }

    // MARK: - isPrimer

    func test_isPrimer_givenRequestPermissionLink_expectPrimer() {
        let html = #"<a href="customerio://request-push-permission">Turn on</a>"#
        XCTAssertEqual(PushPrimerSkipRule.isPrimer(message(encodedHtml: zlibBase64(html))), .primer)
    }

    func test_isPrimer_givenSettingsLinkOnly_expectWinBack() {
        let html = #"<a href="customerio://open-notification-settings">Settings</a>"#
        XCTAssertEqual(PushPrimerSkipRule.isPrimer(message(encodedHtml: zlibBase64(html))), .winBack)
    }

    func test_isPrimer_givenBothLinks_expectPrimer() {
        let html = "customerio://open-notification-settings customerio://request-push-permission"
        XCTAssertEqual(PushPrimerSkipRule.isPrimer(message(encodedHtml: zlibBase64(html))), .primer)
    }

    func test_isPrimer_givenUppercaseUrl_expectPrimer() {
        XCTAssertEqual(PushPrimerSkipRule.isPrimer(message(encodedHtml: zlibBase64("CUSTOMERIO://REQUEST-PUSH-PERMISSION"))), .primer)
    }

    func test_isPrimer_givenGzipEncodedHtml_expectDecoded() {
        let html = "<button>customerio://open-notification-settings</button>"
        XCTAssertEqual(PushPrimerSkipRule.isPrimer(message(encodedHtml: gzipBase64(html))), .winBack)
    }

    func test_isPrimer_givenNoReservedUrl_expectNil() {
        XCTAssertNil(PushPrimerSkipRule.isPrimer(message(encodedHtml: zlibBase64(#"<a href="myapp://home">Go</a>"#))))
    }

    func test_isPrimer_givenNoEncodedHtml_expectNil() {
        XCTAssertNil(PushPrimerSkipRule.isPrimer(Message(messageId: "1", queueId: "q1", properties: ["gist": [:]])))
        XCTAssertNil(PushPrimerSkipRule.isPrimer(Message(messageId: "1", queueId: "q1", properties: nil)))
    }

    func test_isPrimer_givenUncompressedOrInvalidHtml_expectNil() {
        let plain = Data("customerio://request-push-permission".utf8).base64EncodedString()
        XCTAssertNil(PushPrimerSkipRule.isPrimer(message(encodedHtml: plain)))
        XCTAssertNil(PushPrimerSkipRule.isPrimer(message(encodedHtml: "not base64 !!")))
    }

    // MARK: - shouldDisplay(role:permission:)

    func test_shouldDisplay_givenNotPrimer_expectAlwaysShown() {
        for permission in [nil, PushPermissionState.notDetermined, .denied, .granted, .provisional] {
            XCTAssertTrue(PushPrimerSkipRule.shouldDisplay(role: nil, permission: permission))
        }
    }

    func test_shouldDisplay_givenPrimer_expectShownOnlyWhileSystemCanPrompt() {
        XCTAssertTrue(PushPrimerSkipRule.shouldDisplay(role: .primer, permission: .notDetermined))
        XCTAssertTrue(PushPrimerSkipRule.shouldDisplay(role: .primer, permission: .provisional))
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(role: .primer, permission: .granted))
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(role: .primer, permission: .denied))
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(role: .primer, permission: nil))
    }

    func test_shouldDisplay_givenWinBack_expectShownOnlyWhenDenied() {
        XCTAssertTrue(PushPrimerSkipRule.shouldDisplay(role: .winBack, permission: .denied))
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(role: .winBack, permission: .notDetermined))
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(role: .winBack, permission: .granted))
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(role: .winBack, permission: .provisional))
        XCTAssertFalse(PushPrimerSkipRule.shouldDisplay(role: .winBack, permission: nil))
    }

    // MARK: - queue processor

    func test_queueProcessor_givenPrimerAndPermissionGranted_expectPrimerSkippedAndKeptQueued() {
        PushPermissionCache.lastKnown = .granted
        let primer = message(encodedHtml: zlibBase64("customerio://request-push-permission"), queueId: "primer")

        let result = runQueueProcessor([primer])

        XCTAssertTrue(result.loaded.isEmpty)
        XCTAssertEqual(result.queued.map(\.queueId), ["primer"])
    }

    func test_queueProcessor_givenPrimerAndPermissionNotDetermined_expectPrimerLoaded() {
        PushPermissionCache.lastKnown = .notDetermined
        let primer = message(encodedHtml: zlibBase64("customerio://request-push-permission"), queueId: "primer")
        let winBack = message(encodedHtml: zlibBase64("customerio://open-notification-settings"), queueId: "win-back")

        let result = runQueueProcessor([winBack, primer])

        XCTAssertEqual(result.loaded.map(\.queueId), ["primer"])
        XCTAssertEqual(Set(result.queued.compactMap(\.queueId)), ["primer", "win-back"])
    }

    func test_queueProcessor_givenDenied_expectWinBackLoaded() {
        PushPermissionCache.lastKnown = .denied
        let primer = message(encodedHtml: zlibBase64("customerio://request-push-permission"), queueId: "primer")
        let winBack = message(encodedHtml: zlibBase64("customerio://open-notification-settings"), queueId: "win-back")

        let result = runQueueProcessor([primer, winBack])

        XCTAssertEqual(result.loaded.map(\.queueId), ["win-back"])
    }

    func test_queueProcessor_givenRegularMessageAndPermissionNotRead_expectLoaded() {
        let regular = Message(messageId: "regular", queueId: "regular", properties: ["gist": [:]])

        let result = runQueueProcessor([regular])

        XCTAssertEqual(result.loaded.map(\.queueId), ["regular"])
    }

    func test_queueProcessor_givenEmbeddedPrimerAndPermissionGranted_expectEmbeddedNotSkipped() {
        PushPermissionCache.lastKnown = .granted
        let embedded = Message(
            messageId: "embedded-primer",
            queueId: "embedded-primer",
            properties: ["gist": ["elementId": "banner", "encodedMessageHtml": zlibBase64("customerio://request-push-permission")]]
        )
        var embeddedShown: [Message] = []
        let middleware = messageQueueProcessorMiddleware(logger: log)
        let dispatch: DispatchFunction = { action in
            if case .embedMessages(let messages) = action { embeddedShown += messages }
        }

        middleware(dispatch) { InAppMessageState() }({ _ in })(.processMessageQueue(messages: [embedded]))

        XCTAssertTrue(embedded.isEmbedded)
        XCTAssertTrue(PushPrimerSkipRule.shouldDisplay(embedded, logger: log))
        XCTAssertEqual(embeddedShown.map(\.queueId), ["embedded-primer"])
    }

    // MARK: - Helpers

    private func runQueueProcessor(_ messages: [Message]) -> (loaded: [Message], queued: [Message]) {
        var loaded: [Message] = []
        var queued: [Message] = []
        let state = InAppMessageState()
        let middleware = messageQueueProcessorMiddleware(logger: log)
        let dispatch: DispatchFunction = { action in
            if case .loadMessage(let message) = action { loaded.append(message) }
        }
        let next: DispatchFunction = { action in
            if case .processMessageQueue(let messages, _) = action { queued = messages }
        }
        middleware(dispatch) { state }(next)(.processMessageQueue(messages: messages))
        return (loaded, queued)
    }
}

/// The manager checks the rule again right before showing a message, since the permission can change while it loads.
class PushPrimerDisplayTimeTests: UnitTest {
    private let inAppMessageManagerMock = InAppMessageManagerMock()

    override func setUpDependencies() {
        super.setUpDependencies()
        mockCollection.add(mocks: [inAppMessageManagerMock])
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.subscribeReturnValue = Task {}
        inAppMessageManagerMock.underlyingState = InAppMessageState()
        diGraphShared.override(value: inAppMessageManagerMock, forType: InAppMessageManager.self)
    }

    override func setUp() {
        super.setUp()
        PushPermissionCache.lastKnown = nil
    }

    override func tearDown() {
        PushPermissionCache.lastKnown = nil
        super.tearDown()
    }

    func test_routeLoaded_givenPermissionDeniedAfterPrimerQueued_expectDismissedWithoutMetric() {
        PushPermissionCache.lastKnown = .notDetermined
        let primer = message(encodedHtml: zlibBase64("customerio://request-push-permission"), queueId: "primer")
        let manager = ModalMessageManager(state: InAppMessageState(), message: primer)
        inAppMessageManagerMock.resetMock()
        inAppMessageManagerMock.dispatchReturnValue = Task {}

        PushPermissionCache.lastKnown = .denied // the user answered the system prompt while the primer loaded
        manager.routeLoaded(route: primer.messageId)

        let actions = inAppMessageManagerMock.dispatchReceivedInvocations.map(\.action)
        XCTAssertFalse(actions.contains { if case .displayMessage = $0 { return true } else { return false } })
        let dismissals = actions.compactMap { action -> (Bool, Bool)? in
            guard case .dismissMessage(let message, let shouldLog, let viaCloseAction) = action, message.queueId == "primer" else { return nil }
            return (shouldLog, viaCloseAction)
        }
        XCTAssertEqual(dismissals.count, 1)
        XCTAssertEqual(dismissals.first?.0, false, "no metric, and the message stays queued")
        XCTAssertEqual(dismissals.first?.1, false)
    }

    func test_routeLoaded_givenWinBackAndPermissionGrantedAfterQueued_expectDismissedWithoutMetric() {
        PushPermissionCache.lastKnown = .denied
        let winBack = message(encodedHtml: zlibBase64("customerio://open-notification-settings"), queueId: "win-back")
        let manager = ModalMessageManager(state: InAppMessageState(), message: winBack)
        inAppMessageManagerMock.resetMock()
        inAppMessageManagerMock.dispatchReturnValue = Task {}

        PushPermissionCache.lastKnown = .granted
        manager.routeLoaded(route: winBack.messageId)

        let actions = inAppMessageManagerMock.dispatchReceivedInvocations.map(\.action)
        XCTAssertFalse(actions.contains { if case .displayMessage = $0 { return true } else { return false } })
        XCTAssertTrue(actions.contains { if case .dismissMessage(_, false, false) = $0 { return true } else { return false } })
    }
}

// MARK: - Fixtures

private func message(encodedHtml: String, queueId: String = "q1") -> Message {
    Message(messageId: queueId, queueId: queueId, properties: ["gist": ["encodedMessageHtml": encodedHtml]])
}

private func rawDeflate(_ html: String) -> [UInt8] {
    // swiftlint:disable:next force_try
    [UInt8](try! (Data(html.utf8) as NSData).compressed(using: .zlib) as Data)
}

/// The zlib wrapper as pako.deflate writes it: 2-byte header, raw DEFLATE, Adler-32 trailer.
private func zlibBase64(_ html: String) -> String {
    var a: UInt32 = 1, b: UInt32 = 0
    for byte in Array(html.utf8) {
        a = (a + UInt32(byte)) % 65521
        b = (b + a) % 65521
    }
    let adler = (b << 16) | a
    let trailer = [UInt8(adler >> 24 & 0xFF), UInt8(adler >> 16 & 0xFF), UInt8(adler >> 8 & 0xFF), UInt8(adler & 0xFF)]
    return Data([0x78, 0x9C] + rawDeflate(html) + trailer).base64EncodedString()
}

/// A gzip wrapper with a file name (FNAME), to cover the optional header fields. The decoder does not check the CRC.
private func gzipBase64(_ html: String) -> String {
    let header: [UInt8] = [0x1F, 0x8B, 0x08, 0x08, 0, 0, 0, 0, 0, 0x03] + Array("msg.html".utf8) + [0]
    let size = UInt32(html.utf8.count)
    let trailer: [UInt8] = [0, 0, 0, 0, UInt8(size & 0xFF), UInt8(size >> 8 & 0xFF), UInt8(size >> 16 & 0xFF), UInt8(size >> 24 & 0xFF)]
    return Data(header + rawDeflate(html) + trailer).base64EncodedString()
}

/// A modal message whose HTML holds `link`, encoded the way the queue delivers it.
func primerMessage(link: String, queueId: String) -> Message {
    message(encodedHtml: zlibBase64(link), queueId: queueId)
}
