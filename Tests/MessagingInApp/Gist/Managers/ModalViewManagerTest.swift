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

    private func showModal(over appRoot: UIViewController?) -> UIViewController {
        appWindow.rootViewController = appRoot
        appWindow.isHidden = false
        let manager = makeManager()
        manager.appWindowStub = appRoot == nil ? nil : appWindow
        manager.showModalView {}
        return manager.viewController
    }

    func test_showModalView_givenAppLockedToLandscape_expectModalLockedToLandscape() {
        let modal = showModal(over: LockedViewController(orientations: .landscape))

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
    }

    func test_showModalView_givenFullScreenOrCustomViewControllerOverApp_expectModalFollowsIt() {
        for style in [UIModalPresentationStyle.fullScreen, .custom] {
            let appRoot = LockedViewController(orientations: .portrait)
            let video = LockedViewController(orientations: .landscape)
            video.modalPresentationStyle = style
            appRoot.presentedStub = video

            XCTAssertEqual(showModal(over: appRoot).supportedInterfaceOrientations, .landscape)
        }
    }

    func test_showModalView_givenPopoverOverApp_expectModalFollowsItOnlyWhenAdaptedToFullScreen() {
        let appRoot = LockedViewController(orientations: .portrait)
        let popover = LockedViewController(orientations: .landscape)
        popover.modalPresentationStyle = .popover
        appRoot.presentedStub = popover

        let modal = showModal(over: appRoot)

        XCTAssertEqual(modal.supportedInterfaceOrientations, .portrait)

        // What iOS does when it adapts the popover to full screen.
        appRoot.view.removeFromSuperview()

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
    }

    func test_showModalView_givenSheetOverApp_expectModalFollowsApp() {
        let appRoot = LockedViewController(orientations: .landscape)
        let sheet = LockedViewController(orientations: .all)
        sheet.modalPresentationStyle = .pageSheet
        appRoot.presentedStub = sheet

        let modal = showModal(over: appRoot)

        // What iOS does when the sheet fills the screen.
        appRoot.view.removeFromSuperview()

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
    }

    func test_showModalView_givenOverlayThatTurnsOverLockedApp_expectAppLock() {
        let appRoot = LockedViewController(orientations: .portrait)
        let overlay = LockedViewController(orientations: .allButUpsideDown)
        overlay.modalPresentationStyle = .overFullScreen
        appRoot.presentedStub = overlay

        XCTAssertEqual(showModal(over: appRoot).supportedInterfaceOrientations, .portrait)
    }

    func test_showModalView_givenLockedOverlayOverAppThatTurns_expectOverlayLock() {
        let appRoot = LockedViewController(orientations: .allButUpsideDown)
        let overlay = LockedViewController(orientations: .portrait)
        overlay.modalPresentationStyle = .overFullScreen
        appRoot.presentedStub = overlay

        XCTAssertEqual(showModal(over: appRoot).supportedInterfaceOrientations, .portrait)
    }

    func test_showModalView_givenOverlayOverSheet_expectSheetToCount() {
        for (app, sheetAllows, expected) in [
            (UIInterfaceOrientationMask.allButUpsideDown, UIInterfaceOrientationMask.portrait, UIInterfaceOrientationMask.portrait),
            // Nothing all of them allow, so the overlay decides.
            (.portrait, .landscape, .allButUpsideDown)
        ] {
            let appRoot = LockedViewController(orientations: app)
            let sheet = LockedViewController(orientations: sheetAllows)
            sheet.modalPresentationStyle = .pageSheet
            appRoot.presentedStub = sheet
            appRoot.view.addSubview(sheet.view) // iOS keeps the sheet on the screen behind the overlay.
            let overlay = LockedViewController(orientations: .allButUpsideDown)
            overlay.modalPresentationStyle = .overFullScreen
            sheet.presentedStub = overlay

            XCTAssertEqual(showModal(over: appRoot).supportedInterfaceOrientations, expected)
        }
    }

    func test_showModalView_givenAppReplacesItsRootWhileShown_expectModalFollowsNewRoot() {
        let modal = showModal(over: LockedViewController(orientations: .portrait))

        appWindow.rootViewController = LockedViewController(orientations: .landscape)

        XCTAssertEqual(modal.supportedInterfaceOrientations, .landscape)
    }

    func test_showModalView_expectSystemToAskAppAboutStatusBarAndLock() {
        let appRoot = LockedViewController(orientations: .all)
        let modal = showModal(over: appRoot)

        XCTAssertIdentical(modal.childForStatusBarHidden, appRoot)
        XCTAssertIdentical(modal.childForStatusBarStyle, appRoot)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            XCTAssertIdentical(modal.childForInterfaceOrientationLock, appRoot)
        }
        #endif
    }

    func test_showModalView_givenNoAppWindow_expectSystemDefaults() {
        let modal = showModal(over: nil)

        XCTAssertEqual(modal.supportedInterfaceOrientations, UIViewController().supportedInterfaceOrientations)
    }

    func test_showModalView_givenAppInDarkMode_expectDarkModal() {
        appWindow.overrideUserInterfaceStyle = .dark
        let manager = makeManager()
        manager.appWindowStub = appWindow

        manager.showModalView {}

        XCTAssertEqual(manager.window?.overrideUserInterfaceStyle, .dark)
    }

    func test_showModalView_givenModalWithItsOwnColorScheme_expectWindowToKeepTheOneOfTheApp() {
        appWindow.overrideUserInterfaceStyle = .light
        let manager = makeManager(colorScheme: .dark)
        manager.appWindowStub = appWindow

        manager.showModalView {}

        XCTAssertEqual(manager.viewController.gistView.overrideUserInterfaceStyle, .dark)
        // The system colors the status bar text of the app by this one.
        XCTAssertEqual(manager.window?.overrideUserInterfaceStyle, .light)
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

    func test_appWindow_givenSmallWindowInFront_expectWindowThatFillsTheScreen() {
        let floatingButton = UIWindow(frame: CGRect(x: 80, y: 180, width: 90, height: 90))
        floatingButton.isHidden = false
        appWindow.isHidden = false
        let manager = makeManager()
        manager.window = UIWindow()

        XCTAssertIdentical(manager.appWindow(in: [appWindow, floatingButton, manager.window!]), appWindow)
    }

    func test_appWindow_givenWindowBelowNormalLevel_expectItOnlyWithoutOneAtNormalLevelThatFillsTheScreen() {
        let lowered = UIWindow()
        lowered.windowLevel = .normal - 1
        lowered.isHidden = false
        let floatingButton = UIWindow(frame: CGRect(x: 80, y: 180, width: 90, height: 90))
        floatingButton.isHidden = false
        appWindow.isHidden = false
        let manager = makeManager()
        manager.window = UIWindow()

        XCTAssertIdentical(manager.appWindow(in: [lowered, floatingButton, manager.window!]), lowered)
        XCTAssertIdentical(manager.appWindow(in: [appWindow, lowered, manager.window!]), appWindow)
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

        appWindow.frame.size.height -= 1 // No longer fills the screen.

        XCTAssertIdentical(manager.appWindow(in: [appWindow, hidden, manager.window!]), appWindow)
    }

    func test_appWindow_givenPreviousMessageStillClosing_expectAppWindow() {
        let closing = UIWindow()
        closing.rootViewController = GistModalViewController()
        closing.isHidden = false
        appWindow.isHidden = false
        let manager = makeManager()
        manager.window = UIWindow()

        XCTAssertIdentical(manager.appWindow(in: [appWindow, closing, manager.window!]), appWindow)
    }
}

/// Unit tests have no window scene, which is where the SDK looks for the app's window.
private class ModalViewManagerWithAppWindow: ModalViewManager {
    var appWindowStub: UIWindow?

    override var appWindow: UIWindow? { appWindowStub }
}

private class LockedViewController: UIViewController {
    private let orientations: UIInterfaceOrientationMask
    private weak var presentingStub: UIViewController?
    var presentedStub: LockedViewController? {
        didSet { presentedStub?.presentingStub = self }
    }

    init(orientations: UIInterfaceOrientationMask) {
        self.orientations = orientations
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { orientations }
    override var presentedViewController: UIViewController? { presentedStub }
    override var presentingViewController: UIViewController? { presentingStub }
}
