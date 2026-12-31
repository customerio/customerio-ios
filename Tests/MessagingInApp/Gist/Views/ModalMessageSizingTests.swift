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

    // MARK: - keyboardInset

    private let screen = CGRect(x: 0, y: 0, width: 1032, height: 1376)
    /// The centered box in a full-size window.
    private let message = CGRect(x: 196, y: 138, width: 640, height: 1100)

    func test_keyboardInset_givenDockedKeyboard_expectPartOfMessageItCovers() {
        let docked = CGRect(x: 0, y: 970, width: 1032, height: 406)

        XCTAssertEqual(ModalMessageSizing.keyboardInset(keyboard: docked, message: message, screen: screen), 268)
    }

    func test_keyboardInset_givenKeyboardThatTakesNoSpace_expectNil() {
        let keyboards = [
            "floating": CGRect(x: 0, y: 1106, width: 334, height: 270),
            "undocked": CGRect(x: 0, y: 500, width: 1032, height: 406),
            // The keyboard ends below the message but above the bottom of the
            // screen.
            "undocked, low": CGRect(x: 0, y: 940, width: 1032, height: 406),
            "docked, below the message": CGRect(x: 0, y: 1307, width: 1032, height: 69),
            "hidden": CGRect(x: 0, y: 1376, width: 1032, height: 406)
        ]
        for (name, keyboard) in keyboards {
            XCTAssertNil(ModalMessageSizing.keyboardInset(keyboard: keyboard, message: message, screen: screen), name)
        }
    }

    func test_keyboardInset_givenFloatingKeyboardAsWideAsNarrowWindow_expectNil() {
        let window = CGRect(x: 0, y: 0, width: 320, height: 1376)
        let floating = CGRect(x: 0, y: 1106, width: 334, height: 270)

        XCTAssertNil(ModalMessageSizing.keyboardInset(keyboard: floating, message: window, screen: screen))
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
