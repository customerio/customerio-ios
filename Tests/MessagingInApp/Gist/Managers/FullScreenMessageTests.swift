@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import UIKit
import XCTest

/// Shows messages through `ModalMessageManager`, from the message's settings to the view on screen.
class FullScreenMessageTests: UnitTest {
    private let inAppMessageManagerMock = InAppMessageManagerMock()
    private let engineWebMock = EngineWebInstanceMock()
    private var manager: ModalMessageManager!

    override func setUp() {
        super.setUp()
        inAppMessageManagerMock.dispatchReturnValue = Task {}
        inAppMessageManagerMock.subscribeReturnValue = Task {}
        inAppMessageManagerMock.unsubscribeReturnValue = Task {}
        engineWebMock.underlyingView = UIView()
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

    private func show(_ gist: [String: Any]) throws -> GistModalViewController {
        let message = Message(messageId: "test-message", queueId: "test-queue", properties: ["gist": gist])
        manager = ModalMessageManager(state: InAppMessageState(siteId: "test-site", dataCenter: "US"), message: message)
        manager.isMessageLoaded = true
        manager.onMessageDisplayed()
        return try XCTUnwrap(manager.gistView.delegate as? GistModalViewController)
    }

    private func resizeWindow(width: CGFloat, height: CGFloat) throws {
        let window = try XCTUnwrap(manager.gistView.window)
        window.frame = CGRect(x: 0, y: 0, width: width, height: height)
        window.layoutIfNeeded()
    }
}
