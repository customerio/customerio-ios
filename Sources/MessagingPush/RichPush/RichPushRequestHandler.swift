import CioInternalCommon
import Foundation

/// Handles rich-push image downloads for one logical scope (e.g. one NSE coordinator).
/// Use a dedicated instance per concurrent notification so `stopAll()` does not cancel other work.
class RichPushRequestHandler {
    @Atomic private var requests: [String: RichPushRequest] = [:]

    init() {}

    func startRequest(
        push: PushNotification,
        httpClient: HttpClient,
        completionHandler: @escaping (PushNotification) -> Void
    ) {
        let images = Self.images(in: push)
        guard !images.isEmpty else {
            completionHandler(push)
            return
        }

        let requestId = push.pushId

        if requests[requestId] != nil {
            // Same pushId already in flight; must complete so NSE coordinator continuations do not hang.
            completionHandler(push)
            return
        }

        let newRequest = RichPushRequest(
            push: push,
            images: images,
            httpClient: httpClient,
            completionHandler: completionHandler
        )
        requests[requestId] = newRequest

        newRequest.start()
    }

    /// The push's own image comes first, so the collapsed banner and any app without the carousel extension show the
    /// marketer's fallback. In an app with the carousel extension, a carousel's cards follow, for the extension to show
    /// without downloading them. Cards go only behind that image, so a push without one leaves them to the extension.
    private static func images(in push: PushNotification) -> [RichPushRequest.Image] {
        guard let fallbackImageText = push.cioImage, let fallbackImage = URL(string: fallbackImageText) else { return [] }
        var images: [RichPushRequest.Image] = [
            .init(attachmentIdentifier: "\(push.cioAttachmentsPrefix)\(String.random)", url: fallbackImage, fileType: .richPushImage)
        ]
        if let carousel = PushCarousel(userInfo: push.data), DIGraphShared.shared.pushCarouselExtensionLookup.appHasCarouselExtension() {
            images += carousel.cards.indices.map {
                .init(attachmentIdentifier: PushCarousel.attachmentIdentifier(forCard: $0), url: carousel.cards[$0].image, fileType: .pushCarouselCard)
            }
        }
        return images
    }

    func stopAll() {
        requests.forEach {
            $0.value.cancel()
        }

        requests = [:]
    }
}
