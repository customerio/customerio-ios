import CioInternalCommon
import Foundation

/// The card of a push carousel the user tapped to open a push.
public struct PushCarouselSelection: Equatable {
    public let cardId: String
    /// The card's link, or the push's own link when the card has none.
    public let deepLink: URL?
}

/// The push carousel's files in the App Group that the app, its Notification Service Extension and the carousel
/// extension share.
///
/// The carousel extension saves the card a user tapped: only its id, for the notification's request and delivery ids.
/// A push sent with an `apns-collapse-id` reuses its request id, so the delivery id tells such pushes apart. The
/// app takes the link from the notification's own payload, so a stale or edited record can't send the user somewhere
/// else. Each tap replaces the last record, so records never pile up, and reading leaves it in place, so the SDK and
/// an app that handles responses itself get the same answer. A record opens its card only for a minute after the tap,
/// so a tap that didn't open the app can't change where a later plain tap on the same notification goes.
///
/// The app marks the group when it starts, so the extension can tell whether the group it names is the app's.
@_spi(Internal)
public struct PushCarouselAppGroup {
    private struct Selection: Codable {
        let requestIdentifier: String
        let deliveryId: String?
        let cardId: String
        let savedAt: Date
    }

    /// A card tap opens the app within seconds, even when the device has to be unlocked first.
    static let selectionLifetime: TimeInterval = 60

    private let directory: URL
    private let now: () -> Date
    private var selectionFile: URL { directory.appendingPathComponent("push_carousel_selection.json") }
    private var appMarker: URL { directory.appendingPathComponent("push_carousel_app") }

    /// `nil` when this process can't reach the App Group, for example when its entitlements don't name it.
    public init?(appGroupId: String) {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else {
            return nil
        }
        self.init(directory: container.appendingPathComponent("io.customer", isDirectory: true))
    }

    init(directory: URL, now: @escaping () -> Date = Date.init) {
        self.directory = directory
        self.now = now
    }

    /// Whether an app with this SDK has started with this App Group.
    public var isSharedWithApp: Bool {
        FileManager.default.fileExists(atPath: appMarker.path)
    }

    func markSharedWithApp() throws {
        guard !isSharedWithApp else { return }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data().write(to: appMarker)
    }

    /// `userInfo` is the notification's payload.
    public func save(cardId: String, forRequestIdentifier requestIdentifier: String, userInfo: [AnyHashable: Any]) throws {
        let selection = Selection(
            requestIdentifier: requestIdentifier,
            deliveryId: Self.deliveryId(in: userInfo),
            cardId: cardId,
            savedAt: now()
        )
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(selection).write(to: selectionFile, options: .atomic)
    }

    /// The card tapped to open the notification `requestIdentifier`, for one minute after the tap and while the carousel
    /// in `userInfo` still has it.
    func selection(forRequestIdentifier requestIdentifier: String, userInfo: [AnyHashable: Any]) -> PushCarouselSelection? {
        guard let carousel = PushCarousel(userInfo: userInfo),
              let data = try? Data(contentsOf: selectionFile),
              let selection = try? JSONDecoder().decode(Selection.self, from: data),
              selection.requestIdentifier == requestIdentifier,
              selection.deliveryId == Self.deliveryId(in: userInfo),
              // `abs`, so a record saved before the clock was set back still ages out.
              abs(now().timeIntervalSince(selection.savedAt)) < Self.selectionLifetime,
              let card = carousel.cards.first(where: { $0.id == selection.cardId })
        else { return nil }

        return PushCarouselSelection(cardId: card.id, deepLink: card.link.flatMap { URL(string: $0) })
    }

    private static func deliveryId(in userInfo: [AnyHashable: Any]) -> String? {
        userInfo["CIO-Delivery-ID"] as? String
    }
}

extension DIGraphShared {
    /// The App Group the push module is configured with, or `nil` when the app can't reach it.
    var pushCarouselAppGroup: PushCarouselAppGroup? {
        if let override: PushCarouselAppGroup = getOverriddenInstance() {
            return override
        }
        let appGroupId = messagingPushConfigOptions.appGroupId
            ?? AppGroupIdentifier.identifier(forProcessBundleIdentifier: Bundle.main.bundleIdentifier)
        return appGroupId.flatMap(PushCarouselAppGroup.init(appGroupId:))
    }
}
