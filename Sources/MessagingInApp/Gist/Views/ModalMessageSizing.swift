import UIKit

/// How a modal message is sized on screen.
enum ModalMessageSizing: Equatable {
    /// Sized to its content, at most 414 points wide, placed at the message's position.
    case content(MessagePosition)
    /// Fills the screen. The content stays inside the safe area; the overlay behind it reaches every edge.
    case fullScreen

    /// The one place that decides whether a modal message fills the screen.
    ///
    /// Open product decision: whether tablets also fill the screen. For now every device does, so `idiom`
    /// does not change the result yet; it is passed in so that decision can change here alone.
    static func of(position: MessagePosition, fullScreen: Bool, idiom: UIUserInterfaceIdiom) -> ModalMessageSizing {
        fullScreen ? .fullScreen : .content(position)
    }

    /// How far above the bottom of the safe area a full-screen message ends. The keyboard pushes the bottom up
    /// once it reaches past the bottom safe area inset, so the message stays fully visible above it.
    static func fullScreenBottomInset(keyboardOverlap: CGFloat, safeAreaBottom: CGFloat) -> CGFloat {
        max(0, keyboardOverlap - safeAreaBottom)
    }
}
