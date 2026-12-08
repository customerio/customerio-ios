import ImageIO
import UIKit

extension PushCarouselViewController {
    /// The image at `file` drawn at the card's size, centre-cropped when it isn't 2:1, so each card costs the same
    /// memory whatever its source.
    static func cardImage(atFile file: URL, size: CGSize, scale: CGFloat) -> UIImage? {
        let scoped = file.startAccessingSecurityScopedResource()
        defer {
            if scoped { file.stopAccessingSecurityScopedResource() }
        }
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber).map({ CGFloat(truncating: $0) }),
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber).map({ CGFloat(truncating: $0) }),
              width > 0, height > 0
        else { return nil }

        // Decoded only as large as filling the card needs.
        let fill = min(max(size.width * scale / width, size.height * scale / height), 1)
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: max(width, height) * fill
        ] as CFDictionary
        guard let decoded = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }

        let image = UIImage(cgImage: decoded)
        let drawScale = max(size.width / image.size.width, size.height / image.size.height)
        let drawn = CGSize(width: image.size.width * drawScale, height: image.size.height * drawScale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: CGPoint(x: (size.width - drawn.width) / 2, y: (size.height - drawn.height) / 2), size: drawn))
        }
    }
}
