import CioInternalCommon
import Foundation

/// Request to download a rich push's images in parallel and attach them in the order given. Only created by the
/// handler when the push has at least one valid image URL. An image that fails to download is left out. In-flight
/// downloads are cancelled when `NSEPushCoordinator` invalidates the shared `HttpClient`.
///
/// The push waits for its own image as it always has, and for a carousel's cards only until `cardWait` after the start,
/// the same 8 seconds Android allows. A card that misses it is left to the carousel extension, which downloads any
/// card the push doesn't carry.
class RichPushRequest {
    struct Image {
        let attachmentIdentifier: String
        let url: URL
        let fileType: DownloadFileType
    }

    private let completionHandler: (PushNotification) -> Void
    private var push: PushNotification
    private let images: [Image]
    private let httpClient: HttpClient
    private let cardWait: TimeInterval

    /// Serializes download callbacks vs the snapshot for delivery (`cancel` / expiry) so both threads cannot touch the
    /// downloaded files or `push` concurrently, and `completionHandler` runs once.
    private let completionLock = NSLock()
    private var downloadedFiles: [URL?]
    private var finishedDownloads = Set<Int>()
    private var cardWaitIsOver = false
    private var isCompleted = false

    init(
        push: PushNotification,
        images: [Image],
        httpClient: HttpClient,
        cardWait: TimeInterval = 8,
        completionHandler: @escaping (PushNotification) -> Void
    ) {
        self.completionHandler = completionHandler
        self.push = push
        self.images = images
        self.httpClient = httpClient
        self.cardWait = cardWait
        self.downloadedFiles = Array(repeating: nil, count: images.count)
    }

    func start() {
        // Each image downloads under its own rules, so a carousel's fallback image that follows card 1 still shows
        // when the card itself is refused.
        for (index, image) in images.enumerated() {
            httpClient.downloadFile(url: image.url, fileType: image.fileType) { [weak self] localFilePath in
                guard let self else {
                    // The NSE lets go of the request once the push is out, and a card can finish after that.
                    localFilePath.map { try? FileManager.default.removeItem(at: $0) }
                    return
                }
                self.finishDownload(at: index, localFilePath: localFilePath)
            }
        }
        if images.contains(where: { PushCarousel.isCardAttachment($0.attachmentIdentifier) }) {
            DispatchQueue.global().asyncAfter(deadline: .now() + cardWait) { [weak self] in
                self?.endCardWait()
            }
        }
    }

    /// Call when the request must be aborted (e.g. NSE expiry). Completes with the images downloaded so far.
    /// Does not call `httpClient.cancel` — the NSE coordinator cancels the shared `HttpClient` once for the whole notification.
    func cancel() {
        completeDeliveringPush()
    }

    private func finishDownload(at index: Int, localFilePath: URL?) {
        completionLock.lock()
        guard !isCompleted else {
            completionLock.unlock()
            // The push went out without it.
            localFilePath.map { try? FileManager.default.removeItem(at: $0) }
            return
        }
        downloadedFiles[index] = localFilePath
        finishedDownloads.insert(index)
        let isReady = isReadyToDeliver
        completionLock.unlock()

        if isReady {
            completeDeliveringPush()
        }
    }

    private func endCardWait() {
        completionLock.lock()
        cardWaitIsOver = true
        let isReady = isReadyToDeliver
        completionLock.unlock()

        if isReady {
            completeDeliveringPush()
        }
    }

    /// Read under `completionLock`. Cards go only behind the push's own image, so once that has failed the push goes out
    /// without waiting for them.
    private var isReadyToDeliver: Bool {
        let ownImagesFinished = images.indices.allSatisfy {
            finishedDownloads.contains($0) || PushCarousel.isCardAttachment(images[$0].attachmentIdentifier)
        }
        guard ownImagesFinished else { return false }
        let ownImageFailed = downloadedFiles.first.map { $0 == nil } ?? true
        return finishedDownloads.count == images.count || cardWaitIsOver || ownImageFailed
    }

    /// Delivers `completionHandler` at most once, under the lock: a `cancel()` that finds the request already finished
    /// returns only after the composed push was handed over, so an NSE expiry at that moment can deliver it.
    private func completeDeliveringPush() {
        completionLock.lock()
        defer { completionLock.unlock() }
        guard !isCompleted else { return }
        isCompleted = true

        let attachments = zip(images, downloadedFiles).compactMap { image, file in
            file.map { PushAttachment(identifier: image.attachmentIdentifier, localFileUrl: $0) }
        }
        if !attachments.isEmpty {
            push.cioAttachments = attachments
        }
        // The system shows the first attachment as the push's image, in the banner and in apps without the carousel
        // extension. Card images go only behind the push's own image, so when it's missing or couldn't be attached the
        // carousel extension downloads the cards itself.
        if let first = push.cioAttachments.first, PushCarousel.isCardAttachment(first.identifier) {
            push.cioAttachments = []
            attachments.forEach { try? FileManager.default.removeItem(at: $0.localFileUrl) }
        }
        completionHandler(push)
    }
}
