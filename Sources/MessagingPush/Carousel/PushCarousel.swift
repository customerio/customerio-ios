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

    /// The carousel in a push's payload, or `nil` when there is none or this SDK can't draw or track it: `v` isn't 1,
    /// `cards` isn't a list of at most 10, a card's id is missing, empty or repeated, or fewer than two cards have an
    /// image. Services checks everything else before it sends.
    ///
    /// A card that isn't an object or has no image is skipped, and the rest keep their order. A title, subtitle or link
    /// that isn't text, or is empty, reads as absent.
    ///
    /// Services sends 2 to 5 cards; up to 10 are accepted so services can raise that without an app update.
    public init?(userInfo: [AnyHashable: Any]) {
        guard let cio = userInfo["CIO"] as? [AnyHashable: Any],
              let push = cio["push"] as? [AnyHashable: Any],
              let carousel = push["carousel"] as? [AnyHashable: Any],
              Self.isVersion1(carousel["v"]),
              let entries = carousel["cards"] as? [Any],
              entries.count <= 10
        else { return nil }

        var ids = Set<String>()
        var cards: [Card] = []
        for case let rawCard as [AnyHashable: Any] in entries {
            // Every card's id counts, even one skipped below, since an open reports the tapped card by its id.
            guard let id = rawCard["id"] as? String, !id.isEmpty, ids.insert(id).inserted else { return nil }
            // A URL this iOS version can't read (iOS 15 and 16 refuse one with a space) is an image that can't load.
            guard let imageText = rawCard["image"] as? String,
                  !imageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let image = URL(string: imageText)
            else { continue }

            cards.append(Card(
                id: id,
                image: image,
                title: Self.text(rawCard["title"]),
                subtitle: Self.text(rawCard["subtitle"]),
                link: Self.text(rawCard["link"]) ?? Self.text(push["link"])
            ))
        }
        guard cards.count >= 2 else { return nil }
        self.cards = cards
    }

    /// Services reads `v` as a whole number, so `true` and `1.0` aren't version 1 either.
    private static func isVersion1(_ value: Any?) -> Bool {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(), !CFNumberIsFloatType(number as CFNumber)
        else { return false }
        return number.intValue == 1
    }

    /// Empty text reads as absent, as it does on Android, so a card with an empty link opens the push's link.
    private static func text(_ value: Any?) -> String? {
        (value as? String).flatMap { $0.isEmpty ? nil : $0 }
    }
}
