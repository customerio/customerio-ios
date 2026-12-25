import SharedTests
import UIKit
import XCTest

@testable import CioInternalCommon
@testable import CioMessagingInApp

class ModalViewManagerTest: UnitTest {
    // The modal holds the app's window weakly.
    private let appWindow = UIWindow()
    private var managers: [ModalViewManager] = []

    private func makeManager(colorScheme: ColorScheme = .auto) -> ModalViewManagerWithAppWindow {
        let gistView = GistView(message: Message(messageId: "test", properties: nil), engineView: UIView())
        let manager = ModalViewManagerWithAppWindow(gistView: gistView, position: .center, overlayColor: nil, colorScheme: colorScheme)
        managers.append(manager)
        return manager
    }

    override func tearDown() {
        managers.forEach { $0.window?.isHidden = true }
        appWindow.isHidden = true
        super.tearDown()
    }

    private func showModal(over appRoot: UIViewController?, colorScheme: ColorScheme = .auto) -> UIViewController {
        appWindow.rootViewController = appRoot
        let manager = makeManager(colorScheme: colorScheme)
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

    func test_showModalView_givenOverlayThatTurnsOverLockedApp_expectAppLock() {
        let appRoot = LockedViewController(orientations: .portrait, hidesStatusBar: false)
        let overlay = LockedViewController(orientations: .allButUpsideDown, hidesStatusBar: false)
        overlay.modalPresentationStyle = .overFullScreen
        appRoot.presentedStub = overlay

        XCTAssertEqual(showModal(over: appRoot).supportedInterfaceOrientations, .portrait)
    }

    func test_showModalView_givenLockedOverlayOverAppThatTurns_expectOverlayLock() {
        let appRoot = LockedViewController(orientations: .allButUpsideDown, hidesStatusBar: false)
        let overlay = LockedViewController(orientations: .portrait, hidesStatusBar: false)
        overlay.modalPresentationStyle = .overFullScreen
        appRoot.presentedStub = overlay

        XCTAssertEqual(showModal(over: appRoot).supportedInterfaceOrientations, .portrait)
    }

    func test_showModalView_givenViewControllerOverAppThatLeavesStatusBarAlone_expectAppStatusBar() {
        let appRoot = LockedViewController(orientations: .portrait, hidesStatusBar: true)
        let overlay = LockedViewController(orientations: .landscape, hidesStatusBar: false)
        overlay.modalPresentationStyle = .overFullScreen
        appRoot.presentedStub = overlay

        let modal = showModal(over: appRoot)

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
        XCTAssertTrue(modal.prefersStatusBarHidden)
    }

    func test_showModalView_givenContainerThatAsksItsChild_expectStatusBarOfChild() {
        let tabs = UITabBarController()
        tabs.viewControllers = [LockedViewController(orientations: .all, hidesStatusBar: true, statusBarStyle: .lightContent)]

        let modal = showModal(over: tabs)

        XCTAssertTrue(modal.prefersStatusBarHidden)
        XCTAssertEqual(modal.preferredStatusBarStyle, .lightContent)
    }

    func test_showModalView_givenAppWithLightStatusBarText_expectLightText() {
        let appRoot = LockedViewController(orientations: .all, hidesStatusBar: false, statusBarStyle: .lightContent)

        XCTAssertEqual(showModal(over: appRoot).preferredStatusBarStyle, .lightContent)
    }

    func test_showModalView_givenDefaultStatusBarText_expectTextForAppModeNotModalMode() {
        appWindow.isHidden = false
        for (appMode, modalMode, expected) in [
            (UIUserInterfaceStyle.light, ColorScheme.dark, UIStatusBarStyle.darkContent),
            (.dark, .light, .lightContent)
        ] {
            appWindow.overrideUserInterfaceStyle = appMode
            let modal = showModal(over: LockedViewController(orientations: .all, hidesStatusBar: false), colorScheme: modalMode)

            XCTAssertEqual(modal.preferredStatusBarStyle, expected)
        }
    }

    func test_showModalView_givenAppReplacesItsRootWhileShown_expectModalFollowsNewRoot() {
        let modal = showModal(over: LockedViewController(orientations: .portrait, hidesStatusBar: false))

        appWindow.rootViewController = LockedViewController(orientations: .landscape, hidesStatusBar: true)

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
        XCTAssertTrue(modal.prefersStatusBarHidden)
    }

    func test_showModalView_givenNoAppWindow_expectSystemDefaults() {
        let modal = showModal(over: nil)

        XCTAssertEqual(modal.supportedInterfaceOrientations, UIViewController().supportedInterfaceOrientations)
        XCTAssertFalse(modal.prefersStatusBarHidden)
    }

    func test_showModalView_givenAppInDarkMode_expectDarkModal() {
        appWindow.overrideUserInterfaceStyle = .dark
        let manager = makeManager()
        manager.appWindowStub = appWindow

        manager.showModalView {}

        XCTAssertEqual(manager.window?.overrideUserInterfaceStyle, .dark)
    }

    // MARK: - appWindow

    func test_appWindow_givenSeveralVisibleWindows_expectFrontOne() {
        let behind = UIWindow()
        behind.isHidden = false
        appWindow.isHidden = false
        let manager = makeManager()
        manager.window = UIWindow()

        XCTAssertIdentical(manager.appWindow(in: [behind, appWindow, manager.window!]), appWindow)
    }

    func test_appWindow_givenHiddenAndRaisedWindows_expectVisibleNormalWindow() {
        let hidden = UIWindow()
        let raised = UIWindow()
        raised.windowLevel = .alert
        raised.isHidden = false
        appWindow.isHidden = false
        let manager = makeManager()
        manager.window = UIWindow()

        XCTAssertIdentical(manager.appWindow(in: [appWindow, hidden, manager.window!, raised]), appWindow)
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
    private let statusBarStyle: UIStatusBarStyle
    var presentedStub: UIViewController?

    init(orientations: UIInterfaceOrientationMask, hidesStatusBar: Bool, statusBarStyle: UIStatusBarStyle = .default) {
        self.orientations = orientations
        self.hidesStatusBar = hidesStatusBar
        self.statusBarStyle = statusBarStyle
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { orientations }
    override var prefersStatusBarHidden: Bool { hidesStatusBar }
    override var preferredStatusBarStyle: UIStatusBarStyle { statusBarStyle }
    override var presentedViewController: UIViewController? { presentedStub }
}
