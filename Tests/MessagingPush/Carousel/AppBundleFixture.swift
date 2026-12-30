@testable import CioInternalCommon
@testable import CioMessagingPush
import Foundation

/// An app bundle on disk, with extensions in its PlugIns folder described by their `NSExtension` Info.plist entry.
enum AppBundleFixture {
    static let carouselExtension = contentExtension(categories: "io.customer.push.carousel.v1")
    static let serviceExtension: [String: Any] = ["NSExtensionPointIdentifier": "com.apple.usernotifications.service"]

    /// `categories` is the `UNNotificationExtensionCategory` value: one category, or an array of them.
    static func contentExtension(categories: Any) -> [String: Any] {
        [
            "NSExtensionPointIdentifier": "com.apple.usernotifications.content-extension",
            "NSExtensionAttributes": ["UNNotificationExtensionCategory": categories]
        ]
    }

    /// `App.app` in a new temporary folder. `nil` extensions leaves out the PlugIns folder, like an app with none.
    static func make(extensions: [String: [String: Any]]?) throws -> URL {
        let app = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("App.app", isDirectory: true)
        try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
        for (name, nsExtension) in extensions ?? [:] {
            let appex = app.appendingPathComponent("PlugIns/\(name).appex", isDirectory: true)
            try FileManager.default.createDirectory(at: appex, withIntermediateDirectories: true)
            let infoPlist = try PropertyListSerialization.data(fromPropertyList: ["NSExtension": nsExtension], format: .binary, options: 0)
            try infoPlist.write(to: appex.appendingPathComponent("Info.plist"))
        }
        return app
    }

    /// Makes the SDK look for the carousel extension in a new app bundle with these extensions.
    static func useApp(withExtensions extensions: [String: [String: Any]]?, in diGraph: DIGraphShared) throws {
        let lookup = try PushCarouselExtensionLookup(processBundle: make(extensions: extensions))
        diGraph.override(value: lookup, forType: PushCarouselExtensionLookup.self)
    }
}
