import SharedTests
import UIKit
import XCTest

@testable import CioInternalCommon
@testable import CioMessagingInApp

class ModalViewManagerTest: UnitTest {
    // The modal holds the app's root weakly, and only this window keeps it alive.
    private let appWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: 874, height: 402))

    private func showModal(over appRoot: UIViewController?) -> UIViewController {
        appWindow.rootViewController = appRoot
        let manager = ModalViewManagerWithAppWindow(gistView: GistView(message: Message(messageId: "test", properties: nil), engineView: UIView()), position: .center, overlayColor: nil)
        manager.appWindowStub = appRoot == nil ? nil : appWindow
        manager.showModalView {}
        return manager.viewController
    }

    func test_showModalView_givenAppLockedToLandscape_expectModalLockedToLandscape() {
        let modal = showModal(over: LockedViewController(orientations: .landscape, hidesStatusBar: true))

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
        XCTAssertTrue(modal.prefersStatusBarHidden)
    }

    func test_showModalView_givenFullScreenViewControllerOverApp_expectModalFollowsIt() {
        let appRoot = LockedViewController(orientations: .portrait, hidesStatusBar: false)
        let video = LockedViewController(orientations: .landscape, hidesStatusBar: true)
        video.modalPresentationStyle = .fullScreen
        appRoot.presentedStub = video

        let modal = showModal(over: appRoot)

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
        XCTAssertTrue(modal.prefersStatusBarHidden)
    }

    func test_showModalView_givenSheetOverApp_expectModalFollowsApp() {
        let appRoot = LockedViewController(orientations: .landscape, hidesStatusBar: true)
        let sheet = LockedViewController(orientations: .all, hidesStatusBar: false)
        sheet.modalPresentationStyle = .pageSheet
        appRoot.presentedStub = sheet

        let modal = showModal(over: appRoot)

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
        XCTAssertTrue(modal.prefersStatusBarHidden)
    }

    func test_showModalView_givenNoAppWindow_expectSystemDefaults() {
        let modal = showModal(over: nil)

        XCTAssertEqual(modal.supportedInterfaceOrientations, UIViewController().supportedInterfaceOrientations)
        XCTAssertFalse(modal.prefersStatusBarHidden)
    }
}

/// Unit tests have no window scene, which is where the SDK looks for the app's window.
private class ModalViewManagerWithAppWindow: ModalViewManager {
    var appWindowStub: UIWindow?

    override var appWindow: UIWindow? { appWindowStub }
}

private class LockedViewController: UIViewController {
    private let orientations: UIInterfaceOrientationMask
    private let hidesStatusBar: Bool
    var presentedStub: UIViewController?

    init(orientations: UIInterfaceOrientationMask, hidesStatusBar: Bool) {
        self.orientations = orientations
        self.hidesStatusBar = hidesStatusBar
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { orientations }
    override var prefersStatusBarHidden: Bool { hidesStatusBar }
    override var presentedViewController: UIViewController? { presentedStub }
}
