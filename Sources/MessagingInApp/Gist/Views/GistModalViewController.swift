import CioInternalCommon
import Foundation
import UIKit
import WebKit

/*
 Important that automatic screenview events are not tracked when Modal is showing on screen. Automatic screenview events sets the page rule route in the in-app SDK. When the page rule route changes, our SDK performs logic such as dismissing in-app messages.
 */
class GistModalViewController: UIViewController, GistViewDelegate, DoNotTrackScreenViewEvent {
    var currentHeight: CGFloat = 0.0
    weak var gistView: GistView!
    var position: MessagePosition!
    private(set) var sizing = ModalMessageSizing.content
    var verticalConstraint,
        horizontalConstraint,
        widthConstraint,
        heightConstraint,
        bottomConstraint: NSLayoutConstraint!
    /// How far the keyboard reaches up into this view. Zero while the keyboard is hidden.
    private(set) var keyboardOverlap: CGFloat = 0
    /// Called only for full-screen messages, when the keyboard starts to take a different amount of space from the
    /// message. The value is nil when it takes none.
    var onKeyboardInsetChange: ((CGFloat?) -> Void)?
    /// Closes the message on VoiceOver's escape gesture, a two-finger scrub. Without it, the gesture does nothing.
    var onAccessibilityEscape: (() -> Void)?
    private var keyboardInset: CGFloat?
    /// In screen coordinates.
    private var keyboardFrame = CGRect.zero
    private var pageOffsetObservation: NSKeyValueObservation?

    func setup(position: MessagePosition, sizing: ModalMessageSizing = .content) {
        gistView.delegate = self
        self.position = position
        self.sizing = sizing
        view.addSubview(gistView)
        setConstraints()
        if sizing == .fullScreen {
            // The message scrolls inside the page. WebKit also pans the page itself to show a focused field, which
            // uncovers the app behind the message.
            pageOffsetObservation = webView?.scrollView.observe(\.contentOffset) { scrollView, _ in
                if scrollView.contentOffset != .zero { scrollView.contentOffset = .zero }
            }
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillChangeFrame),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func setConstraints() {
        view.translatesAutoresizingMaskIntoConstraints = false
        gistView.translatesAutoresizingMaskIntoConstraints = false

        let maxWidthConstraint = gistView.widthAnchor.constraint(lessThanOrEqualToConstant: 414)
        widthConstraint = gistView.widthAnchor.constraint(equalToConstant: view.frame.width)
        heightConstraint = gistView.heightAnchor.constraint(equalToConstant: gistView.frame.height)
        horizontalConstraint = gistView.centerXAnchor.constraint(equalTo: view.centerXAnchor)

        switch position {
        case .top:
            verticalConstraint = gistView.topAnchor.constraint(equalTo: view.topAnchor)
        case .center:
            verticalConstraint = gistView.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        case .bottom:
            verticalConstraint = gistView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        case .none:
            verticalConstraint = gistView.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        }

        widthConstraint.priority = UILayoutPriority.defaultHigh
        maxWidthConstraint.priority = UILayoutPriority.required
        NSLayoutConstraint.activate([horizontalConstraint,
                                     verticalConstraint,
                                     widthConstraint,
                                     heightConstraint])
        maxWidthConstraint.isActive = sizing == .content
    }

    func sizeChanged(message: Message, width: CGFloat, height: CGFloat) {
        currentHeight = height
        view.setNeedsLayout()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        updateConstraintConstants()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateKeyboardInset()
    }

    private func updateConstraintConstants() {
        guard let heightConstraint, let widthConstraint, let verticalConstraint else { return }

        if sizing == .fullScreen {
            let size = ModalMessageSizing.fullScreenSize(in: view.bounds.size, traits: traitCollection)
            heightConstraint.constant = size.height
            widthConstraint.constant = size.width
            return
        }

        let layout = Self.layout(
            position: position ?? .center,
            viewHeight: view.frame.height,
            contentHeight: currentHeight,
            keyboardOverlap: keyboardOverlap,
            topInset: view.safeAreaInsets.top
        )
        if heightConstraint.constant != layout.height {
            heightConstraint.constant = layout.height
        }
        if verticalConstraint.constant != layout.verticalOffset {
            verticalConstraint.constant = layout.verticalOffset
        }
        if widthConstraint.constant != view.frame.width {
            widthConstraint.constant = view.frame.width
        }
    }

    /// Height and vertical offset for the message.
    ///
    /// With the keyboard up, the message moves just far enough to clear it and only gets shorter when
    /// it still does not fit. The move never pushes it past the top safe area, though tall centered
    /// content can still reach above it, as it does without a keyboard. If the bottom of the message
    /// stays behind the keyboard, WebKit scrolls the content up inside the fixed frame to show the
    /// focused field, which cuts off the top of the message.
    static func layout(
        position: MessagePosition,
        viewHeight: CGFloat,
        contentHeight: CGFloat,
        keyboardOverlap: CGFloat,
        topInset: CGFloat
    ) -> (height: CGFloat, verticalOffset: CGFloat) {
        guard keyboardOverlap > 0 else {
            return (min(contentHeight, viewHeight), 0)
        }

        switch position {
        case .top:
            // Already pinned to the top, so it can only get shorter.
            return (min(contentHeight, max(0, viewHeight - keyboardOverlap)), 0)
        case .center:
            let height = min(contentHeight, max(0, viewHeight - keyboardOverlap - topInset))
            // Centered in the space between the safe area top and the keyboard, and never lower than
            // it sits without one, which a short keyboard toolbar would otherwise cause.
            return (height, min(0, (topInset - keyboardOverlap) / 2))
        case .bottom:
            let height = min(contentHeight, max(0, viewHeight - keyboardOverlap - topInset))
            return (height, -keyboardOverlap)
        }
    }

    @objc private func keyboardWillChangeFrame(_ notification: Notification) {
        guard let info = notification.userInfo,
              let endFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let screen = view.window?.screen
        else { return }
        // The notification's object is the screen the keyboard is on.
        if let keyboardScreen = notification.object as? UIScreen, keyboardScreen !== screen { return }

        if sizing == .fullScreen {
            keyboardFrame = endFrame
            updateKeyboardInset()
            return
        }

        // The modal has its own window, so the keyboard frame has to come out of screen space first.
        let keyboardFrame = view.convert(endFrame, from: screen.coordinateSpace)
        let overlap = Self.keyboardOverlap(keyboardFrame: keyboardFrame, viewBounds: view.bounds)
        guard overlap != keyboardOverlap else { return }
        keyboardOverlap = overlap

        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0.25
        let curve = info[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt ?? UInt(UIView.AnimationCurve.easeInOut.rawValue)
        view.setNeedsLayout()
        UIView.animate(withDuration: duration, delay: 0, options: UIView.AnimationOptions(rawValue: curve << 16), animations: { [weak self] in
            self?.view.layoutIfNeeded()
        }, completion: { [weak self] _ in
            // WebKit can leave the content scrolled after the field it revealed is no longer covered.
            guard let self, self.keyboardOverlap == 0 else { return }
            self.webView?.scrollView.setContentOffset(.zero, animated: true)
        })
    }

    override func accessibilityPerformEscape() -> Bool {
        guard let onAccessibilityEscape else { return super.accessibilityPerformEscape() }

        onAccessibilityEscape()
        return true
    }

    /// A full-screen message keeps its size while the keyboard is up. The renderer moves the content clear of it instead.
    private func updateKeyboardInset() {
        guard sizing == .fullScreen, let gistView, let screen = view.window?.screen else { return }

        let inset = ModalMessageSizing.keyboardInset(
            keyboard: keyboardFrame,
            message: gistView.convert(gistView.bounds, to: screen.coordinateSpace),
            screen: screen.bounds
        )
        guard inset != keyboardInset else { return }
        keyboardInset = inset
        onKeyboardInsetChange?(inset)
    }

    /// How much of the bottom of the view the keyboard covers. A floating keyboard on iPad can sit
    /// beside or above the window, which covers nothing.
    static func keyboardOverlap(keyboardFrame: CGRect, viewBounds: CGRect) -> CGFloat {
        guard keyboardFrame.intersects(viewBounds) else { return 0 }
        return max(0, viewBounds.maxY - keyboardFrame.minY)
    }

    /// The app's window that this message covers. iOS asks the top window which way the screen may turn and how to show
    /// the status bar. While a message shows, that is the message's window, so it answers as the app does.
    weak var appWindow: UIWindow?

    override var childForStatusBarHidden: UIViewController? { appWindow?.rootViewController }
    override var childForStatusBarStyle: UIViewController? { appWindow?.rootViewController }

    #if compiler(>=6.2) // The property is new in Xcode 26.
    @available(iOS 26.0, *)
    override var childForInterfaceOrientationLock: UIViewController? { appWindow?.rootViewController }
    #endif

    /// iOS has no such hand-over for this one, so it follows the rules iOS has for view controllers presented over the root.
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        guard let root = appWindow?.rootViewController else { return super.supportedInterfaceOrientations }

        var allowed = root.supportedInterfaceOrientations
        // What each of them allows, sheets too, back to the last one that took the app's place.
        var allowedByAll = allowed
        for presented in sequence(first: root, next: { $0.presentedViewController }).dropFirst() {
            let own = presented.supportedInterfaceOrientations
            // iOS can adapt a popover to full screen. It then takes what is behind it out of the window.
            let replacesApp = presented.modalPresentationStyle == .fullScreen || presented.presentingViewController?.viewIfLoaded?.window == nil
            allowedByAll = replacesApp ? own : allowedByAll.intersection(own)

            switch presented.modalPresentationStyle {
            // The others show behind this one, so iOS keeps to what all of them allow, if there is any.
            case .overFullScreen: allowed = allowedByAll.isEmpty ? own : allowedByAll
            // iOS leaves these to the app, even when they fill the screen.
            case .pageSheet, .formSheet: break
            default: if replacesApp || presented.modalPresentationStyle == .custom { allowed = own }
            }
        }
        return allowed
    }

    private var webView: WKWebView? {
        gistView?.subviews.first { $0 is WKWebView } as? WKWebView
    }

    func action(message: Message, currentRoute: String, action: String, name: String) {}
}
