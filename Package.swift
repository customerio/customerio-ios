// swift-tools-version:5.5

/**
 Manifest file for Swift Package Manager. This file defines our Swift Package for customers to install our SDK modules into their app. 

 Resources to learn more about this file:
 * https://docs.swift.org/package-manager/PackageDescription/PackageDescription.html
 * https://github.com/apple/swift-package-manager/blob/main/Documentation/Usage.md
 */

import PackageDescription
import Foundation

// Swift Package Manager products are public-facing modules that developers can install into their app. 
// All .library() products will be visible to customers in Xcode when they install our SDK into their app.
// Therefore, it's important that we only expose modules that we want customers to use. Internal modules should not be included in this array.
var products: [PackageDescription.Product] = [
    .library(name: "DataPipelines", targets: ["CioDataPipelines"]),
    // Core push module, for apps that link no push provider product (APN or FCM) and still track push metrics or
    // receive Customer.io push through a wrapper SDK. MessagingPushAPN and MessagingPushFCM already include it.
    .library(name: "MessagingPush", targets: ["CioMessagingPush"]),
    .library(name: "MessagingPushAPN", targets: ["CioMessagingPushAPN"]),
    .library(name: "MessagingPushFCM", targets: ["CioMessagingPushFCM"]),
    // The Notification Content Extension that shows push carousels. Only the extension target links it.
    .library(name: "MessagingPushCarousel", targets: ["CioMessagingPushCarousel"]),
    // Firebase adapter for MessagingPushFCM, previously the separate customerio-ios-fcm package. It declares no Firebase
    // dependency: the app links FirebaseMessaging, and the adapter finds it at runtime.
    .library(name: "CioFirebaseWrapper", targets: ["CioFirebaseWrapper"]),
    .library(name: "MessagingInApp", targets: ["CioMessagingInApp"]),
    .library(name: "MessagingInbox", targets: ["CioMessagingInbox"]),
    .library(name: "Location", targets: ["CioLocation"]),
    .library(name: "LocationGeofence", targets: ["CioLocationGeofence"]),
    .library(name: "LiveActivities", targets: ["CioLiveActivities"]),
    .library(name: "LiveActivities_Attributes", targets: ["CioLiveActivities_Attributes"]),
    .library(name: "LiveActivities_Templates", targets: ["CioLiveActivities_Templates"])
]

// We don't want to expose internal modules to customers when they install our SDK, but two of our own jobs need them as products:
// - the test coverage report only gives a module its own entry when it's a product (fastlane/Scanfile sets the variable);
// - the API baselines need a scheme per module, and Xcode only creates schemes for products (scripts/generate-api-docs.sh sets it).
// Don't use `CI` here: almost every CI service sets it, so customers would see a different product list on their CI machines
// than on their laptops.
if (ProcessInfo.processInfo.environment["CUSTOMERIO_EXPOSE_INTERNAL_PRODUCTS"] != nil) {
    products.append(.library(name: "InternalCommon", targets: ["CioInternalCommon"]))
    products.append(.library(name: "Migration", targets: ["CioTrackingMigration"]))
}

let package = Package(
    name: "Customer.io",
    platforms: [
        .iOS(.v15)
    ],
    products: products,
    dependencies: [
        // Help for the format of declaring SPM dependencies:
        // https://web.archive.org/web/20220525200227/https://www.timc.dev/posts/understanding-swift-packages/
        //
        // Update to exact version until wrapper SDKs become part of testing pipeline.
        

        .package(name: "CioAnalytics", url: "https://github.com/customerio/cdp-analytics-swift.git", .exact("1.10.4+cio.1")),
        
        // SSE (Server-Sent Events) client for real-time in-app messaging.
        // Allows 3.3.x and 3.4.x, matching the podspec. 3.4.0 reports a server-closed stream to the
        // connection error handler before `onClosed`, and `SseConnectionManager` handles both. Apps that also
        // use LaunchDarkly's iOS SDK 11.7 or later need 3.4.0. Check what 3.5 changes before allowing it.
        .package(url: "https://github.com/LaunchDarkly/swift-eventsource.git", "3.3.0"..<"3.5.0"),

        // Jist SwiftUI renderer used by the Visual Inbox overlay (`CioMessagingInbox`).
        // Published release from the Jist monorepo (its root Package.swift exposes the `Jist` product;
        // the SwiftPM release is the `vX.Y.Z` git tag).
        // Pinned exactly, matching the podspec and the Android Gradle pin, so one SDK version always
        // resolves one Jist across every package manager (Jist is 0.x — minor bumps may break).
        .package(url: "https://github.com/customerio/jist.git", .exact("0.1.0"))
    ],
    targets: [ 
        // Common - Code used by multiple modules in the SDK project.
        // this module is *not* exposed to the public. It's used internally. 
        .target(name: "CioInternalCommon",
                path: "Sources/Common"),
        .testTarget(name: "CommonTests",
                    dependencies: ["CioInternalCommon", "SharedTests", "CioInternalCommonMocks"],
                    path: "Tests/Common"),
        // Migration
        // this module handles Journeys tasks migration to Datapipeline.
        .target(name: "CioTrackingMigration",
                dependencies: ["CioInternalCommon"],
                path: "Sources/Migration"),
        .testTarget(name: "MigrationTests",
                    dependencies: ["CioTrackingMigration", "SharedTests", "CioInternalCommonMocks", "CioTrackingMigrationMocks"],
                    path: "Tests/Migration"),
        // shared code dependency that other test targets use.
        .target(name: "SharedTests",
                dependencies: ["CioInternalCommon"],
                path: "Tests/Shared",
                resources: [
                    .copy("SampleDataFiles") // static files that are used in test functions.
                ]),

        // Per-module mock targets. The auto-generated AutoMockable mocks live here (Tests/Mocks/<Module>) instead of
        // inside the shipped Sources/<Module> targets, so that:
        //   1. mocks are never compiled into the products customers install (these targets are not `.library` products), and
        //   2. each test target links only the mock targets it actually uses, preserving per-module test isolation
        //      (e.g. MessagingPushTests does not transitively link DataPipeline / MessagingInApp).
        // The generated mocks `@testable import` their source module(s); this is allowed because these targets are only
        // ever built as dependencies of test targets (i.e. in the test build graph, where testability is enabled).
        .target(name: "CioInternalCommonMocks",
                dependencies: ["CioInternalCommon"],
                path: "Tests/Mocks/Common"),
        .target(name: "CioTrackingMigrationMocks",
                dependencies: ["CioTrackingMigration", "CioInternalCommon"],
                path: "Tests/Mocks/Migration"),
        .target(name: "CioMessagingPushMocks",
                dependencies: ["CioMessagingPush", "CioInternalCommon"],
                path: "Tests/Mocks/MessagingPush"),
        .target(name: "CioDataPipelinesMocks",
                dependencies: ["CioDataPipelines", "CioInternalCommon"],
                path: "Tests/Mocks/DataPipeline"),
        .target(name: "CioMessagingPushAPNMocks",
                dependencies: ["CioMessagingPushAPN", "CioMessagingPush", "CioInternalCommon"],
                path: "Tests/Mocks/MessagingPushAPN"),
        .target(name: "CioMessagingPushFCMMocks",
                dependencies: ["CioMessagingPushFCM", "CioMessagingPush", "CioInternalCommon"],
                path: "Tests/Mocks/MessagingPushFCM"),
        .target(name: "CioMessagingInAppMocks",
                dependencies: ["CioMessagingInApp", "CioInternalCommon"],
                path: "Tests/Mocks/MessagingInApp"),
        .target(name: "CioLocationGeofenceMocks",
                dependencies: ["CioLocationGeofence", "CioLocation", "CioInternalCommon"],
                path: "Tests/Mocks/LocationGeofence"),

        // Messaging Push 
        .target(name: "CioMessagingPush",
                dependencies: ["CioInternalCommon"],
                path: "Sources/MessagingPush",
                resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                ]),
        .testTarget(name: "MessagingPushTests",
                    dependencies: ["CioMessagingPush", "SharedTests", "CioInternalCommonMocks", "CioMessagingPushMocks"],
                    path: "Tests/MessagingPush"),
        
        // Data Pipeline
        .target(name: "CioDataPipelines",
                dependencies: ["CioInternalCommon", "CioTrackingMigration", 
                    .product(name: "CioAnalytics", package: "CioAnalytics")],
                path: "Sources/DataPipeline", resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                ]),
        .testTarget(name: "DataPipelineTests",
                    dependencies: ["CioDataPipelines", "CioInternalCommon", "SharedTests", "CioInternalCommonMocks", "CioDataPipelinesMocks"],
                    path: "Tests/DataPipeline"),

        // APN
        .target(name: "CioMessagingPushAPN",
                dependencies: ["CioMessagingPush"],
                path: "Sources/MessagingPushAPN",
                resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                ]),
        .testTarget(name: "MessagingPushAPNTests",
                    dependencies: ["CioMessagingPushAPN", "SharedTests", "CioInternalCommonMocks", "CioMessagingPushMocks", "CioMessagingPushAPNMocks"],
                    path: "Tests/MessagingPushAPN"),
        .testTarget(name: "ScenarioTests",
                    dependencies: ["CioDataPipelines", "CioMessagingPushAPN", "CioMessagingPush", "CioInternalCommon", "SharedTests"],
                    path: "Tests/Scenarios"),
        // FCM 
        .target(name: "CioMessagingPushFCM",
                dependencies: ["CioMessagingPush"],
                path: "Sources/MessagingPushFCM",
                resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                ]),
        .testTarget(name: "MessagingPushFCMTests",
                    dependencies: ["CioMessagingPushFCM", "SharedTests", "CioInternalCommonMocks", "CioMessagingPushMocks", "CioMessagingPushFCMMocks"],
                    path: "Tests/MessagingPushFCM"),
        // Push carousel content extension
        .target(name: "CioMessagingPushCarousel",
                dependencies: ["CioMessagingPush"],
                path: "Sources/MessagingPushCarousel",
                // Without an explicit link the extension crashes on launch.
                linkerSettings: [.linkedFramework("UserNotificationsUI")]),
        .testTarget(name: "MessagingPushCarouselTests",
                    dependencies: ["CioMessagingPushCarousel", "CioMessagingPush", "SharedTests"],
                    path: "Tests/MessagingPushCarousel"),
        // FCM Firebase adapter. No package dependency on Firebase, so APN-only apps never resolve, fetch or build it.
        .target(name: "CioFirebaseWrapper",
                dependencies: ["CioMessagingPushFCM", "CioMessagingPush", "CioInternalCommon"],
                path: "Sources/FirebaseWrapper"),
        .testTarget(name: "FirebaseWrapperTests",
                    dependencies: ["CioFirebaseWrapper", "CioMessagingPushFCM", "CioInternalCommon", "CioInternalCommonMocks"],
                    path: "Tests/FirebaseWrapper"),

        // Messaging in-app
        .target(name: "CioMessagingInApp",
                dependencies: [
                    "CioInternalCommon",
                    .product(name: "LDSwiftEventSource", package: "swift-eventsource")
                ],
                path: "Sources/MessagingInApp",
                resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                ]),
        .testTarget(name: "MessagingInAppTests",
                    dependencies: ["CioMessagingInApp", "SharedTests", "CioInternalCommonMocks", "CioMessagingInAppMocks"],
                    path: "Tests/MessagingInApp"),

        // Messaging Inbox (Visual Inbox overlay UI)
        // SwiftUI overlay that renders the visual inbox via Jist. Wraps the headless data layer
        // exposed by CioMessagingInApp through the @_spi(VisualInbox) facade.
        .target(name: "CioMessagingInbox",
                dependencies: [
                    "CioMessagingInApp",
                    "CioInternalCommon",
                    .product(name: "Jist", package: "jist")
                ],
                path: "Sources/MessagingInbox",
                resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                    .process("Resources/CioInboxAssets.xcassets"),
                ]),
        .testTarget(name: "MessagingInboxTests",
                    dependencies: ["CioMessagingInbox", "CioMessagingInApp", "SharedTests", "CioInternalCommonMocks"],
                    path: "Tests/MessagingInbox"),

        // Location
        .target(name: "CioLocation",
                dependencies: ["CioInternalCommon"],
                path: "Sources/Location",
                resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                ]),
        .testTarget(name: "LocationTests",
                    dependencies: ["CioLocation", "CioInternalCommon", "SharedTests", "CioInternalCommonMocks"],
                    path: "Tests/Location"),

        // Location Geofence - opt-in geofence module that depends on Location.
        .target(name: "CioLocationGeofence",
                dependencies: ["CioLocation", "CioInternalCommon"],
                path: "Sources/LocationGeofence",
                resources: [
                    .process("Resources/PrivacyInfo.xcprivacy"),
                ]),
        .testTarget(name: "LocationGeofenceTests",
                    dependencies: ["CioLocationGeofence", "CioLocation", "CioInternalCommon", "SharedTests", "CioInternalCommonMocks", "CioLocationGeofenceMocks"],
                    path: "Tests/LocationGeofence"),

        // Live Activities — protocol only, no SDK dependency.
        // Safe to import in any target (app, widget extension) that needs CIOActivityAttribute.
        .target(name: "CioLiveActivities_Attributes",
                dependencies: [],
                path: "Sources/LiveActivities_Attributes"),

        // Live Activities — bundled UI templates (SwiftUI/WidgetKit).
        // Import in both the app target and the widget extension when using a built-in template.
        .target(name: "CioLiveActivities_Templates",
                dependencies: ["CioLiveActivities_Attributes"],
                path: "Sources/LiveActivities_Templates"),

        // Live Activities — observation module.
        .target(name: "CioLiveActivities",
                dependencies: ["CioInternalCommon", "CioLiveActivities_Attributes"],
                path: "Sources/LiveActivities"),
        .testTarget(name: "LiveActivitiesTests",
                    dependencies: ["CioLiveActivities", "CioInternalCommon"],
                    path: "Tests/LiveActivities"),
    ]
)
