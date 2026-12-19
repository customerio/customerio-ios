@testable import CioInternalCommon
@testable import CioInternalCommonMocks
@testable import CioMessagingPushMocks
@testable import CioMessagingPush
import Foundation
import SharedTests
import UserNotifications
import XCTest

class NSEPushCoordinatorTests: UnitTest {
    private var contentHandlerInvocations: [UNNotificationContent]!
    private var deliveryTrackingMock: RichPushDeliveryTrackingMock!
    private var richPushDeliveryTrackerMock: RichPushDeliveryTrackerMock!
    private var pushLoggerMock: PushNotificationLoggerMock!
    private var loggerMock: LoggerMock!
    private var richPushHandlerMock: RichPushRequestHandlingMock!
    private var httpClientMock: HttpClientMock!
    private var pendingPushDeliveryStoreMock: PendingPushDeliveryStoreMock!

    override func setUp() {
        super.setUp()
        contentHandlerInvocations = []
        deliveryTrackingMock = RichPushDeliveryTrackingMock()
        richPushDeliveryTrackerMock = RichPushDeliveryTrackerMock()
        pushLoggerMock = PushNotificationLoggerMock()
        loggerMock = LoggerMock()
        richPushHandlerMock = RichPushRequestHandlingMock()
        httpClientMock = HttpClientMock()
        pendingPushDeliveryStoreMock = PendingPushDeliveryStoreMock()
        pendingPushDeliveryStoreMock.appendReturnValue = true
        pendingPushDeliveryStoreMock.removeReturnValue = true
        pendingPushDeliveryStoreMock.underlyingAppGroupSuiteName = "group.test.app.cio"
        mockCollection.add(mocks: [
            richPushDeliveryTrackerMock,
            pushLoggerMock,
            pendingPushDeliveryStoreMock,
            loggerMock
        ])
    }

    /// Production-like adapter so delivery metric success/failure updates `PushNotificationLogger`.
    private func makeDeliveryTrackingAdapter() -> RichPushDeliveryTracking {
        RichPushNSEDeliveryTracking(tracker: richPushDeliveryTrackerMock, pushLogger: pushLoggerMock)
    }

    private func makeCoordinator(
        deliveryTracker: RichPushDeliveryTracking? = nil,
        pushLogger: PushNotificationLogger? = nil,
        logger: Logger? = nil,
        richPushHandler: RichPushRequestHandling? = nil,
        httpClient: HttpClient? = nil,
        pendingPushDeliveryStore: PendingPushDeliveryStore? = nil
    ) -> NSEPushCoordinator {
        NSEPushCoordinator(
            deliveryTracker: deliveryTracker ?? deliveryTrackingMock,
            pushLogger: pushLogger ?? pushLoggerMock,
            logger: logger ?? loggerMock,
            richPushHandler: richPushHandler ?? richPushHandlerMock,
            httpClient: httpClient ?? httpClientMock,
            pendingPushDeliveryStore: pendingPushDeliveryStore ?? pendingPushDeliveryStoreMock
        )
    }

    /// Request with CIO delivery info so coordinator does not early-return.
    private func makeCIORequest(
        title: String = "Original",
        deliveryID: String = "id",
        deviceToken: String = "token",
        push: [String: Any]? = nil
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = "Body"
        content.userInfo = [
            "CIO-Delivery-ID": deliveryID,
            "CIO-Delivery-Token": deviceToken
        ]
        content.userInfo["CIO"] = push.map { ["push": $0] }
        return UNNotificationRequest(identifier: "id", content: content, trigger: nil)
    }

    private func makeNonCIORequest() -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Other"
        content.body = "Other body"
        content.userInfo = [:]
        return UNNotificationRequest(identifier: "id", content: content, trigger: nil)
    }

    private func contentHandlerForTests() -> (UNNotificationContent) -> Void {
        { [weak self] content in
            self?.contentHandlerInvocations.append(content)
        }
    }

    private func richContent(title: String) -> UNNotificationContent {
        UNNotificationWrapper(notificationRequest: makeCIORequest(title: title)).notificationContent
    }

    // MARK: - Non-CIO push

    func test_handle_whenNonCIOPush_expectContentHandlerCalledOnceWithRequestContent() async {
        let coordinator = makeCoordinator()
        let request = makeNonCIORequest()

        await coordinator.handle(
            request: request,
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: true
        )

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(contentHandlerInvocations.first?.title, "Other")
        XCTAssertEqual(deliveryTrackingMock.trackMetricCallsCount, 0)
        XCTAssertEqual(richPushHandlerMock.startCallsCount, 0)
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 0)
    }

    // MARK: - Pending delivery storage (app group)

    func test_handle_whenAutoTrackDeliveryFalse_expectNoPendingAppend() async {
        richPushHandlerMock.startClosure = { _, completion in
            completion(.success(self.richContent(title: "Original")))
        }

        let coordinator = makeCoordinator()
        await coordinator.handle(
            request: makeCIORequest(),
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: false
        )

        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 0)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeCallsCount, 0)
    }

    func test_handle_whenDeliverySucceeds_expectPendingRemovedWithAppendedId() async {
        var appendedId: UUID?
        pendingPushDeliveryStoreMock.appendClosure = { metric in
            appendedId = metric.id
            return true
        }

        deliveryTrackingMock.trackMetricClosure = { _, _, completion in
            completion(.success(()))
        }
        richPushHandlerMock.startClosure = { _, completion in
            completion(.success(self.richContent(title: "Original")))
        }

        let coordinator = makeCoordinator()
        await coordinator.handle(
            request: makeCIORequest(deliveryID: "d-rem", deviceToken: "tok-rem"),
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: true
        )

        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 1)
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendReceivedInvocations.first?.deliveryId, "d-rem")
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendReceivedInvocations.first?.deviceToken, "tok-rem")
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendReceivedInvocations.first?.event, .delivered)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeCallsCount, 1)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeReceivedInvocations.first, appendedId)
    }

    func test_handle_whenDeliveryFails_expectPendingNotRemoved() async {
        pendingPushDeliveryStoreMock.appendClosure = { _ in true }

        deliveryTrackingMock.trackMetricClosure = { _, _, completion in
            completion(.failure(HttpRequestError.noRequestMade(nil)))
        }
        richPushHandlerMock.startClosure = { _, completion in
            completion(.success(self.richContent(title: "Original")))
        }

        let coordinator = makeCoordinator()
        await coordinator.handle(
            request: makeCIORequest(),
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: true
        )

        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 1)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeCallsCount, 0)
    }

    func test_handle_whenAppendFails_expectDebugLoggedAndDeliveryStillRuns() async {
        pendingPushDeliveryStoreMock.appendReturnValue = false

        deliveryTrackingMock.trackMetricClosure = { _, _, completion in
            completion(.success(()))
        }
        richPushHandlerMock.startClosure = { _, completion in
            completion(.success(self.richContent(title: "Original")))
        }

        let coordinator = makeCoordinator()
        await coordinator.handle(
            request: makeCIORequest(deliveryID: "d-err"),
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: true
        )

        let appendFailDebugs = loggerMock.debugReceivedInvocations.filter {
            $0.message.contains("could not persist pending metric")
        }
        XCTAssertEqual(appendFailDebugs.count, 1)
        XCTAssertTrue(appendFailDebugs.first?.message.contains("d-err") ?? false)
        XCTAssertEqual(deliveryTrackingMock.trackMetricCallsCount, 1)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeCallsCount, 0)
    }

    // MARK: - CIO push, parallel run

    func test_handle_whenCIOPush_autoTrackDeliveryTrue_expectDeliveryAndRichPushRunInParallel() async {
        var deliveryResume: (() -> Void)?
        var richPushResume: ((Result<UNNotificationContent, Error>) -> Void)?
        var handleTask: Task<Void, Never>?

        await withCheckedContinuation { (bothStarted: CheckedContinuation<Void, Never>) in
            var startedCount = 0
            func signalBothPathsEntered() {
                startedCount += 1
                if startedCount == 2 {
                    bothStarted.resume()
                }
            }

            deliveryTrackingMock.trackMetricClosure = { _, _, completion in
                deliveryResume = { completion(.success(())) }
                signalBothPathsEntered()
            }
            richPushHandlerMock.startClosure = { _, completion in
                richPushResume = { result in completion(result) }
                signalBothPathsEntered()
            }

            let coordinator = makeCoordinator()
            let request = makeCIORequest()

            handleTask = Task {
                await coordinator.handle(
                    request: request,
                    withContentHandler: contentHandlerForTests(),
                    autoTrackDelivery: true
                )
            }
        }

        richPushResume?(.success(richContent(title: "Rich")))
        deliveryResume?()
        await handleTask!.value

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(contentHandlerInvocations.first?.title, "Rich")
        XCTAssertEqual(deliveryTrackingMock.trackMetricCallsCount, 1)
        XCTAssertEqual(richPushHandlerMock.startCallsCount, 1)
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 1)
    }

    func test_handle_whenCIOPush_autoTrackDeliveryFalse_expectDeliveryNotRun() async {
        richPushHandlerMock.startClosure = { _, completion in
            completion(.success(self.richContent(title: "Original")))
        }

        let coordinator = makeCoordinator()
        let request = makeCIORequest()

        await coordinator.handle(
            request: request,
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: false
        )

        XCTAssertEqual(deliveryTrackingMock.trackMetricCallsCount, 0)
        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(contentHandlerInvocations.first?.title, "Original")
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 0)
    }

    func test_handle_whenRichPushReturnsSamePush_expectContentHandlerWithOriginalContent() async {
        let request = makeCIORequest(title: "Original")
        richPushHandlerMock.startClosure = { req, completion in
            let content = UNNotificationWrapper(notificationRequest: req).notificationContent
            completion(.success(content))
        }

        let coordinator = makeCoordinator()
        await coordinator.handle(
            request: request,
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: false
        )

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(contentHandlerInvocations.first?.title, "Original")
    }

    // MARK: - Delivery logging

    func test_handle_whenDeliverySucceeds_expectLogPushMetricTracked() async {
        richPushDeliveryTrackerMock.trackMetricClosure = { _, _, _, _, completion in
            completion(.success(()))
        }
        richPushHandlerMock.startClosure = { _, completion in
            completion(.success(self.richContent(title: "Original")))
        }

        let coordinator = makeCoordinator(deliveryTracker: makeDeliveryTrackingAdapter())
        let request = makeCIORequest(deliveryID: "del-1", deviceToken: "tok-1")

        await coordinator.handle(
            request: request,
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: true
        )

        XCTAssertEqual(pushLoggerMock.logPushMetricTrackedCallsCount, 1)
        XCTAssertEqual(pushLoggerMock.logPushMetricTrackedReceivedInvocations.first?.deliveryId, "del-1")
        XCTAssertEqual(pushLoggerMock.logPushMetricTrackedReceivedInvocations.first?.event, Metric.delivered.rawValue)
        XCTAssertEqual(pushLoggerMock.logPushMetricTrackingFailedCallsCount, 0)
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 1)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeCallsCount, 1)
    }

    func test_handle_whenDeliveryFails_expectLogPushMetricTrackingFailed() async {
        let testError = HttpRequestError.noRequestMade(nil)
        richPushDeliveryTrackerMock.trackMetricClosure = { _, _, _, _, completion in
            completion(.failure(testError))
        }
        richPushHandlerMock.startClosure = { _, completion in
            completion(.success(self.richContent(title: "Original")))
        }

        let coordinator = makeCoordinator(deliveryTracker: makeDeliveryTrackingAdapter())
        let request = makeCIORequest(deliveryID: "del-1")

        await coordinator.handle(
            request: request,
            withContentHandler: contentHandlerForTests(),
            autoTrackDelivery: true
        )

        XCTAssertEqual(pushLoggerMock.logPushMetricTrackingFailedCallsCount, 1)
        XCTAssertEqual(pushLoggerMock.logPushMetricTrackingFailedReceivedInvocations.first?.deliveryId, "del-1")
        XCTAssertEqual(pushLoggerMock.logPushMetricTrackedCallsCount, 0)
        XCTAssertEqual(pendingPushDeliveryStoreMock.appendCallsCount, 1)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeCallsCount, 0)
    }

    // MARK: - Cancel

    func test_cancel_beforeHandleCompletes_expectContentHandlerCalledOnceWithAvailableContent() async {
        var handleTask: Task<Void, Never>?
        let coordinator = makeCoordinator()
        let request = makeCIORequest()

        await withCheckedContinuation { (richPushEntered: CheckedContinuation<Void, Never>) in
            richPushHandlerMock.startClosure = { _, _ in
                richPushEntered.resume()
            }
            deliveryTrackingMock.trackMetricClosure = { _, _, _ in }

            handleTask = Task {
                await coordinator.handle(
                    request: request,
                    withContentHandler: contentHandlerForTests(),
                    autoTrackDelivery: true
                )
            }
        }
        coordinator.cancel()

        _ = handleTask

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(richPushHandlerMock.stopAllCallsCount, 1)
        XCTAssertEqual(httpClientMock.cancelCallsCount, 1)
        XCTAssertEqual(httpClientMock.cancelReceivedInvocations.first, false)
        XCTAssertEqual(pendingPushDeliveryStoreMock.removeCallsCount, 0)
    }

    func test_cancel_whenCalledTwice_expectContentHandlerOnlyCalledOnce() async {
        var handleTask: Task<Void, Never>?
        var richPushResume: ((Result<UNNotificationContent, Error>) -> Void)?
        let coordinator = makeCoordinator()
        let request = makeCIORequest()

        await withCheckedContinuation { (richPushEntered: CheckedContinuation<Void, Never>) in
            richPushHandlerMock.startClosure = { _, completion in
                richPushResume = { result in completion(result) }
                richPushEntered.resume()
            }
            deliveryTrackingMock.trackMetricClosure = { _, _, completion in
                completion(.success(()))
            }

            handleTask = Task {
                await coordinator.handle(
                    request: request,
                    withContentHandler: contentHandlerForTests(),
                    autoTrackDelivery: true
                )
            }
        }
        coordinator.cancel()
        coordinator.cancel()
        richPushResume?(.success(richContent(title: "Rich")))

        _ = handleTask

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(richPushHandlerMock.stopAllCallsCount, 1)
    }

    func test_cancel_whenInvokedFromOutside_expectContentHandlerAndStopAllCalled() async {
        var handleTask: Task<Void, Never>?
        let coordinator = makeCoordinator()
        let request = makeCIORequest()

        await withCheckedContinuation { (richPushEntered: CheckedContinuation<Void, Never>) in
            richPushHandlerMock.startClosure = { _, _ in
                richPushEntered.resume()
            }
            deliveryTrackingMock.trackMetricClosure = { _, _, _ in }

            handleTask = Task {
                await coordinator.handle(
                    request: request,
                    withContentHandler: contentHandlerForTests(),
                    autoTrackDelivery: true
                )
            }
        }
        coordinator.cancel()

        _ = handleTask

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(richPushHandlerMock.stopAllCallsCount, 1)
    }

    // MARK: - Carousel images

    func test_handle_givenCarouselFallbackImageTheSystemRefuses_expectNoCardImageTakesItsPlace() async throws {
        try AppBundleFixture.useApp(withExtensions: ["PushCarousel": AppBundleFixture.carouselExtension], in: diGraphShared)
        let request = makeCIORequest(push: [
            "image": "https://cdn.example.com/fallback.png",
            "carousel": ["v": 1, "cards": [
                ["id": "p-1", "image": "https://cdn.example.com/card-1.png"],
                ["id": "p-2", "image": "https://cdn.example.com/card-2.png"]
            ]]
        ])
        // An error page saved in place of the fallback image, which a notification can't attach.
        let fallbackFile = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)_fallback.html")
        try Data("<html>Not found</html>".utf8).write(to: fallbackFile)
        let card1File = try pngImageFile(), card2File = try pngImageFile()
        httpClientMock.downloadFileClosure = { url, _, onComplete in
            switch url.lastPathComponent {
            case "fallback.png": onComplete(fallbackFile)
            case "card-1.png": onComplete(card1File)
            default: onComplete(card2File)
            }
        }
        let coordinator = makeCoordinator(richPushHandler: NSEPushRichPushRequestHandler(httpClient: httpClientMock))

        await coordinator.handle(request: request, withContentHandler: contentHandlerForTests(), autoTrackDelivery: false)

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(contentHandlerInvocations.first?.attachments.count, 0)
    }

    // MARK: - Expiry while images download

    func test_cancel_givenCarouselWithSomeImagesDownloaded_expectThoseImagesKept() async throws {
        try AppBundleFixture.useApp(withExtensions: ["PushCarousel": AppBundleFixture.carouselExtension], in: diGraphShared)
        let request = makeCIORequest(push: [
            "image": "https://cdn.example.com/fallback.png",
            "carousel": ["v": 1, "cards": [
                ["id": "p-1", "image": "https://cdn.example.com/card-1.png"],
                ["id": "p-2", "image": "https://cdn.example.com/card-2.png"]
            ]]
        ])
        let fallbackFile = try pngImageFile(), card1File = try pngImageFile()
        let card2Requested = expectation(description: "card 2 download requested")
        httpClientMock.downloadFileClosure = { url, _, onComplete in
            switch url.lastPathComponent {
            case "fallback.png": onComplete(fallbackFile)
            case "card-1.png": onComplete(card1File)
            default: card2Requested.fulfill()
            }
        }

        try await expire(request, afterWaitingFor: card2Requested)

        let attachments = try XCTUnwrap(contentHandlerInvocations.first?.attachments)
        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(attachments.count, 2)
        XCTAssertEqual(attachments.last?.identifier, "cio_sdk_carousel_0")
    }

    func test_cancel_givenSingleImageStillDownloading_expectPushShownWithoutImage() async throws {
        let request = makeCIORequest(push: ["image": "https://cdn.example.com/image.png"])
        let imageRequested = expectation(description: "image download requested")
        httpClientMock.downloadFileClosure = { _, _, _ in imageRequested.fulfill() }

        try await expire(request, afterWaitingFor: imageRequested)

        XCTAssertEqual(contentHandlerInvocations.count, 1)
        XCTAssertEqual(contentHandlerInvocations.first?.title, "Original")
        XCTAssertEqual(contentHandlerInvocations.first?.attachments.count, 0)
    }

    func test_cancel_givenCarouselWhoseStopLetsNormalCompletionRun_expectCancelStillDeliversOnceAndStopsDownloads() async {
        let request = makeCIORequest(push: [
            "carousel": ["v": 1, "cards": [
                ["id": "p-1", "image": "https://cdn.example.com/card-1.png"],
                ["id": "p-2", "image": "https://cdn.example.com/card-2.png"]
            ]]
        ])
        var finishRichPush: ((Result<UNNotificationContent, Error>) -> Void)?
        let richPushStarted = expectation(description: "rich push started")
        richPushHandlerMock.startClosure = { _, completion in
            finishRichPush = completion
            richPushStarted.fulfill()
        }
        let handleFinished = DispatchSemaphore(value: 0)
        // Like the real handler, stopping completes the rich push, which lets `handle` run to the end mid-cancel.
        richPushHandlerMock.stopAllClosure = {
            finishRichPush?(.success(self.richContent(title: "Rich")))
            XCTAssertEqual(handleFinished.wait(timeout: .now() + 2), .success)
        }
        let coordinator = makeCoordinator()
        _ = coordinator.prepareNotification(request: request, withContentHandler: contentHandlerForTests())
        Task {
            await coordinator.handle(request: request, withContentHandler: contentHandlerForTests(), autoTrackDelivery: false)
            handleFinished.signal()
        }
        await fulfillment(of: [richPushStarted], timeout: 2)

        coordinator.cancel()

        XCTAssertEqual(contentHandlerInvocations.map(\.title), ["Rich"])
        XCTAssertEqual(httpClientMock.cancelCallsCount, 1)
        XCTAssertEqual(richPushHandlerMock.stopAllCallsCount, 1)
    }

    /// Starts the real rich push download path for `request`, then expires the extension while the delivery metric
    /// and at least one download are still in flight.
    private func expire(_ request: UNNotificationRequest, afterWaitingFor downloadStarted: XCTestExpectation) async throws {
        let coordinator = makeCoordinator(richPushHandler: NSEPushRichPushRequestHandler(httpClient: httpClientMock))
        deliveryTrackingMock.trackMetricClosure = { _, _, _ in }
        _ = coordinator.prepareNotification(request: request, withContentHandler: contentHandlerForTests())
        Task {
            await coordinator.handle(request: request, withContentHandler: contentHandlerForTests(), autoTrackDelivery: true)
        }
        await fulfillment(of: [downloadStarted], timeout: 2)

        coordinator.cancel()
    }
}

// MARK: - Mocks

private final class RichPushDeliveryTrackingMock: RichPushDeliveryTracking {
    var trackMetricCallsCount = 0
    var trackMetricClosure: ((UNNotificationRequest, RichPushDeliveryEvent, @escaping (Result<Void, Error>) -> Void) -> Void)?

    func trackMetric(
        request: UNNotificationRequest,
        event: RichPushDeliveryEvent,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        trackMetricCallsCount += 1
        trackMetricClosure?(request, event, completion)
    }
}

private final class RichPushRequestHandlingMock: RichPushRequestHandling {
    var startCallsCount = 0
    var startClosure: ((UNNotificationRequest, @escaping (Result<UNNotificationContent, Error>) -> Void) -> Void)?

    func start(
        request: UNNotificationRequest,
        completion: @escaping (Result<UNNotificationContent, Error>) -> Void
    ) {
        startCallsCount += 1
        startClosure?(request, completion)
    }

    var stopAllCallsCount = 0
    var stopAllClosure: (() -> Void)?
    func stopAll() {
        stopAllCallsCount += 1
        stopAllClosure?()
    }
}
