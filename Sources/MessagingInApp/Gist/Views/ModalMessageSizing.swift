import UIKit

enum ModalMessageSizing {
    /// As tall as its content, at most 414 points wide.
    case content
    /// Sized by the SDK, whatever the content height.
    case fullScreen

    /// Share of a tablet window's width and height that a full-screen message takes.
    static let tabletRatio: CGFloat = 0.8
    static let tabletMaxWidth: CGFloat = 640

    /// A full-screen message fills the window, except in a tablet-sized one, where it is a large centered box. A narrow
    /// iPad window, as in Split View, is phone-sized, so the message fills it on purpose.
    static func fullScreenSize(in window: CGSize, traits: UITraitCollection) -> CGSize {
        guard traits.horizontalSizeClass == .regular, traits.verticalSizeClass == .regular else { return window }

        return CGSize(width: min(window.width * tabletRatio, tabletMaxWidth), height: window.height * tabletRatio)
    }

    /// How much of a full-screen message the keyboard covers, measured up from the message's bottom edge. Only a docked
    /// keyboard counts: one that is as wide as the screen and attached to its bottom. Returns nil when the keyboard takes
    /// no space, which includes a floating or undocked keyboard because it can be moved away.
    static func keyboardInset(keyboard: CGRect, message: CGRect, screen: CGRect) -> CGFloat? {
        // A point of slack for rounding.
        let edges = screen.insetBy(dx: 1, dy: 1)
        let isDocked = keyboard.minX <= edges.minX && keyboard.maxX >= edges.maxX && keyboard.maxY >= edges.maxY
        guard isDocked, keyboard.minY < message.maxY else { return nil }

        return message.maxY - keyboard.minY
    }
}
