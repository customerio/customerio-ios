import CioInternalCommon
import Foundation

/// Request to download a rich push's images in parallel and attach them in the order given. Only created by the
/// handler when the push has at least one valid image URL. An image that fails to download is left out. In-flight
/// downloads are cancelled when `NSEPushCoordinator` invalidates the shared `HttpClient`.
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

    /// Serializes download callbacks vs the snapshot for delivery (`cancel` / expiry) so both threads cannot touch the
    /// downloaded files or `push` concurrently, and `completionHandler` runs once.
    private let completionLock = NSLock()
    private var downloadedFiles: [URL?]
    private var pendingDownloads: Int
    private var isCompleted = false

    init(
        push: PushNotification,
        images: [Image],
        httpClient: HttpClient,
        completionHandler: @escaping (PushNotification) -> Void
    ) {
        self.completionHandler = completionHandler
        self.push = push
        self.images = images
        self.httpClient = httpClient
        self.downloadedFiles = Array(repeating: nil, count: images.count)
        self.pendingDownloads = images.count
    }

    func start() {
        // Each image downloads under its own rules, so a carousel's fallback image that follows card 1 still shows
        // when the card itself is refused.
        for (index, image) in images.enumerated() {
            httpClient.downloadFile(url: image.url, fileType: image.fileType) { [weak self] localFilePath in
                self?.finishDownload(at: index, localFilePath: localFilePath)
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
        downloadedFiles[index] = localFilePath
        pendingDownloads -= 1
        let allFinished = pendingDownloads == 0
        completionLock.unlock()

        if allFinished {
            completeDeliveringPush()
        }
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
