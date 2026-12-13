@testable import CioMessagingPush
import Foundation
import XCTest

class PushCarouselExtensionLookupTests: XCTestCase {
    func test_appHasCarouselExtension_givenContentExtensionForTheCarouselCategory_expectTrue() throws {
        let app = try AppBundleFixture.make(extensions: [
            "NotificationService": AppBundleFixture.serviceExtension,
            "PushCarousel": AppBundleFixture.carouselExtension
        ])

        XCTAssertTrue(PushCarouselExtensionLookup(processBundle: app).appHasCarouselExtension())
    }

    func test_appHasCarouselExtension_givenCarouselCategoryAmongOthers_expectTrue() throws {
        let app = try AppBundleFixture.make(extensions: [
            "Content": AppBundleFixture.contentExtension(categories: ["app.order-status", "io.customer.push.carousel.v1"])
        ])

        XCTAssertTrue(PushCarouselExtensionLookup(processBundle: app).appHasCarouselExtension())
    }

    func test_appHasCarouselExtension_givenOnlyOtherExtensions_expectFalse() throws {
        let app = try AppBundleFixture.make(extensions: [
            "NotificationService": AppBundleFixture.serviceExtension,
            "OrderStatus": AppBundleFixture.contentExtension(categories: "app.order-status")
        ])

        XCTAssertFalse(PushCarouselExtensionLookup(processBundle: app).appHasCarouselExtension())
    }

    func test_appHasCarouselExtension_givenAppWithoutExtensions_expectFalse() throws {
        let app = try AppBundleFixture.make(extensions: nil)

        XCTAssertFalse(PushCarouselExtensionLookup(processBundle: app).appHasCarouselExtension())
    }

    func test_appHasCarouselExtension_givenRunningInTheServiceExtension_expectItsSiblingFound() throws {
        let app = try AppBundleFixture.make(extensions: [
            "NotificationService": AppBundleFixture.serviceExtension,
            "PushCarousel": AppBundleFixture.carouselExtension
        ])
        let serviceExtension = app.appendingPathComponent("PlugIns/NotificationService.appex")

        XCTAssertTrue(PushCarouselExtensionLookup(processBundle: serviceExtension).appHasCarouselExtension())
    }

    func test_appHasCarouselExtension_givenPlugInsFolderCannotBeRead_expectTrue() throws {
        let app = try AppBundleFixture.make(extensions: ["NotificationService": AppBundleFixture.serviceExtension])
        let plugIns = app.appendingPathComponent("PlugIns").path
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: plugIns)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: plugIns) }

        XCTAssertTrue(PushCarouselExtensionLookup(processBundle: app).appHasCarouselExtension())
    }
}
