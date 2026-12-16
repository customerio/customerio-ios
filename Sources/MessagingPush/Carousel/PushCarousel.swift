import Foundation

/// A push carousel: one notification with several cards, each with its own image, text and link, at
/// `CIO.push.carousel`.
///
/// A carousel push also carries an ordinary title, body, image and link. That fallback shows wherever the carousel
/// can't: on SDKs or apps without carousel support, and for a carousel this SDK refuses.
@_spi(Internal)
public struct PushCarousel: Equatable {
    public struct Card: Equatable {
        public let id: String
        public let image: URL
        public let title: String?
        public let subtitle: String?
        /// The card's own link, or the push's when the card has none.
        public let link: String?
    }

    /// The `aps.category` services sets on a carousel, which routes it to the carousel content extension.
    public static let category = "io.customer.push.carousel.v1"

    public let cards: [Card]

    /// The notification attachment the Notification Service Extension downloads a card's image into. It starts
    /// with the SDK's attachment prefix, so push cleanup removes it with the other images.
    public static func attachmentIdentifier(forCard index: Int) -> String {
        "\(cardAttachmentPrefix)\(index)"
    }

    /// Whether an attachment holds a card's image rather than the push's own.
    public static func isCardAttachment(_ identifier: String) -> Bool {
        identifier.hasPrefix(cardAttachmentPrefix)
    }

    private static let cardAttachmentPrefix = "cio_sdk_carousel_"

    /// The carousel in a push's payload, or `nil` when there is none or it breaks a v1 rule. A carousel is refused whole,
    /// never card by card, since dropping a card would change what the marketer built.
    ///
    /// Services sends 2 to 5 cards; up to 10 are accepted so services can raise that without an app update.
    public init?(userInfo: [AnyHashable: Any]) {
        guard let cio = userInfo["CIO"] as? [AnyHashable: Any],
              let push = cio["push"] as? [AnyHashable: Any],
              let carousel = push["carousel"] as? [AnyHashable: Any],
              Self.isVersion1(carousel["v"]),
              let rawCards = carousel["cards"] as? [[AnyHashable: Any]],
              (2 ... 10).contains(rawCards.count)
        else { return nil }

        var ids = Set<String>()
        var cards: [Card] = []
        for rawCard in rawCards {
            guard let id = rawCard["id"] as? String, Self.isValidCardId(id), ids.insert(id).inserted,
                  let imageText = rawCard["image"] as? String, imageText.hasPrefix("https://"),
                  let image = URL(string: imageText), image.host?.isEmpty == false,
                  ["title", "subtitle", "link"].allSatisfy({ Self.isTextOrAbsent(rawCard[$0]) })
            else { return nil }

            cards.append(Card(
                id: id,
                image: image,
                title: Self.text(rawCard["title"]),
                subtitle: Self.text(rawCard["subtitle"]),
                link: Self.text(rawCard["link"]) ?? Self.text(push["link"])
            ))
        }
        self.cards = cards
    }

    /// Services reads `v` as a whole number, so `true` and `1.0` aren't version 1 either.
    private static func isVersion1(_ value: Any?) -> Bool {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(), !CFNumberIsFloatType(number as CFNumber)
        else { return false }
        return number.intValue == 1
    }

    /// Services refuses a carousel whose optional card text isn't text, and reads `null` as absent.
    private static func isTextOrAbsent(_ value: Any?) -> Bool {
        value == nil || value is NSNull || value is String
    }

    /// Empty text reads as absent, as it does on Android, so a card with an empty link opens the push's link.
    private static func text(_ value: Any?) -> String? {
        (value as? String).flatMap { $0.isEmpty ? nil : $0 }
    }

    /// The web push button id rule, so a card id can travel back as an `opened` metric's action name.
    private static func isValidCardId(_ id: String) -> Bool {
        (1 ... 32).contains(id.unicodeScalars.count) && id.unicodeScalars.allSatisfy {
            ("a" ... "z").contains($0) || ("0" ... "9").contains($0) || $0 == "_" || $0 == "-"
        }
    }
}
