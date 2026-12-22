@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingPush
import Foundation
import SharedTests
import XCTest

class RichPushRequestHandlerTests: UnitTest {
    private var httpClientMock: HttpClientMock!
    private let fallbackImage = URL(string: "https://cdn.example.com/carousels/fallback.png")!
    private let card1Image = URL(string: "https://cdn.example.com/carousels/card-1.png")!
    private let card2Image = URL(string: "https://cdn.example.com/carousels/card-2.png")!

    override func setUpWithError() throws {
        try super.setUpWithError()
        httpClientMock = HttpClientMock()
        mockCollection.add(mocks: [httpClientMock])
        try AppBundleFixture.useApp(withExtensions: ["PushCarousel": AppBundleFixture.carouselExtension], in: diGraphShared)
    }

    func test_startRequest_givenCarousel_expectFallbackImageFirstThenCardsInOrder() throws {
        var pendingDownloads: [URL: (URL?) -> Void] = [:]
        httpClientMock.downloadFileClosure = { url, _, onComplete in pendingDownloads[url] = onComplete }
        var composed: PushNotification?
        let handler = RichPushRequestHandler()

        handler.startRequest(
            push: carouselPush(payload: PushCarouselFixtures.payload("valid_two_cards_minimal")),
            httpClient: httpClientMock
        ) { composed = $0 }
        pendingDownloads[card2Image]?(localFile("card-2"))
        pendingDownloads[fallbackImage]?(localFile("fallback"))
        pendingDownloads[card1Image]?(localFile("card-1"))

        let attachments = try XCTUnwrap(composed?.cioAttachments)
        XCTAssertEqual(attachments.map(\.localFileUrl), [localFile("fallback"), localFile("card-1"), localFile("card-2")])
        XCTAssertEqual(attachments.dropFirst().map(\.identifier), ["cio_sdk_carousel_0", "cio_sdk_carousel_1"])
        XCTAssertEqual(composed?.cioRichPushImageFile, localFile("fallback"))
        XCTAssertEqual(httpClientMock.downloadFileReceivedInvocations.map(\.fileType), [.richPushImage, .pushCarouselCard, .pushCarouselCard])
    }

    func test_startRequest_givenCarouselCardFailsToDownload_expectOtherImagesStillAttached() {
        httpClientMock.downloadFileClosure = { [card1Image] url, _, onComplete in
            onComplete(url == card1Image ? nil : self.localFile(url.deletingPathExtension().lastPathComponent))
        }
        var composed: PushNotification?

        RichPushRequestHandler().startRequest(
            push: carouselPush(payload: PushCarouselFixtures.payload("valid_two_cards_minimal")),
            httpClient: httpClientMock
        ) { composed = $0 }

        XCTAssertEqual(composed?.cioAttachments.map(\.identifier).last, "cio_sdk_carousel_1")
        XCTAssertEqual(composed?.cioAttachments.map(\.localFileUrl), [localFile("fallback"), localFile("card-2")])
    }

    func test_startRequest_givenCardWithoutImage_expectTheCardsAfterItAttachedAtTheirShownPositions() throws {
        httpClientMock.downloadFileClosure = { url, _, onComplete in
            onComplete(self.localFile(url.deletingPathExtension().lastPathComponent))
        }
        let payload: [AnyHashable: Any] = ["CIO": ["push": [
            "image": fallbackImage.absoluteString,
            "link": "app://picks",
            "carousel": ["v": 1, "cards": [
                ["id": "p-1", "image": card1Image.absoluteString],
                ["id": "p-no-image"],
                ["id": "p-2", "image": card2Image.absoluteString]
            ]]
        ]]]
        var composed: PushNotification?

        RichPushRequestHandler().startRequest(push: carouselPush(payload: payload), httpClient: httpClientMock) { composed = $0 }

        let attachments = try XCTUnwrap(composed?.cioAttachments.dropFirst())
        XCTAssertEqual(attachments.map(\.localFileUrl), [localFile("card-1"), localFile("card-2")])
        XCTAssertEqual(attachments.map(\.identifier), ["cio_sdk_carousel_0", "cio_sdk_carousel_1"])
    }

    func test_startRequest_givenCarouselFallbackImageFails_expectNoCardImageTakesItsPlace() {
        httpClientMock.downloadFileClosure = { [fallbackImage] url, _, onComplete in
            onComplete(url == fallbackImage ? nil : self.localFile(url.deletingPathExtension().lastPathComponent))
        }
        var composed: PushNotification?

        RichPushRequestHandler().startRequest(
            push: carouselPush(payload: PushCarouselFixtures.payload("valid_two_cards_minimal")),
            httpClient: httpClientMock
        ) { composed = $0 }

        XCTAssertEqual(composed?.cioAttachments.map(\.localFileUrl), [])
        XCTAssertNil(composed?.cioRichPushImageFile)
    }

    func test_startRequest_givenCarouselWithoutFallbackImage_expectNoCardImageDownloaded() {
        var payload = PushCarouselFixtures.payload("valid_two_cards_minimal")
        var cio = payload["CIO"] as? [String: Any] ?? [:]
        var push = cio["push"] as? [String: Any] ?? [:]
        push["image"] = nil
        cio["push"] = push
        payload["CIO"] = cio
        httpClientMock.downloadFileClosure = { url, _, onComplete in
            onComplete(self.localFile(url.deletingPathExtension().lastPathComponent))
        }
        var composed: PushNotification?

        RichPushRequestHandler().startRequest(push: carouselPush(payload: payload), httpClient: httpClientMock) { composed = $0 }

        XCTAssertFalse(httpClientMock.downloadFileCalled)
        XCTAssertEqual(composed?.cioAttachments.map(\.localFileUrl), [])
        XCTAssertNil(composed?.cioRichPushImageFile)
    }

    func test_startRequest_givenFallbackImageIsCard1AndTheCardIsRefused_expectFallbackImageStillAttached() throws {
        var payload = PushCarouselFixtures.payload("valid_two_cards_minimal")
        var cio = payload["CIO"] as? [String: Any] ?? [:]
        var push = cio["push"] as? [String: Any] ?? [:]
        push["image"] = card1Image.absoluteString
        cio["push"] = push
        payload["CIO"] = cio
        // Card 1's image is over the carousel's limits, which only carousel cards have.
        httpClientMock.downloadFileClosure = { url, fileType, onComplete in
            let refused = url == self.card1Image && fileType == .pushCarouselCard
            onComplete(refused ? nil : self.localFile(url.deletingPathExtension().lastPathComponent))
        }
        var composed: PushNotification?

        RichPushRequestHandler().startRequest(push: carouselPush(payload: payload), httpClient: httpClientMock) { composed = $0 }

        let attachments = try XCTUnwrap(composed?.cioAttachments)
        XCTAssertEqual(attachments.map(\.localFileUrl), [localFile("card-1"), localFile("card-2")])
        XCTAssertEqual(attachments.last?.identifier, "cio_sdk_carousel_1")
    }

    func test_startRequest_givenAppWithoutCarouselExtension_expectOnlyFallbackImageDownloaded() throws {
        try AppBundleFixture.useApp(withExtensions: ["NotificationService": AppBundleFixture.serviceExtension], in: diGraphShared)
        httpClientMock.downloadFileClosure = { url, _, onComplete in
            onComplete(self.localFile(url.deletingPathExtension().lastPathComponent))
        }
        var composed: PushNotification?

        RichPushRequestHandler().startRequest(
            push: carouselPush(payload: PushCarouselFixtures.payload("valid_two_cards_minimal")),
            httpClient: httpClientMock
        ) { composed = $0 }

        XCTAssertEqual(httpClientMock.downloadFileReceivedInvocations.map(\.url), [fallbackImage])
        XCTAssertEqual(composed?.cioAttachments.map(\.localFileUrl), [localFile("fallback")])
    }

    func test_startRequest_givenRefusedCarousel_expectOnlyFallbackImageDownloaded() {
        httpClientMock.downloadFileClosure = { _, _, onComplete in onComplete(nil) }

        RichPushRequestHandler().startRequest(
            push: carouselPush(payload: PushCarouselFixtures.payload("version_2")),
            httpClient: httpClientMock
        ) { _ in }

        XCTAssertEqual(httpClientMock.downloadFileReceivedInvocations.map(\.url), [fallbackImage])
    }

    private func carouselPush(payload: [AnyHashable: Any]) -> PushNotificationStub {
        PushNotificationStub(pushId: .random, deliveryDate: Date(), title: "This week's picks", body: "Three picks for you", data: payload)
    }

    private func localFile(_ name: String) -> URL {
        URL(fileURLWithPath: "/tmp/\(name).png")
    }
}
