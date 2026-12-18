@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import WebKit
import XCTest

class EngineWebNavigationPolicyTests: XCTestCase {
    private let renderer = URL(string: "https://renderer.gist.build/3.0/index.html")
    private let localRenderer = URL(string: "http://app.local.gist.build:8080/web/index.html")

    private func allows(_ url: String?, inMainFrame: Bool = true, renderer: URL? = nil) -> Bool {
        EngineWeb.allowsNavigation(
            to: url.flatMap { URL(string: $0) },
            inMainFrame: inMainFrame,
            rendererURL: renderer ?? self.renderer
        )
    }

    func test_allowsNavigation_givenRendererUrl_expectAllowed() {
        XCTAssertTrue(allows("https://renderer.gist.build/3.0/index.html"))
        XCTAssertTrue(allows("https://renderer.gist.build/3.0/index.html#/step-2"))
        XCTAssertTrue(allows("HTTPS://Renderer.Gist.Build:443/3.0/index.html"))
    }

    func test_allowsNavigation_givenLocalRenderer_expectAllowed() {
        XCTAssertTrue(allows("http://app.local.gist.build:8080/web/index.html", renderer: localRenderer))
        XCTAssertFalse(allows("http://app.local.gist.build:9090/web/index.html", renderer: localRenderer))
    }

    func test_allowsNavigation_givenRendererRedirectTarget_expectAllowed() {
        XCTAssertTrue(allows("https://code.gist.build/renderer/0.9.4/index.html"))
        XCTAssertTrue(allows("https://code.gist.build/renderer/0.9.4/index.html", renderer: localRenderer))
    }

    func test_allowsNavigation_givenOtherMainFrameUrl_expectBlocked() {
        XCTAssertFalse(allows("https://example.com/"))
        XCTAssertFalse(allows("https://example.com/https://renderer.gist.build/3.0/index.html"))
        XCTAssertFalse(allows("https://renderer.gist.build.example.com/3.0/index.html"))
        XCTAssertFalse(allows("https://code.gist.build.example.com/renderer/0.9.4/index.html"))
        XCTAssertFalse(allows("https://code.gist.build@example.com/"))
        XCTAssertFalse(allows("https://other.gist.build/"))
    }

    func test_allowsNavigation_givenRendererHostOnOtherSchemeOrPort_expectBlocked() {
        XCTAssertFalse(allows("http://renderer.gist.build/3.0/index.html"))
        XCTAssertFalse(allows("https://renderer.gist.build:8443/3.0/index.html"))
        XCTAssertFalse(allows("http://code.gist.build/renderer/0.9.4/index.html"))
    }

    func test_allowsNavigation_givenNonWebMainFrameUrl_expectBlocked() {
        XCTAssertFalse(allows("about:blank"))
        XCTAssertFalse(allows("data:text/html,hello"))
        XCTAssertFalse(allows("file:///etc/hosts"))
        XCTAssertFalse(allows("tel:+15555550100"))
        XCTAssertFalse(allows(nil))
    }

    func test_allowsNavigation_givenNoRendererUrl_expectOnlyRedirectTargetAllowed() {
        let url = URL(string: "https://code.gist.build/renderer/0.9.4/index.html")
        XCTAssertTrue(EngineWeb.allowsNavigation(to: url, inMainFrame: true, rendererURL: nil))
        XCTAssertFalse(EngineWeb.allowsNavigation(to: URL(string: "https://example.com/"), inMainFrame: true, rendererURL: nil))
    }

    func test_allowsNavigation_givenSubframe_expectAnyUrlAllowed() {
        XCTAssertTrue(allows("https://example.com/", inMainFrame: false))
        XCTAssertTrue(allows("about:blank", inMainFrame: false))
        XCTAssertTrue(allows(nil, inMainFrame: false))
    }
}

/// Drives the real `WKNavigationDelegate` method, so the wiring (the frame lookup, the decision
/// handler) is covered and not only the predicate above.
class EngineWebNavigationDelegateTests: IntegrationTest {
    private final class FakeFrame: WKFrameInfo {
        private let main: Bool
        init(isMainFrame: Bool) {
            self.main = isMainFrame
            super.init()
        }

        override var isMainFrame: Bool { main }
    }

    private final class FakeNavigationAction: WKNavigationAction {
        private let urlRequest: URLRequest
        private let frame: WKFrameInfo?
        init(url: String, targetFrame: WKFrameInfo?) {
            self.urlRequest = URLRequest(url: URL(string: url)!)
            self.frame = targetFrame
            super.init()
        }

        override var request: URLRequest { urlRequest }
        override var targetFrame: WKFrameInfo? { frame }
    }

    private var engine: EngineWeb!

    override func tearDown() {
        engine?.cleanEngineWeb()
        engine = nil
        super.tearDown()
    }

    // `EngineWeb` builds a `WKWebView`, so it has to be created on the main actor.
    @MainActor
    private func makeEngine() {
        guard engine == nil else { return }
        let message = Message.random
        engine = EngineWeb(
            configuration: EngineWebConfiguration(
                siteId: .random,
                dataCenter: .random,
                instanceId: message.instanceId,
                endpoint: .random,
                messageId: message.messageId,
                properties: nil
            ),
            state: InAppMessageState(),
            message: message
        )
    }

    @MainActor
    private func decision(for url: String, targetFrame: WKFrameInfo?) -> WKNavigationActionPolicy? {
        makeEngine()
        var result: WKNavigationActionPolicy?
        engine.webView(
            engine.webView,
            decidePolicyFor: FakeNavigationAction(url: url, targetFrame: targetFrame)
        ) { result = $0 }
        return result
    }

    @MainActor
    func test_decidePolicyFor_givenMainFrameLinkToOtherSite_expectCancelled() {
        XCTAssertEqual(decision(for: "https://example.com/", targetFrame: FakeFrame(isMainFrame: true)), .cancel)
    }

    @MainActor
    func test_decidePolicyFor_givenNewWindowToOtherSite_expectCancelled() {
        XCTAssertEqual(decision(for: "https://example.com/", targetFrame: nil), .cancel)
    }

    @MainActor
    func test_decidePolicyFor_givenRendererLoad_expectAllowed() {
        XCTAssertEqual(decision(for: "https://renderer.gist.build/3.0/index.html", targetFrame: FakeFrame(isMainFrame: true)), .allow)
        XCTAssertEqual(decision(for: "https://code.gist.build/renderer/0.9.4/index.html", targetFrame: FakeFrame(isMainFrame: true)), .allow)
    }

    @MainActor
    func test_decidePolicyFor_givenSubframeLoad_expectAllowed() {
        XCTAssertEqual(decision(for: "https://example.com/", targetFrame: FakeFrame(isMainFrame: false)), .allow)
    }
}
