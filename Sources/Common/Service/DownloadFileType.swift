import Foundation

public enum DownloadFileType {
    case richPushImage
    /// A push carousel's card image. Unlike a rich push image, it's refused when an HTTP server answers with an error or
    /// the file is over the carousel contract's 5 MB, so the carousel leaves the card out instead of showing a placeholder.
    case pushCarouselCard

    func directoryToSaveFiles(fileManager: FileManager) -> URL {
        var baseDirectory: URL = fileManager.temporaryDirectory

        switch self {
        case .richPushImage, .pushCarouselCard: baseDirectory = fileManager.temporaryDirectory
        }

        return baseDirectory.appendingPathComponent("cio_sdk", isDirectory: true)
    }

    func accepts(_ response: URLResponse, file: URL) -> Bool {
        switch self {
        case .richPushImage:
            return true
        case .pushCarouselCard:
            if let status = (response as? HTTPURLResponse)?.statusCode, !(200 ..< 300).contains(status) {
                return false
            }
            guard let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return false }
            return size <= 5 * 1024 * 1024
        }
    }
}
