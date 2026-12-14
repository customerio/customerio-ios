import ImageIO
import UIKit

extension PushCarouselViewController {
    /// The card's size on screen: 2:1 across the view, inside its margins.
    var cardImageSize: CGSize {
        let width = max(view.bounds.width, 320) - 24
        return CGSize(width: width, height: width / 2)
    }

    var screenScale: CGFloat {
        view.window?.screen.scale ?? 3
    }

    /// The image at `file` drawn at the card's size, centre-cropped when it isn't 2:1, so each card costs the same
    /// memory whatever its source.
    static func cardImage(atFile file: URL, size: CGSize, scale: CGFloat) -> UIImage? {
        guard let decoded = decodedCardImage(atFile: file, size: size, scale: scale) else { return nil }
        let image = UIImage(cgImage: decoded)
        let drawScale = max(size.width / image.size.width, size.height / image.size.height)
        let drawn = CGSize(width: image.size.width * drawScale, height: image.size.height * drawScale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: CGPoint(x: (size.width - drawn.width) / 2, y: (size.height - drawn.height) / 2), size: drawn))
        }
    }

    /// The image at `file` decoded only as large as filling the card needs, its longest edge at most twice the card's.
    /// That keeps images up to 1:2 portrait or 4:1 wide sharp, and a taller or wider one, which fills the card with a
    /// thin slice of itself, decodes a little soft at a bounded size.
    static func decodedCardImage(atFile file: URL, size: CGSize, scale: CGFloat) -> CGImage? {
        let scoped = file.startAccessingSecurityScopedResource()
        defer {
            if scoped { file.stopAccessingSecurityScopedResource() }
        }
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let pixelWidth = (properties[kCGImagePropertyPixelWidth] as? NSNumber).map({ CGFloat(truncating: $0) }),
              let pixelHeight = (properties[kCGImagePropertyPixelHeight] as? NSNumber).map({ CGFloat(truncating: $0) }),
              pixelWidth > 0, pixelHeight > 0
        else { return nil }
        // A photo stored sideways says so in its orientation (5 to 8), and the thumbnail below comes out turned upright.
        let sideways = ((properties[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1) >= 5
        let (width, height) = sideways ? (pixelHeight, pixelWidth) : (pixelWidth, pixelHeight)

        let fill = min(max(size.width * scale / width, size.height * scale / height), 1)
        let longestEdge = min(max(width, height) * fill, 2 * max(size.width, size.height) * scale)
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: longestEdge
        ] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }
}
