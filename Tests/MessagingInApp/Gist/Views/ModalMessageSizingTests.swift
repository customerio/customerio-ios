import SharedTests
import UIKit
import XCTest

@testable import CioInternalCommon
@testable import CioMessagingInApp

class ModalMessageSizingTests: UnitTest {
    // MARK: - of

    func test_of_givenFullScreen_expectFullScreenOnEveryIdiom() {
        for idiom in [UIUserInterfaceIdiom.phone, .pad, .mac, .unspecified] {
            for position in [MessagePosition.top, .center, .bottom] {
                XCTAssertEqual(
                    ModalMessageSizing.of(position: position, fullScreen: true, idiom: idiom),
                    .fullScreen,
                    "\(idiom.rawValue) \(position)"
                )
            }
        }
    }

    func test_of_givenNotFullScreen_expectContentSizedAtPosition() {
        for idiom in [UIUserInterfaceIdiom.phone, .pad] {
            for position in [MessagePosition.top, .center, .bottom] {
                XCTAssertEqual(
                    ModalMessageSizing.of(position: position, fullScreen: false, idiom: idiom),
                    .content(position),
                    "\(idiom.rawValue) \(position)"
                )
            }
        }
    }

    // MARK: - fullScreenBottomInset

    func test_fullScreenBottomInset_givenNoKeyboard_expectZero() {
        XCTAssertEqual(ModalMessageSizing.fullScreenBottomInset(keyboardOverlap: 0, safeAreaBottom: 34), 0)
    }

    func test_fullScreenBottomInset_givenKeyboard_expectOverlapPastSafeArea() {
        XCTAssertEqual(ModalMessageSizing.fullScreenBottomInset(keyboardOverlap: 336, safeAreaBottom: 34), 302)
    }

    func test_fullScreenBottomInset_givenKeyboardShorterThanSafeArea_expectZero() {
        XCTAssertEqual(ModalMessageSizing.fullScreenBottomInset(keyboardOverlap: 20, safeAreaBottom: 34), 0)
    }

    func test_fullScreenBottomInset_givenNoSafeArea_expectFullOverlap() {
        XCTAssertEqual(ModalMessageSizing.fullScreenBottomInset(keyboardOverlap: 336, safeAreaBottom: 0), 336)
    }

    // MARK: - GistModalViewController

    func test_setup_givenFullScreen_expectPinnedToSafeAreaWithoutWidthCap() {
        let controller = makeController(fullScreen: true)

        XCTAssertEqual(controller.sizing, .fullScreen)
        let constraints = controller.view.constraints
        XCTAssertFalse(constraints.contains { $0.isActive && $0.firstAttribute == .width && $0.constant == 414 })
        XCTAssertNil(controller.heightConstraint)
        let pinned = Set(constraints.filter { $0.firstItem === controller.gistView && $0.isActive }.map(\.firstAttribute))
        XCTAssertEqual(pinned, [.leading, .trailing, .top, .bottom])
    }

    func test_setup_givenNotFullScreen_expectContentSizedWithWidthCap() {
        let controller = makeController(fullScreen: false)

        XCTAssertEqual(controller.sizing, .content(.center))
        XCTAssertTrue(controller.gistView.constraints.contains { $0.isActive && $0.firstAttribute == .width && $0.constant == 414 })
        XCTAssertNotNil(controller.heightConstraint)
    }

    private var retainedGistView: GistView?

    private func makeController(fullScreen: Bool) -> GistModalViewController {
        let gistView = GistView(frame: .zero)
        retainedGistView = gistView
        let controller = GistModalViewController()
        controller.gistView = gistView
        controller.setup(position: .center, fullScreen: fullScreen)
        return controller
    }
}
