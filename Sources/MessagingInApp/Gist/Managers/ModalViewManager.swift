import UIKit

public enum MessagePosition: String {
    case top
    case center
    case bottom
}

class ModalViewManager {
    var window: UIWindow?
    var viewController: GistModalViewController!
    var position: MessagePosition
    var overlayColor: String?
    var colorScheme: ColorScheme

    init(
        gistView: GistView,
        position: MessagePosition,
        sizing: ModalMessageSizing = .content,
        overlayColor: String?,
        colorScheme: ColorScheme = .auto
    ) {
        let position = sizing == .fullScreen ? .center : position
        self.viewController = GistModalViewController()
        viewController.gistView = gistView
        viewController.setup(position: position, sizing: sizing)
        self.position = position
        self.overlayColor = overlayColor
        self.colorScheme = colorScheme
    }

    func showModalView(completionHandler: @escaping () -> Void) {
        viewController.view.isHidden = true
        window = getUIWindow()
        viewController.appWindow = appWindow
        applyColorScheme()
        window?.rootViewController = viewController
        let isFullScreen = viewController.sizing == .fullScreen
        // Keeps VoiceOver out of the app's window behind the message.
        window?.accessibilityViewIsModal = isFullScreen
        window?.isHidden = false
        var finalPosition: CGFloat = 0

        switch position {
        case .top:
            viewController.view.center.y -= viewController.view.bounds.height
            finalPosition = viewController.view.center.y + viewController.view.bounds.height
        case .center:
            viewController.view.center.y += viewController.view.bounds.height
            finalPosition = viewController.view.center.y - viewController.view.bounds.height
        case .bottom:
            viewController.view.center.y += viewController.view.bounds.height
            finalPosition = viewController.view.center.y - viewController.view.bounds.height
        }

        let overlayColor = UIColor.fromHex(overlayColor) ?? UIColor.black.withAlphaComponent(0.2)
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseIn], animations: {
            self.viewController.view.center.y = finalPosition
        }, completion: { _ in
            UIView.animate(withDuration: 0.1, delay: 0, options: [.curveEaseIn], animations: {
                self.viewController.view.backgroundColor = overlayColor
            }, completion: nil)
            if isFullScreen {
                UIAccessibility.post(notification: .screenChanged, argument: self.viewController.view)
            }
            completionHandler()
        })

        viewController.view.isHidden = false
    }

    func dismissModalView(completionHandler: @escaping () -> Void) {
        var finalPosition: CGFloat = 0
        switch position {
        case .top:
            finalPosition = viewController.view.center.y - viewController.view.bounds.height
        case .center:
            finalPosition = viewController.view.center.y + viewController.view.bounds.height
        case .bottom:
            finalPosition = viewController.view.center.y + viewController.view.bounds.height
        }

        UIView.animate(withDuration: 0.1, delay: 0, options: [.curveEaseIn], animations: {
            self.viewController.view.backgroundColor = UIColor.black.withAlphaComponent(0)
        }, completion: { _ in
            UIView.animate(withDuration: 0.1, delay: 0, options: [.curveEaseIn], animations: {
                self.viewController.view.center.y = finalPosition
            }, completion: { _ in
                self.removeModalViewFromScreen()

                completionHandler()
            })
        })
    }

    private func removeModalViewFromScreen() {
        viewController?.view.isHidden = true
        window?.isHidden = true
        viewController.removeFromParent()
        window = nil
    }

    func updateColorScheme(_ newColorScheme: ColorScheme) {
        colorScheme = newColorScheme
        applyColorScheme()
    }

    /// The color scheme is for the message only. Its window keeps the app's light or dark mode, as iOS colors the app's
    /// default status bar text by it.
    private func applyColorScheme() {
        switch colorScheme {
        case .light:
            viewController.gistView?.overrideUserInterfaceStyle = .light
        case .dark:
            viewController.gistView?.overrideUserInterfaceStyle = .dark
        case .auto:
            viewController.gistView?.overrideUserInterfaceStyle = .unspecified
        }
        window?.overrideUserInterfaceStyle = .unspecified
        inheritAppInterfaceStyle()
    }

    private func inheritAppInterfaceStyle() {
        guard let appWindow = appWindow else { return }

        if appWindow.overrideUserInterfaceStyle != .unspecified {
            window?.overrideUserInterfaceStyle = appWindow.overrideUserInterfaceStyle
        } else if let rootVC = appWindow.rootViewController, rootVC.overrideUserInterfaceStyle != .unspecified {
            window?.overrideUserInterfaceStyle = rootVC.overrideUserInterfaceStyle
        }
    }

    /// The app's window that the message covers.
    var appWindow: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return appWindow(in: window?.windowScene?.windows ?? scenes.flatMap(\.windows))
    }

    /// The front visible window at the normal level that is as large as the message's own, as iOS would pick. A smaller
    /// one, such as a floating button, has no say, and neither does a message that is still closing. iOS lists windows
    /// back to front, hidden ones too.
    func appWindow(in windows: [UIWindow]) -> UIWindow? {
        let others = windows.filter { !$0.isHidden && $0 !== window && !($0.rootViewController is GistModalViewController) }
        let fitting = others.filter { $0.windowLevel <= .normal && $0.bounds.size == window?.bounds.size }
        return fitting.last { $0.windowLevel == .normal } ?? fitting.last ?? others.last
    }

    private func getUIWindow() -> UIWindow {
        var modalWindow = UIWindow(frame: UIScreen.main.bounds)
        for connectedScene in UIApplication.shared.connectedScenes
            where connectedScene.activationState == .foregroundActive {
            if let windowScene = connectedScene as? UIWindowScene {
                modalWindow = UIWindow(windowScene: windowScene)
            }
        }
        modalWindow.windowLevel = .normal
        return modalWindow
    }
}
