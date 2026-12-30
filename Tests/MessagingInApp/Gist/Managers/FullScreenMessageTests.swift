@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import UIKit
import WebKit
import XCTest

/// Shows messages through `ModalMessageManager`, from the message's settings to the view on screen.
class FullScreenMessageTests: UnitTest {
    private let inAppMessageManagerMock = InAppMessageManagerMock()
    private let engineWebMock = EngineWebInstanceMock()
    private let webView = WKWebView()
    private var manager: ModalMessageManager!

    override func setUp() {
        super.setUp()
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.subscribeReturnValue = Task {}
        inAppMessageManagerMock.unsubscribeReturnValue = Task {}
        engineWebMock.underlyingView = webView
        diGraphShared.override(value: inAppMessageManagerMock, forType: InAppMessageManager.self)
        diGraphShared.override(value: EngineWebProviderStub(engineWebMock: engineWebMock), forType: EngineWebProvider.self)
    }

    override func tearDown() {
        manager?.gistView.window?.isHidden = true
        manager = nil
        super.tearDown()
    }

    func test_show_givenFullScreen_expectFullScreenSizeWhateverContentHeight() throws {
        let viewController = try show(["fullScreen": true, "position": "bottom"])

        manager.sizeChanged(width: 300, height: 250)
        try resizeWindow(width: 600, height: 800)

        // Depends on the simulator: the whole window on a phone, a box on a tablet.
        let expected = ModalMessageSizing.fullScreenSize(
            in: CGSize(width: 600, height: 800),
            traits: viewController.traitCollection
        )
        XCTAssertEqual(manager.gistView.frame.size, expected)
        XCTAssertEqual(viewController.position, .center)
    }

    func test_show_givenNotFullScreen_expectContentHeightAndMaxWidth() throws {
        _ = try show(["position": "bottom"])

        manager.sizeChanged(width: 300, height: 250)
        try resizeWindow(width: 600, height: 800)

        XCTAssertEqual(manager.gistView.frame, CGRect(x: 93, y: 550, width: 414, height: 250))
    }

    func test_keyboard_givenFullScreen_expectSizeKeptAndInsetSentUntilItCloses() throws {
        _ = try show(["fullScreen": true])
        try resizeWindow(width: screen.width, height: screen.height)
        let frame = manager.gistView.frame

        postKeyboard(height: 300)
        XCTAssertEqual(manager.gistView.frame, frame)
        // A window that no longer fills the screen, as on iPad.
        try resizeWindow(y: 40, width: screen.width, height: screen.height - 100)
        let resizedFrame = manager.gistView.frame
        postKeyboard(height: 0)

        let keyboardTop = screen.height - 300
        XCTAssertEqual(
            engineWebMock.updateBottomInsetReceivedInvocations,
            [frame.maxY - keyboardTop, 40 + resizedFrame.maxY - keyboardTop, nil]
        )
    }

    func test_keyboard_givenNotFullScreen_expectNoInsetSent() throws {
        _ = try show([:])

        postKeyboard(height: 300)

        XCTAssertFalse(engineWebMock.updateBottomInsetCalled)
    }

    func test_pageScroll_givenFullScreen_expectHeldAtTop() throws {
        _ = try show(["fullScreen": true])

        webView.scrollView.contentOffset.y = 83

        XCTAssertEqual(webView.scrollView.contentOffset.y, 0)
    }

    func test_pageScroll_givenNotFullScreen_expectLeftAlone() throws {
        _ = try show([:])

        webView.scrollView.contentOffset.y = 83

        XCTAssertEqual(webView.scrollView.contentOffset.y, 83)
    }

    func test_accessibilityEscape_givenFullScreen_expectSameDismissalAsCloseButton() throws {
        let viewController = try show(["fullScreen": true])

        XCTAssertTrue(viewController.accessibilityPerformEscape())
        let byEscape = dismissals
        manager.tap(name: "close", action: "gist://close", system: false)

        XCTAssertEqual(byEscape.count, 1)
        XCTAssertEqual(Array(dismissals.dropFirst()), byEscape)
    }

    func test_accessibilityEscape_givenPersistentOrNotFullScreen_expectIgnored() throws {
        for gist in [["fullScreen": true, "persistent": true], ["fullScreen": false]] {
            XCTAssertFalse(try show(gist).accessibilityPerformEscape(), "\(gist)")
        }
        XCTAssertEqual(dismissals, [])
    }

    func test_show_expectWindowIsAccessibilityModalOnlyInFullScreen() throws {
        for fullScreen in [true, false] {
            _ = try show(["fullScreen": fullScreen])

            XCTAssertEqual(manager.gistView.window?.accessibilityViewIsModal, fullScreen)
        }
    }

    private var dismissals: [InAppMessageAction] {
        inAppMessageManagerMock.dispatchReceivedInvocations.map(\.action).filter {
            if case .dismissMessage = $0 { return true }
            return false
        }
    }

    private let screen = UIScreen.main.bounds

    /// Docked at the bottom of the screen. Hidden when the height is zero.
    private func postKeyboard(height: CGFloat) {
        let frame = CGRect(x: 0, y: screen.height - height, width: screen.width, height: 300)
        NotificationCenter.default.post(
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil,
            userInfo: [UIResponder.keyboardFrameEndUserInfoKey: frame, UIResponder.keyboardAnimationDurationUserInfoKey: 0.0]
        )
    }

    private func show(_ gist: [String: Any]) throws -> GistModalViewController {
        manager?.gistView.window?.isHidden = true
        let message = Message(messageId: "test-message", queueId: "test-queue", properties: ["gist": gist])
        manager = ModalMessageManager(state: InAppMessageState(siteId: "test-site", dataCenter: "US"), message: message)
        manager.isMessageLoaded = true
        manager.onMessageDisplayed()
        return try XCTUnwrap(manager.gistView.delegate as? GistModalViewController)
    }

    private func resizeWindow(y: CGFloat = 0, width: CGFloat, height: CGFloat) throws {
        let window = try XCTUnwrap(manager.gistView.window)
        window.frame = CGRect(x: 0, y: y, width: width, height: height)
        window.layoutIfNeeded()
    }
}
