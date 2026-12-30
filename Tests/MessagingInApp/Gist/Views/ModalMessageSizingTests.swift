@testable import CioMessagingInApp
import UIKit
import XCTest

class ModalMessageSizingTests: XCTestCase {
    func test_fullScreenSize_givenPhoneInLandscape_expectFillsWindow() {
        // Large phones have a regular width in landscape.
        XCTAssertEqual(size(width: 956, height: 440, .regular, .compact), CGSize(width: 956, height: 440))
    }

    func test_fullScreenSize_givenNarrowSplitViewOnTablet_expectFillsWindow() {
        XCTAssertEqual(size(width: 375, height: 1376, .compact, .regular), CGSize(width: 375, height: 1376))
    }

    func test_fullScreenSize_givenTablet_expectShareOfWindowUpToMaxWidth() {
        let small = size(width: 744, height: 1133, .regular, .regular)
        XCTAssertEqual(small.width, 595.2, accuracy: 0.01)
        XCTAssertEqual(small.height, 906.4, accuracy: 0.01)

        let large = size(width: 1376, height: 1032, .regular, .regular)
        XCTAssertEqual(large.width, 640, accuracy: 0.01)
        XCTAssertEqual(large.height, 825.6, accuracy: 0.01)
    }

    private func size(
        width: CGFloat,
        height: CGFloat,
        _ horizontal: UIUserInterfaceSizeClass,
        _ vertical: UIUserInterfaceSizeClass
    ) -> CGSize {
        let traits = UITraitCollection(traitsFrom: [
            UITraitCollection(horizontalSizeClass: horizontal),
            UITraitCollection(verticalSizeClass: vertical)
        ])
        return ModalMessageSizing.fullScreenSize(in: CGSize(width: width, height: height), traits: traits)
    }
}
