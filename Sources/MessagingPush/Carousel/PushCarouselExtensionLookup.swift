import CioInternalCommon
import Foundation

/// Looks in the app's PlugIns folder for the Notification Content Extension that shows push carousels. Without one,
/// the SDK downloads no card images and leaves the app's notification categories alone.
struct PushCarouselExtensionLookup {
    private let plugIns: URL

    /// `processBundle` is this process's bundle: the app's own, or one of its extensions', which sit in its PlugIns folder.
    init(processBundle: URL) {
        // Foundation knows where an app keeps its PlugIns folder, which a Mac Catalyst app keeps inside `Contents`.
        self.plugIns = processBundle.pathExtension == "appex"
            ? processBundle.deletingLastPathComponent()
            : Bundle(url: processBundle)?.builtInPlugInsURL ?? processBundle.appendingPathComponent("PlugIns", isDirectory: true)
    }

    /// Whether one of the app's extensions is a content extension for the carousel category. Only a find counts, so a
    /// PlugIns folder that can't be read means no: the extension downloads any card images the NSE didn't, and an app
    /// can read its own bundle.
    func appHasCarouselExtension() -> Bool {
        let extensions: [URL]
        do {
            extensions = try FileManager.default.contentsOfDirectory(at: plugIns, includingPropertiesForKeys: nil)
        } catch CocoaError.fileReadNoSuchFile {
            return false
        } catch {
            DIGraphShared.shared.logger.error("Push carousel: couldn't look for the carousel extension, so carousels are handled as if the app doesn't have it.", nil, error)
            return false
        }
        return extensions.contains(where: Self.showsCarousels)
    }

    private static func showsCarousels(_ appExtension: URL) -> Bool {
        guard let nsExtension = Bundle(url: appExtension)?.infoDictionary?["NSExtension"] as? [String: Any],
              nsExtension["NSExtensionPointIdentifier"] as? String == "com.apple.usernotifications.content-extension",
              let attributes = nsExtension["NSExtensionAttributes"] as? [String: Any]
        else { return false }

        switch attributes["UNNotificationExtensionCategory"] {
        case let category as String: return category == PushCarousel.category
        case let categories as [String]: return categories.contains(PushCarousel.category)
        default: return false
        }
    }
}

extension DIGraphShared {
    var pushCarouselExtensionLookup: PushCarouselExtensionLookup {
        getOverriddenInstance() ?? PushCarouselExtensionLookup(processBundle: Bundle.main.bundleURL)
    }
}
