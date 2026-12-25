@testable import CioInternalCommon
@_spi(Internal) @testable import CioMessagingPush
@testable import CioMessagingPushCarousel
import ImageIO
import SharedTests
import UIKit
import UserNotifications
import XCTest

class PushCarouselViewControllerTests: XCTestCase {
    private var viewController: PushCarouselViewController!
    private var window: UIWindow!
    private var appGroup: PushCarouselAppGroup!
    private let carouselPayload: [AnyHashable: Any] = [
        "CIO-Delivery-ID": "delivery-1",
        "CIO-Delivery-Token": "token-1",
        "CIO": ["push": [
            "link": "app://picks",
            "carousel": ["v": 1, "cards": [
                ["id": "p-1", "image": "https://cdn.example.com/1.png", "title": "Summer sneakers", "subtitle": "New this week"],
                ["id": "p-2", "image": "https://cdn.example.com/2.png", "title": "Rain jackets", "link": "app://picks/jackets"],
                ["id": "p-3", "image": "https://cdn.example.com/3.png", "title": "Weekend bags"]
            ]]
        ]]
    ]

    override func setUpWithError() throws {
        try super.setUpWithError()
        appGroup = PushCarouselAppGroup(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try appGroup.markSharedWithApp()
        // The image host answers cards with a blue image, so they can't be mistaken for the red attachments. Files
        // named `broken-…` get it with a 404, like a CDN's placeholder, and files named `slow-…` never get an answer.
        let blueImage = try XCTUnwrap(pngImage(size: CGSize(width: 2, height: 1), color: .blue))
        StubURLProtocol.respond = { request in
            let file = request.url?.lastPathComponent ?? ""
            return file.hasPrefix("slow") ? nil : (file.hasPrefix("broken") ? 404 : 200, blueImage)
        }

        viewController = PushCarouselViewController()
        viewController.appGroup = appGroup
        viewController.downloadConfiguration = StubURLProtocol.configuration
        viewController.loadViewIfNeeded()
    }

    func test_show_givenCarousel_expectFirstCard() {
        showCarousel(content(userInfo: carouselPayload))

        XCTAssertEqual(viewController.titleLabel.text, "Summer sneakers")
        XCTAssertEqual(viewController.subtitleLabel.text, "New this week")
        XCTAssertEqual(viewController.cardView.accessibilityValue, "Card 1 of 3")
    }

    func test_show_givenCardWithoutText_expectVoiceOverReadsThePushTitleAndPosition() {
        showCarousel(content(userInfo: carouselPayload(textlessCards: [1])))

        tap(viewController.nextButton)

        XCTAssertEqual(viewController.cardView.accessibilityLabel, "This week's picks")
        XCTAssertEqual(viewController.cardView.accessibilityValue, "Card 2 of 3")
    }

    func test_show_givenTranslatedAccessibilityLabels_expectVoiceOverReadsThem() {
        let viewController = TranslatedPushCarouselViewController()
        viewController.appGroup = appGroup
        viewController.downloadConfiguration = StubURLProtocol.configuration
        viewController.loadViewIfNeeded()

        showCarousel(content(userInfo: carouselPayload), in: viewController)

        XCTAssertEqual(viewController.nextButton.accessibilityLabel, "Carte suivante")
        XCTAssertEqual(viewController.previousButton.accessibilityLabel, "Carte précédente")
        XCTAssertEqual(viewController.cardView.accessibilityCustomActions?.map(\.name), ["Carte suivante", "Carte précédente"])
        XCTAssertEqual(viewController.cardView.accessibilityHint, "Ouvre cette carte dans l'app")
        XCTAssertEqual(viewController.cardView.accessibilityValue, "Carte 1 sur 3")

        viewController.show(content(userInfo: [:]), requestIdentifier: "request-2")

        XCTAssertEqual(viewController.cardView.accessibilityHint, "Ouvre l'app")
    }

    func test_show_givenFiveCards_expectOnlyTheShownCardAndTheOnesBesideItDecoded() throws {
        try showCarousel(content(userInfo: fiveCardPayload(), attachments: redAttachments(forCards: 0 ..< 5)))
        letQueuedImageWorkFinish()

        XCTAssertEqual(Set(viewController.images.keys), [4, 0, 1])

        tap(viewController.nextButton)
        tap(viewController.nextButton)
        letQueuedImageWorkFinish()

        XCTAssertEqual(Set(viewController.images.keys), [1, 2, 3])
        XCTAssertTrue(try isRed(XCTUnwrap(viewController.imageView.image)))
    }

    func test_show_givenTheFirstCardsImageFails_expectTheCardsShownFirstDecodedOnce() throws {
        try checkFirstRender(content(userInfo: fiveCardPayload(), attachments: redAttachments(forCards: 1 ..< 5))) {
            XCTAssertEqual(self.viewController.titleLabel.text, "Card 2")
            XCTAssertEqual(Set(self.viewController.images.keys), [4, 1, 2])
        }
    }

    func test_show_givenTheFirstTwoCardsImagesFail_expectTheFirstCardShownWithoutASpinner() throws {
        try checkFirstRender(content(userInfo: fiveCardPayload(), attachments: redAttachments(forCards: 2 ..< 5))) {
            XCTAssertEqual(self.viewController.titleLabel.text, "Card 3")
            XCTAssertFalse(self.viewController.spinner.isAnimating)
            XCTAssertEqual(self.viewController.imageView.image.map(self.isRed), true)
        }
    }

    func test_arrows_expectTouchTargetsOfAtLeast44Points() {
        viewController.view.frame = CGRect(x: 0, y: 0, width: 320, height: 400)
        showCarousel(content(userInfo: carouselPayload))

        viewController.view.layoutIfNeeded()

        for arrow in [viewController.previousButton, viewController.nextButton] {
            XCTAssertGreaterThanOrEqual(arrow.bounds.width, 44)
            XCTAssertGreaterThanOrEqual(arrow.bounds.height, 44)
        }
    }

    func test_arrows_expectCardsWrapAroundAtBothEnds() {
        showCarousel(content(userInfo: carouselPayload))

        tap(viewController.previousButton)
        XCTAssertEqual(viewController.titleLabel.text, "Weekend bags")

        tap(viewController.nextButton)
        tap(viewController.nextButton)
        XCTAssertEqual(viewController.titleLabel.text, "Rain jackets")
    }

    func test_swipe_givenLeftToRightLanguage_expectSwipeLeftShowsNextCard() throws {
        showCarousel(content(userInfo: carouselPayload))

        try swipe(.left)
        XCTAssertEqual(viewController.titleLabel.text, "Rain jackets")

        try swipe(.right)
        try swipe(.right)
        XCTAssertEqual(viewController.titleLabel.text, "Weekend bags")
    }

    func test_swipe_givenRightToLeftLanguage_expectSwipeLeftShowsPreviousCard() throws {
        viewController.view.semanticContentAttribute = .forceRightToLeft
        showCarousel(content(userInfo: carouselPayload))

        try swipe(.left)
        XCTAssertEqual(viewController.titleLabel.text, "Weekend bags")

        try swipe(.right)
        try swipe(.right)
        XCTAssertEqual(viewController.titleLabel.text, "Rain jackets")
    }

    func test_tapCard_expectAppSeesThatCardForThisNotification() {
        showCarousel(content(userInfo: carouselPayload))
        tap(viewController.nextButton)

        viewController.openCurrentCard()

        XCTAssertEqual(
            appGroup.selection(forRequestIdentifier: "request-1", userInfo: carouselPayload),
            PushCarouselSelection(cardId: "p-2", deepLink: URL(string: "app://picks/jackets"))
        )
    }

    func test_tapCard_givenCardWithoutImageBeforeIt_expectTappedCardsOwnIdAndImage() throws {
        var payload = carouselPayload
        payload["CIO"] = ["push": ["link": "app://picks", "carousel": ["v": 1, "cards": [
            ["id": "p-1", "image": "https://cdn.example.com/1.png", "title": "Summer sneakers"],
            ["id": "p-2", "title": "Rain jackets"],
            ["id": "p-3", "image": "https://cdn.example.com/3.png", "title": "Weekend bags"]
        ]]]]
        // The Notification Service Extension attaches the second card that has an image, p-3, as card 1.
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_carousel_1", url: pngImageFile(color: .red))
        showCarousel(content(userInfo: payload, attachments: [attachment]))

        tap(viewController.nextButton)

        XCTAssertEqual(viewController.titleLabel.text, "Weekend bags")
        XCTAssertEqual(viewController.cardView.accessibilityValue, "Card 2 of 2")
        XCTAssertTrue(try isRed(XCTUnwrap(waitForImage())))
        viewController.openCurrentCard()
        XCTAssertEqual(appGroup.selection(forRequestIdentifier: "request-1", userInfo: payload)?.cardId, "p-3")
    }

    func test_show_givenRefusedCarousel_expectFallbackTitleAndBodyWithoutArrows() {
        var payload = carouselPayload
        payload["CIO"] = ["push": ["link": "app://picks", "carousel": ["v": 2, "cards": []]]]

        viewController.show(content(userInfo: payload), requestIdentifier: "request-1")

        XCTAssertEqual(viewController.titleLabel.text, "This week's picks")
        XCTAssertEqual(viewController.subtitleLabel.text, "Three picks for you")
        XCTAssertTrue(viewController.previousButton.isHidden)
        XCTAssertTrue(viewController.nextButton.isHidden)
    }

    func test_show_givenACardImageFails_expectThatCardSkipped() {
        viewController.show(content(userInfo: carouselPayload(brokenCards: [1])), requestIdentifier: "request-1")

        waitUntil { self.viewController.cardView.accessibilityValue == "Card 1 of 2" }
        tap(viewController.nextButton)
        XCTAssertEqual(viewController.titleLabel.text, "Weekend bags")
    }

    func test_show_givenACardStillLoading_expectNoCardShownAndATapOpensThePush() {
        viewController.show(content(userInfo: carouselPayload(slowCards: [0])), requestIdentifier: "request-1")

        XCTAssertTrue(viewController.spinner.isAnimating)
        XCTAssertTrue(viewController.nextButton.isHidden)
        XCTAssertEqual(viewController.titleLabel.text, " ")
        XCTAssertEqual(viewController.cardView.accessibilityLabel, "This week's picks, Three picks for you")
        XCTAssertNil(viewController.cardView.accessibilityValue)
        XCTAssertEqual(viewController.cardView.accessibilityCustomActions?.count, 0)

        tap(viewController.nextButton)
        viewController.openCurrentCard()

        XCTAssertEqual(viewController.titleLabel.text, " ")
        XCTAssertNil(appGroup.selection(forRequestIdentifier: "request-1", userInfo: carouselPayload(slowCards: [0])))
    }

    func test_show_givenACardStillLoadingWhenTheWaitEnds_expectOnlyTheLoadedCardsShownInOrder() throws {
        let payload = carouselPayload(slowCards: [0])
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_carousel_1", url: pngImageFile(color: .red))
        viewController.cardWait = 0.2

        showCarousel(content(userInfo: payload, attachments: [attachment]))

        XCTAssertEqual(viewController.titleLabel.text, "Rain jackets")
        XCTAssertEqual(viewController.cardView.accessibilityValue, "Card 1 of 2")
        // Only the card left out had a subtitle, so no line is kept for one.
        XCTAssertTrue(viewController.subtitleLabel.isHidden)
        XCTAssertTrue(try isRed(XCTUnwrap(viewController.imageView.image)))
        XCTAssertFalse(viewController.spinner.isAnimating)
        tap(viewController.nextButton)
        tap(viewController.nextButton)
        XCTAssertEqual(viewController.titleLabel.text, "Rain jackets")
        tap(viewController.nextButton)
        viewController.openCurrentCard()
        XCTAssertEqual(appGroup.selection(forRequestIdentifier: "request-1", userInfo: payload)?.cardId, "p-3")
    }

    func test_show_givenFewerThanTwoCardsLoadedWhenTheWaitEnds_expectFallback() {
        viewController.cardWait = 0.2

        viewController.show(content(userInfo: carouselPayload(slowCards: [1, 2])), requestIdentifier: "request-1")

        waitUntil { self.viewController.titleLabel.text == "This week's picks" }
        XCTAssertTrue(viewController.nextButton.isHidden)
        XCTAssertFalse(viewController.spinner.isAnimating)
    }

    func test_show_givenNewerNotificationWhileImagesLoad_expectNewerCarouselShown() throws {
        viewController.show(content(userInfo: carouselPayload(slowCards: [0, 1, 2])), requestIdentifier: "request-1")
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_carousel_0", url: pngImageFile(color: .red))

        viewController.show(content(userInfo: carouselPayload, attachments: [attachment]), requestIdentifier: "request-2")
        // Showing the newer carousel cancels the first one's downloads, which then report back as failures.
        letCancelledDownloadsReportBack()

        XCTAssertTrue(try isRed(XCTUnwrap(waitForImage())))
        XCTAssertFalse(viewController.nextButton.isHidden)
        XCTAssertEqual(viewController.cardView.accessibilityValue, "Card 1 of 3")
    }

    func test_show_givenFewerThanTwoCardsWithImages_expectFallback() {
        viewController.show(content(userInfo: carouselPayload(brokenCards: [1, 2])), requestIdentifier: "request-1")

        waitUntil { self.viewController.titleLabel.text == "This week's picks" }
        XCTAssertTrue(viewController.nextButton.isHidden)
    }

    func test_show_givenAppGroupTheAppDoesNotUse_expectFallback() {
        useAppGroupTheAppDoesNotUse()

        viewController.show(content(userInfo: carouselPayload), requestIdentifier: "request-1")

        XCTAssertEqual(viewController.titleLabel.text, "This week's picks")
    }

    func test_show_givenFallbackWithOnlyACardImageAttached_expectNoImage() throws {
        useAppGroupTheAppDoesNotUse()
        let cardImage = try UNNotificationAttachment(identifier: "cio_sdk_carousel_0", url: pngImageFile(color: .red))

        viewController.show(content(userInfo: carouselPayload, attachments: [cardImage]), requestIdentifier: "request-1")
        letQueuedImageWorkFinish()

        XCTAssertEqual(viewController.titleLabel.text, "This week's picks")
        XCTAssertTrue(viewController.imageView.isHidden)
        XCTAssertNil(viewController.imageView.image)
    }

    func test_show_givenCardImageAttached_expectAttachedImageShown() throws {
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_carousel_0", url: pngImageFile(color: .red))

        viewController.show(content(userInfo: carouselPayload, attachments: [attachment]), requestIdentifier: "request-1")

        XCTAssertTrue(try isRed(XCTUnwrap(waitForImage())))
    }

    func test_show_givenCardImageNotAttached_expectDownloadedImageShown() throws {
        viewController.show(content(userInfo: carouselPayload), requestIdentifier: "request-1")

        XCTAssertFalse(try isRed(XCTUnwrap(waitForImage())))
    }

    func test_show_givenSquareCardImage_expectItsMiddleCroppedToThe2To1Card() throws {
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_carousel_0", url: squareImageWithGreenBandsFile())
        viewController.view.frame = CGRect(x: 0, y: 0, width: 320, height: 400)

        viewController.show(content(userInfo: carouselPayload, attachments: [attachment]), requestIdentifier: "request-1")

        let image = try XCTUnwrap(waitForImage())
        XCTAssertEqual(image.size.width / image.size.height, 2)
        // A stretched image would keep the green bands at its top and bottom edges.
        let cgImage = try XCTUnwrap(image.cgImage)
        for row in [0, cgImage.height - 1] {
            let edge = try XCTUnwrap(cgImage.cropping(to: CGRect(x: 0, y: row, width: cgImage.width, height: 1)))
            XCTAssertTrue(isRed(UIImage(cgImage: edge)), "row \(row)")
        }
    }

    func test_show_givenCarousel_expectImageAt2To1() {
        showInWindow(width: 320)

        showCarousel(content(userInfo: carouselPayload))

        XCTAssertEqual(viewController.imageView.frame.width, 296)
        XCTAssertEqual(viewController.imageView.frame.height, 148, accuracy: 0.5)
    }

    func test_show_givenAViewTooWideForTheScreen_expectTheWholeCardWithinWhatIOSShows() {
        // A 2:1 image as wide as this window would be as tall as the screen, as on a phone held sideways.
        let screenHeight = UIScreen.main.bounds.height
        showInWindow(width: screenHeight * 2)

        showCarousel(content(userInfo: carouselPayload))

        XCTAssertLessThanOrEqual(viewController.preferredContentSize.height, screenHeight - 141)
        XCTAssertGreaterThan(viewController.imageView.bounds.height, screenHeight / 3)
        XCTAssertEqual(viewController.imageView.contentMode, .scaleAspectFit)
        for label in [viewController.titleLabel, viewController.subtitleLabel] {
            XCTAssertGreaterThanOrEqual(label.bounds.height, label.intrinsicContentSize.height)
        }
    }

    func test_show_givenFallbackWithoutImage_expectNoSpaceKeptForTheImage() {
        viewController.view.frame = CGRect(x: 0, y: 0, width: 320, height: 400)

        viewController.show(content(userInfo: [:]), requestIdentifier: "request-1")
        viewController.view.layoutIfNeeded()

        XCTAssertEqual(viewController.imageView.frame.height, 0)
    }

    func test_cardImage_givenSidewaysPhoto_expectDecodedWideEnoughToFillTheCard() throws {
        // Stored 2000 × 1500 and marked to turn a quarter, so it shows 1500 wide and 2000 tall.
        let file = try imageFile(pixelWidth: 2000, pixelHeight: 1500, orientation: .right)
        let card = CGSize(width: 320, height: 160)

        let decoded = try XCTUnwrap(PushCarouselViewController.decodedCardImage(atFile: file, size: card, scale: 3))

        XCTAssertGreaterThanOrEqual(decoded.width, 960)
        XCTAssertLessThan(decoded.width, decoded.height)
    }

    func test_cardImage_givenVeryTallImage_expectDecodedNoLargerThanTwiceTheCard() throws {
        let file = try imageFile(pixelWidth: 400, pixelHeight: 8000)
        let card = CGSize(width: 320, height: 160)

        let decoded = try XCTUnwrap(PushCarouselViewController.decodedCardImage(atFile: file, size: card, scale: 3))

        XCTAssertLessThanOrEqual(max(decoded.width, decoded.height), 1920)
        XCTAssertEqual(Double(decoded.height) / Double(decoded.width), 20, accuracy: 1)
        XCTAssertEqual(PushCarouselViewController.cardImage(atFile: file, size: card, scale: 3)?.size, card)
    }

    func test_show_givenAttachedCardImageThatDoesNotDecode_expectDownloadedImageShown() throws {
        let file = try pngImageFile(color: .red)
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_carousel_0", url: file)
        try Data("not an image".utf8).write(to: file)

        viewController.show(content(userInfo: carouselPayload, attachments: [attachment]), requestIdentifier: "request-1")

        XCTAssertFalse(try isRed(XCTUnwrap(waitForImage())))
    }

    func test_show_givenFallbackAttachmentThatIsNotAnImage_expectNoEmptyImageBox() throws {
        let file = try pngImageFile(color: .red)
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_fallback", url: file)
        try Data("not an image".utf8).write(to: file)

        viewController.show(content(userInfo: [:], attachments: [attachment]), requestIdentifier: "request-1")
        letQueuedImageWorkFinish()

        XCTAssertTrue(viewController.imageView.isHidden)
        XCTAssertNil(viewController.imageView.image)
    }

    func test_show_givenFallbackWithImageAfterOneWithout_expectImageShown() throws {
        viewController.show(content(userInfo: [:]), requestIdentifier: "request-1")
        let attachment = try UNNotificationAttachment(identifier: "cio_sdk_fallback", url: pngImageFile(color: .red))

        viewController.show(content(userInfo: [:], attachments: [attachment]), requestIdentifier: "request-2")

        waitUntil { !self.viewController.imageView.isHidden && self.viewController.imageView.image != nil }
    }

    /// A window gives the view a screen, whose height limits the card's.
    private func showInWindow(width: CGFloat) {
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: UIScreen.main.bounds.height))
        window.rootViewController = viewController
        window.isHidden = false
    }

    /// `sendActions(for:)` needs a running `UIApplication`, which this test bundle doesn't have.
    private func tap(_ button: UIButton) {
        for target in button.allTargets {
            button.actions(forTarget: target, forControlEvent: .touchUpInside)?.forEach {
                _ = (target as NSObject).perform(Selector($0))
            }
        }
    }

    private func isRed(_ image: UIImage) -> Bool {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        image.cgImage.map { context?.draw($0, in: CGRect(x: 0, y: 0, width: 1, height: 1)) }
        return pixel[0] > 200 && pixel[2] < 50
    }

    /// Shows a carousel and waits until no card is loading, which is when its cards show.
    private func showCarousel(_ content: UNNotificationContent, in viewController: PushCarouselViewController? = nil) {
        let viewController = viewController ?? self.viewController!
        viewController.show(content, requestIdentifier: "request-1")
        XCTAssertFalse(viewController.loadingCards.isEmpty)
        waitUntil { viewController.loadingCards.isEmpty }
    }

    /// Shows a carousel whose cards without an attachment fail to load at once, and runs `check` right after its cards
    /// show. The failed cards report back during `show`, and the attached cards' first decodes report back before the
    /// block queued here, so `check` runs once every card has loaded or failed. An image decoded again can only report
    /// back after it, so `check` sees the cards as they first show.
    private func checkFirstRender(_ content: UNNotificationContent, check: @escaping () -> Void) {
        let graph = DIGraphShared.shared
        let runner = graph.httpRequestRunner
        graph.override(value: FailingDownloads() as HttpRequestRunner, forType: HttpRequestRunner.self)
        viewController.show(content, requestIdentifier: "request-1")
        graph.override(value: runner, forType: HttpRequestRunner.self)

        let checked = expectation(description: "checked the cards as they first show")
        PushCarouselViewController.imageQueue.async {
            DispatchQueue.main.async {
                check()
                checked.fulfill()
            }
        }
        wait(for: [checked], timeout: 5)
    }

    private func waitForImage() -> UIImage? {
        waitUntil { self.viewController.imageView.image != nil }
        return viewController.imageView.image
    }

    private func waitUntil(_ condition: @escaping () -> Bool) {
        wait(for: [expectation(for: NSPredicate { _, _ in condition() }, evaluatedWith: nil)], timeout: 2)
    }

    /// Lets the decodes already queued finish, then what they hand to the main queue.
    private func letQueuedImageWorkFinish() {
        PushCarouselViewController.imageQueue.sync {}
        let mainQueueRan = expectation(description: "main queue ran")
        DispatchQueue.main.async { mainQueueRan.fulfill() }
        wait(for: [mainQueueRan], timeout: 2)
    }

    /// Runs the main queue for a moment, so cancelled downloads' failures arrive before the test checks what they'd
    /// change. URLSession gives no signal once a cancelled task's handler has run, so this one waits on time.
    private func letCancelledDownloadsReportBack() {
        let nothingExpected = expectation(description: "nothing expected")
        nothingExpected.isInverted = true
        wait(for: [nothingExpected], timeout: 0.5)
    }

    /// Runs the view's own recognizer for swipes toward `direction`.
    private func swipe(_ direction: UISwipeGestureRecognizer.Direction) throws {
        let swipes = viewController.view.gestureRecognizers?.compactMap { $0 as? UISwipeGestureRecognizer }
        try viewController.cardSwiped(XCTUnwrap(swipes?.first { $0.direction == direction }))
    }

    /// A red JPEG of that many pixels, with `orientation` in its metadata.
    private func imageFile(pixelWidth: Int, pixelHeight: Int, orientation: CGImagePropertyOrientation = .up) throws -> URL {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: pixelWidth, height: pixelHeight), format: format).image { context in
            UIColor.red.setFill()
            context.fill(context.format.bounds)
        }
        let destination = try XCTUnwrap(CGImageDestinationCreateWithURL(file as CFURL, "public.jpeg" as CFString, 1, nil))
        try CGImageDestinationAddImage(destination, XCTUnwrap(image.cgImage), [kCGImagePropertyOrientation: orientation.rawValue] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        return file
    }

    /// A 40 × 40 image, green in its top and bottom 8 rows and red between, so a centre crop to 2:1 shows only red.
    private func squareImageWithGreenBandsFile() throws -> URL {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).png")
        let png = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 8, width: 40, height: 24))
        }.pngData()
        try XCTUnwrap(png).write(to: file)
        return file
    }

    private func useAppGroupTheAppDoesNotUse() {
        viewController.appGroup = PushCarouselAppGroup(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    }

    /// The carousel with the images of `brokenCards` (0-based) answered with an HTTP error, those of `slowCards` never
    /// answered, and `textlessCards` without a title or subtitle.
    private func carouselPayload(brokenCards: Set<Int> = [], slowCards: Set<Int> = [], textlessCards: Set<Int> = []) -> [AnyHashable: Any] {
        var payload = carouselPayload
        var push = (payload["CIO"] as? [String: Any])?["push"] as? [String: Any] ?? [:]
        var carousel = push["carousel"] as? [String: Any] ?? [:]
        let cards = (carousel["cards"] as? [[String: Any]] ?? []).enumerated().map { index, card -> [String: Any] in
            var card = card
            if brokenCards.contains(index) { card["image"] = "https://cdn.example.com/broken-\(index).png" }
            if slowCards.contains(index) { card["image"] = "https://cdn.example.com/slow-\(index).png" }
            if textlessCards.contains(index) {
                card["title"] = nil
                card["subtitle"] = nil
            }
            return card
        }
        carousel["cards"] = cards
        push["carousel"] = carousel
        payload["CIO"] = ["push": push]
        return payload
    }

    private func fiveCardPayload() -> [AnyHashable: Any] {
        var payload = carouselPayload
        let cards = (1 ... 5).map { ["id": "p-\($0)", "image": "https://cdn.example.com/\($0).png", "title": "Card \($0)"] }
        payload["CIO"] = ["push": ["link": "app://picks", "carousel": ["v": 1, "cards": cards]]]
        return payload
    }

    /// The Notification Service Extension's attachments for `cards`, each a red image.
    private func redAttachments(forCards cards: Range<Int>) throws -> [UNNotificationAttachment] {
        try cards.map { try UNNotificationAttachment(identifier: "cio_sdk_carousel_\($0)", url: pngImageFile(color: .red)) }
    }

    private func content(userInfo: [AnyHashable: Any], attachments: [UNNotificationAttachment] = []) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "This week's picks"
        content.body = "Three picks for you"
        content.userInfo = userInfo
        content.attachments = attachments
        return content
    }
}

private class TranslatedPushCarouselViewController: PushCarouselViewController {
    override var carouselAccessibilityLabels: PushCarouselAccessibilityLabels {
        PushCarouselAccessibilityLabels(
            nextCard: "Carte suivante",
            previousCard: "Carte précédente",
            openCardHint: "Ouvre cette carte dans l'app",
            openPushHint: "Ouvre l'app",
            cardPosition: { "Carte \($0) sur \($1)" }
        )
    }
}

/// Fails every download at once, so a card without an attachment fails without waiting on URLSession.
private final class FailingDownloads: UrlRequestHttpRequestRunner {
    override func downloadFile(url: URL, fileType: DownloadFileType, session: URLSession, onComplete: @escaping (URL?) -> Void) {
        onComplete(nil)
    }
}
