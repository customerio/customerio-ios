import Foundation

/// What VoiceOver reads for the push carousel's controls, in English by default. An app in other languages returns its
/// own from ``PushCarouselViewController/carouselAccessibilityLabels``, for example from the extension's
/// `Localizable.strings`:
/// ```swift
/// override var carouselAccessibilityLabels: PushCarouselAccessibilityLabels {
///     PushCarouselAccessibilityLabels(
///         nextCard: NSLocalizedString("carousel.next", comment: ""),
///         previousCard: NSLocalizedString("carousel.previous", comment: ""),
///         openCardHint: NSLocalizedString("carousel.open_card", comment: ""),
///         openPushHint: NSLocalizedString("carousel.open_push", comment: ""),
///         cardPosition: { number, count in
///             String.localizedStringWithFormat(NSLocalizedString("carousel.position", comment: ""), number, count)
///         }
///     )
/// }
/// ```
/// A card's own title and subtitle, and the push's title for a card without text, are read as they were sent.
public struct PushCarouselAccessibilityLabels {
    /// The next arrow, and the action that shows the next card.
    public let nextCard: String
    /// The previous arrow, and the action that shows the previous card.
    public let previousCard: String
    /// The hint for a card: a tap opens it in the app.
    public let openCardHint: String
    /// The hint when the push's own title and body show instead of the carousel.
    public let openPushHint: String
    /// A card's position, from its number and the number of cards.
    public let cardPosition: (_ number: Int, _ count: Int) -> String

    public init(
        nextCard: String = "Next card",
        previousCard: String = "Previous card",
        openCardHint: String = "Opens this card in the app",
        openPushHint: String = "Opens the app",
        cardPosition: @escaping (_ number: Int, _ count: Int) -> String = { "Card \($0) of \($1)" }
    ) {
        self.nextCard = nextCard
        self.previousCard = previousCard
        self.openCardHint = openCardHint
        self.openPushHint = openPushHint
        self.cardPosition = cardPosition
    }
}
