import CioInternalCommon
@_spi(Internal) import CioMessagingPush
import UIKit
import UserNotifications
import UserNotificationsUI

/// Shows a Customer.io push carousel in a Notification Content Extension: one card at a time, moved with swipes or the
/// arrows and wrapping at either end. Tapping a card opens the app on that card's link.
///
/// Make it your extension's principal class by subclassing it, and return the App Group the app, its Notification
/// Service Extension and this extension share:
/// ```swift
/// class NotificationViewController: PushCarouselViewController {
///     override var appGroupId: String? { "group.com.example.app.cio" }
/// }
/// ```
/// An extension that also shows other categories can add a subclass as a child view controller, forward
/// `didReceive(_:)` to it for `io.customer.push.carousel.v1` notifications, and size it from its
/// `preferredContentSize`.
///
/// The push's own title, body and image show instead when the carousel can't: it has a newer version, a card's id is
/// missing or repeated, fewer than two of its cards have an image that loads, or the App Group isn't the app's. A card
/// whose image doesn't load is left out, and the rest keep their order.
open class PushCarouselViewController: UIViewController, UNNotificationContentExtension {
    /// The App Group the app passes to `MessagingPushConfigBuilder.appGroupId`.
    open var appGroupId: String? { nil }

    /// What VoiceOver reads for the carousel's controls, in English unless overridden. See
    /// ``PushCarouselAccessibilityLabels``.
    open var carouselAccessibilityLabels: PushCarouselAccessibilityLabels { PushCarouselAccessibilityLabels() }

    lazy var appGroup: PushCarouselAppGroup? = appGroupId.flatMap(PushCarouselAppGroup.init(appGroupId:))
    var downloadConfiguration: URLSessionConfiguration = {
        let configuration = URLSessionConfiguration.default
        // A card that stalls for 10 seconds is left out.
        configuration.timeoutIntervalForRequest = 10
        return configuration
    }()

    /// One session per notification, so a newer notification or the extension going away cancels its downloads.
    private var downloads: URLSession?

    let cardView = UIView()
    let imageView = UIImageView()
    let titleLabel = UILabel()
    let subtitleLabel = UILabel()
    let previousButton = UIButton(type: .system)
    let nextButton = UIButton(type: .system)
    private let cardBadge = UILabel()
    let spinner = UIActivityIndicatorView(style: .medium)
    private let contentStack = UIStackView()

    private var content: UNNotificationContent?
    private var requestIdentifier: String?
    private var carousel: PushCarousel?
    /// Indexes of the carousel's cards still shown, in order. A card leaves when its image doesn't load.
    private var shownCards: [Int] = []
    private var position = 0
    private var attachedFiles: [String: URL] = [:]
    /// The file each card's image decoded from, so the card can decode again when the user comes back to it.
    private var cardFiles: [Int: URL] = [:]
    /// Files this extension downloaded for the notification showing, removed with it.
    private var downloadedFiles: [URL] = []
    /// Decoded images of the card showing and the cards either side of it, so a carousel holds at most three
    /// whatever its card count.
    private(set) var images: [Int: UIImage] = [:]
    /// Behind the arrows and the card badge: dark enough to read over bright, busy photos. Android uses the same
    /// colour, `#B3000000`.
    private static let overlayBackground = UIColor.black.withAlphaComponent(0.7)
    /// Decodes one image at a time, so a carousel's cards don't all hold their full-size bitmaps at once.
    static let imageQueue = DispatchQueue(label: "io.customer.push-carousel.images", qos: .userInitiated)
    private lazy var cardNavigationActions = [
        UIAccessibilityCustomAction(name: carouselAccessibilityLabels.nextCard) { [weak self] _ in
            self?.showNextCard()
            return true
        },
        UIAccessibilityCustomAction(name: carouselAccessibilityLabels.previousCard) { [weak self] _ in
            self?.showPreviousCard()
            return true
        }
    ]

    deinit {
        downloads?.invalidateAndCancel()
        Self.remove(downloadedFiles)
    }

    override open func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        buildCardView()
        buildArrows()

        for direction in [UISwipeGestureRecognizer.Direction.left, .right] {
            let swipe = UISwipeGestureRecognizer(target: self, action: #selector(cardSwiped))
            swipe.direction = direction
            view.addGestureRecognizer(swipe)
        }
        cardView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openCurrentCard)))

        configureAccessibility()
    }

    override open func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The stack sits a level below this view, so it hasn't been laid out yet in this pass.
        cardView.layoutIfNeeded()
        let size = CGSize(width: view.bounds.width, height: contentStack.frame.maxY + 12)
        if preferredContentSize != size {
            preferredContentSize = size
        }
    }

    open func didReceive(_ notification: UNNotification) {
        show(notification.request.content, requestIdentifier: notification.request.identifier)
    }

    func show(_ content: UNNotificationContent, requestIdentifier: String) {
        defer { resizeToContent() }
        self.content = content
        self.requestIdentifier = requestIdentifier
        downloads?.invalidateAndCancel()
        downloads = nil
        attachedFiles = Dictionary(content.attachments.map { ($0.identifier, $0.url) }) { first, _ in first }
        cardFiles = [:]
        images = [:]
        Self.remove(downloadedFiles)
        downloadedFiles = []

        guard let carousel = PushCarousel(userInfo: content.userInfo), appGroupIsSharedWithApp() else {
            showFallback(content)
            return
        }
        self.carousel = carousel
        shownCards = Array(carousel.cards.indices)
        position = 0
        // Apple calls didReceive again for a newer notification in the same thread, which may follow a fallback.
        [previousButton, nextButton, cardBadge, imageView].forEach { $0.isHidden = false }
        subtitleLabel.numberOfLines = 1
        cardView.accessibilityHint = carouselAccessibilityLabels.openCardHint
        cardView.accessibilityCustomActions = cardNavigationActions
        titleLabel.isHidden = !carousel.cards.contains { $0.title != nil }
        subtitleLabel.isHidden = !carousel.cards.contains { $0.subtitle != nil }
        showCard()
        // All cards load now, so a card whose image doesn't load leaves before the user reaches it.
        let downloads = URLSession(configuration: downloadConfiguration)
        self.downloads = downloads
        carousel.cards.indices.forEach { loadImage(forCard: $0, of: carousel, content: content, downloads: downloads) }
    }

    /// Records the card for the app, then opens the app as if the notification itself was tapped.
    @objc func openCurrentCard() {
        if let carousel, let content, let requestIdentifier, let appGroup {
            let index = shownCards[position]
            do {
                try appGroup.save(cardId: carousel.cards[index].id, forRequestIdentifier: requestIdentifier, userInfo: content.userInfo)
            } catch {
                DIGraphShared.shared.logger.error("Push carousel: couldn't save the tapped card, so the app opens the push's own link.", nil, error)
            }
        }
        extensionContext?.performNotificationDefaultAction()
    }

    /// A swipe toward the leading edge shows the next card, which in right-to-left languages is a swipe to the right.
    @objc func cardSwiped(_ swipe: UISwipeGestureRecognizer) {
        let towardLeadingEdge = (swipe.direction == .left) == (view.effectiveUserInterfaceLayoutDirection == .leftToRight)
        if towardLeadingEdge { showNextCard() } else { showPreviousCard() }
    }

    @objc private func showNextCard() {
        guard carousel != nil else { return }
        position = (position + 1) % shownCards.count
        showCard()
    }

    @objc private func showPreviousCard() {
        guard carousel != nil else { return }
        position = (position + shownCards.count - 1) % shownCards.count
        showCard()
    }

    /// A tapped card reaches the app only through the App Group they share. Without it every card would open the
    /// push's own link, so the carousel isn't shown.
    private func appGroupIsSharedWithApp() -> Bool {
        let logger = DIGraphShared.shared.logger
        guard let appGroup else {
            logger.error("Push carousel: can't open App Group \(appGroupId ?? "(none)"), so the push's fallback shows. Return the App Group the app passes to MessagingPushConfigBuilder.appGroupId from appGroupId, and add it to this extension's entitlements.")
            return false
        }
        guard appGroup.isSharedWithApp else {
            logger.error("Push carousel: the app hasn't used App Group \(appGroupId ?? ""), so the push's fallback shows. Give the app, its Notification Service Extension and this extension the same App Group, and pass it to MessagingPushConfigBuilder.appGroupId.")
            return false
        }
        return true
    }

    private func showCard() {
        guard let carousel else { return }
        let index = shownCards[position]
        let card = carousel.cards[index]
        // A space keeps the label's height, so the notification doesn't resize between cards.
        titleLabel.text = card.title ?? " "
        subtitleLabel.text = card.subtitle ?? " "
        cardBadge.text = "\(position + 1) / \(shownCards.count)"
        // A card without text reads as the push it's in, so VoiceOver has more to say than its position.
        let cardText = [card.title, card.subtitle].compactMap { $0 }
        let pushText = [content?.title, content?.body].compactMap { $0 }.first { !$0.isEmpty }
        cardView.accessibilityLabel = cardText.isEmpty ? pushText : cardText.joined(separator: ", ")
        cardView.accessibilityValue = carouselAccessibilityLabels.cardPosition(position + 1, shownCards.count)

        keepOnlyNearbyImages()
        imageView.image = images[index]
        if images[index] == nil {
            spinner.startAnimating()
        } else {
            spinner.stopAnimating()
        }
    }

    private func showFallback(_ content: UNNotificationContent) {
        carousel = nil
        titleLabel.text = content.title
        subtitleLabel.text = content.body
        subtitleLabel.numberOfLines = 3
        titleLabel.isHidden = false
        subtitleLabel.isHidden = false
        [previousButton, nextButton, cardBadge].forEach { $0.isHidden = true }
        spinner.stopAnimating()
        imageView.image = nil
        cardView.accessibilityLabel = [content.title, content.body].filter { !$0.isEmpty }.joined(separator: ", ")
        cardView.accessibilityValue = nil
        cardView.accessibilityHint = carouselAccessibilityLabels.openPushHint
        cardView.accessibilityCustomActions = []

        // Only the push's own image goes with its text, so card images the Notification Service Extension attached
        // are passed over. The image shows only once it decodes, so a bad file leaves no empty box.
        imageView.isHidden = true
        let ownImage = content.attachments.first { !PushCarousel.isCardAttachment($0.identifier) }
        guard let file = ownImage?.url else { return }
        let (size, scale) = (cardImageSize, screenScale)
        Self.imageQueue.async { [weak self] in
            let image = Self.cardImage(atFile: file, size: size, scale: scale)
            DispatchQueue.main.async {
                guard let self, self.content === content, let image else { return }
                self.imageView.image = image
                self.imageView.isHidden = false
                self.resizeToContent()
            }
        }
    }

    private func loadImage(forCard index: Int, of carousel: PushCarousel, content: UNNotificationContent, downloads: URLSession) {
        let (size, scale) = (cardImageSize, screenScale)
        let finish: (UIImage?, URL?, _ downloaded: Bool) -> Void = { [weak self] image, file, downloaded in
            DispatchQueue.main.async {
                // A later notification may have replaced this one while the image loaded.
                guard let self, self.content === content else {
                    if downloaded, let file { Self.remove([file]) }
                    return
                }
                if downloaded, let file { self.downloadedFiles.append(file) }
                self.finishLoadingImage(image, from: file, forCard: index)
            }
        }
        // Without the Notification Service Extension, or when it ran out of time or attached no card that decodes,
        // cards download here the way it downloads them: to disk, so a large image isn't held in memory, and under the
        // same rules. The task starts on the main queue, where a newer notification invalidates the session, so it's
        // never created on an invalidated one.
        let download = { [weak self] in
            guard self?.content === content else { return }
            DIGraphShared.shared.httpRequestRunner.downloadFile(url: carousel.cards[index].image, fileType: .pushCarouselCard, session: downloads) { downloaded in
                guard let downloaded else { return finish(nil, nil, false) }
                Self.imageQueue.async {
                    guard let image = Self.cardImage(atFile: downloaded, size: size, scale: scale) else {
                        Self.remove([downloaded])
                        return finish(nil, nil, false)
                    }
                    finish(image, downloaded, true)
                }
            }
        }

        guard let file = attachedFiles[PushCarousel.attachmentIdentifier(forCard: index)] else { return download() }
        Self.imageQueue.async {
            guard let image = Self.cardImage(atFile: file, size: size, scale: scale) else { return DispatchQueue.main.async(execute: download) }
            finish(image, file, false)
        }
    }

    /// Decodes again the images of the cards next to the one showing that were let go, and lets go of the rest.
    private func keepOnlyNearbyImages() {
        guard let content else { return }
        let nearby = nearbyCards
        images = images.filter { nearby.contains($0.key) }
        let (size, scale) = (cardImageSize, screenScale)
        for index in nearby where images[index] == nil {
            // A card still loading for the first time has no file yet, and shows when it loads.
            guard let file = cardFiles[index] else { continue }
            Self.imageQueue.async { [weak self] in
                let image = Self.cardImage(atFile: file, size: size, scale: scale)
                DispatchQueue.main.async {
                    guard let self, self.content === content, self.images[index] == nil else { return }
                    self.finishLoadingImage(image, from: file, forCard: index)
                }
            }
        }
    }

    /// The card showing and the cards either side of it, which the arrows and swipes reach next.
    private var nearbyCards: Set<Int> {
        let count = shownCards.count
        guard count > 0 else { return [] }
        return Set([position + count - 1, position, position + 1].map { shownCards[$0 % count] })
    }

    private func finishLoadingImage(_ image: UIImage?, from file: URL?, forCard index: Int) {
        guard carousel != nil else { return }
        guard let image, let file else {
            leaveOut(card: index)
            return
        }
        cardFiles[index] = file
        guard nearbyCards.contains(index) else { return }
        images[index] = image
        guard shownCards[position] == index else { return }
        spinner.stopAnimating()
        UIView.transition(with: imageView, duration: 0.2, options: .transitionCrossDissolve) {
            self.imageView.image = image
        }
    }

    private func leaveOut(card index: Int) {
        guard let removed = shownCards.firstIndex(of: index), let content else { return }
        shownCards.remove(at: removed)
        guard shownCards.count >= 2 else {
            showFallback(content)
            resizeToContent()
            return
        }
        if removed < position {
            position -= 1
        }
        position %= shownCards.count
        showCard()
    }

    private static func remove(_ files: [URL]) {
        files.forEach { try? FileManager.default.removeItem(at: $0) }
    }

    /// Lays out now so the notification takes the new height at once. Left to a later pass, an extension process the
    /// system reused kept the height it had before the content arrived.
    private func resizeToContent() {
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }
}

// MARK: - Layout

private extension PushCarouselViewController {
    func buildCardView() {
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 12
        imageView.backgroundColor = .secondarySystemBackground

        cardBadge.font = .monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        cardBadge.textColor = .white
        cardBadge.textAlignment = .center
        cardBadge.backgroundColor = Self.overlayBackground
        cardBadge.layer.cornerRadius = 10
        cardBadge.clipsToBounds = true
        spinner.hidesWhenStopped = true

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        subtitleLabel.font = .preferredFont(forTextStyle: .subheadline)
        subtitleLabel.textColor = .secondaryLabel
        [titleLabel, subtitleLabel].forEach { $0.adjustsFontForContentSizeCategory = true }

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.layoutMargins = UIEdgeInsets(top: 0, left: 4, bottom: 0, right: 4)
        textStack.isLayoutMarginsRelativeArrangement = true
        contentStack.addArrangedSubview(imageView)
        contentStack.addArrangedSubview(textStack)
        contentStack.axis = .vertical
        contentStack.spacing = 10

        view.addSubview(cardView)
        cardView.addSubview(contentStack)
        imageView.addSubview(cardBadge)
        imageView.addSubview(spinner)
        [cardView, contentStack, cardBadge, spinner].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }

        // Below required, so the stack can collapse the image when the fallback has none.
        let imageAspect = imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor, multiplier: 0.5)
        imageAspect.priority = .required - 1
        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: view.topAnchor),
            cardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            cardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            cardView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentStack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            contentStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            contentStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            imageAspect,
            cardBadge.topAnchor.constraint(equalTo: imageView.topAnchor, constant: 10),
            cardBadge.trailingAnchor.constraint(equalTo: imageView.trailingAnchor, constant: -10),
            cardBadge.heightAnchor.constraint(equalToConstant: 20),
            cardBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            spinner.centerXAnchor.constraint(equalTo: imageView.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: imageView.centerYAnchor)
        ])
    }

    /// VoiceOver reads a card as one button that opens it, with its position as the value. The arrows and the
    /// navigation actions, set with each carousel, move through the cards.
    func configureAccessibility() {
        cardView.isAccessibilityElement = true
        cardView.accessibilityTraits = .button
        view.accessibilityElements = [cardView, previousButton, nextButton]
    }

    func buildArrows() {
        for (button, symbol, label, action) in [
            (previousButton, "chevron.backward", carouselAccessibilityLabels.previousCard, #selector(showPreviousCard)),
            (nextButton, "chevron.forward", carouselAccessibilityLabels.nextCard, #selector(showNextCard))
        ] {
            button.setImage(UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)), for: .normal)
            button.tintColor = .white
            button.backgroundColor = Self.overlayBackground
            button.layer.cornerRadius = 22
            button.accessibilityLabel = label
            button.addTarget(self, action: action, for: .touchUpInside)
            button.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(button)
            NSLayoutConstraint.activate([
                // Apple's smallest touch target.
                button.widthAnchor.constraint(equalToConstant: 44),
                button.heightAnchor.constraint(equalToConstant: 44),
                button.centerYAnchor.constraint(equalTo: imageView.centerYAnchor)
            ])
        }
        NSLayoutConstraint.activate([
            previousButton.leadingAnchor.constraint(equalTo: imageView.leadingAnchor, constant: 10),
            nextButton.trailingAnchor.constraint(equalTo: imageView.trailingAnchor, constant: -10)
        ])
    }
}
