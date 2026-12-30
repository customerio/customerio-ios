@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import Foundation
import SharedTests
import WebKit
import XCTest

class EngineWebConfigurationTests: UnitTest {
    private let engineWebMock = EngineWebInstanceMock()
    private var engineWebProvider: EngineWebProviderStub!

    override func setUp() {
        super.setUp()
        engineWebMock.underlyingView = UIView()
        engineWebProvider = EngineWebProviderStub(engineWebMock: engineWebMock)
        mockCollection.add(mock: engineWebMock)
        diGraphShared.override(value: engineWebProvider, forType: EngineWebProvider.self)
    }

    func test_messageManager_givenPublicKey_expectKeyPassedToEngine() {
        let state = InAppMessageState(siteId: "test-site", publicKey: "pk_us_abc", dataCenter: "US")

        _ = ModalMessageManager(state: state, message: Message(messageId: "test-message"))

        XCTAssertEqual(engineWebProvider.lastConfiguration?.key, "pk_us_abc")
        XCTAssertEqual(engineWebProvider.lastConfiguration?.siteId, "test-site")
    }

    func test_messageManager_givenSiteIdOnly_expectNoKey() {
        let state = InAppMessageState(siteId: "test-site", dataCenter: "US")

        _ = ModalMessageManager(state: state, message: Message(messageId: "test-message"))

        XCTAssertNil(engineWebProvider.lastConfiguration?.key)
        XCTAssertEqual(engineWebProvider.lastConfiguration?.siteId, "test-site")
    }

    func test_loadMessage_givenModal_expectCapabilityAndSettingSent() throws {
        let script = try loadScript(gist: #"{"fullScreen": true, "position": "center"}"#)

        XCTAssertTrue(script.contains(#""capabilities":["FullScreen"]"#), script)
        // The renderer accepts only a JSON true, not 1.
        XCTAssertTrue(script.contains(#""fullScreen":true"#), script)
    }

    func test_loadMessage_givenInline_expectNoCapabilitiesSent() throws {
        let script = try loadScript(gist: #"{"fullScreen": true, "elementId": "banner"}"#)

        XCTAssertFalse(script.contains("capabilities"), script)
    }

    func test_bottomInsetScript_expectInsetOrExplicitNull() {
        XCTAssertEqual(
            EngineWeb.bottomInsetScript(336),
            #"window.postMessage({"action": "updateSafeAreaInsets", "safeAreaInsets": {"bottom": 336.0}}, '*');"#
        )
        XCTAssertEqual(
            EngineWeb.bottomInsetScript(nil),
            #"window.postMessage({"action": "updateSafeAreaInsets", "safeAreaInsets": {"bottom": null}}, '*');"#
        )
    }

    func test_encode_givenNoKey_expectKeyOmitted() throws {
        let configuration = EngineWebConfiguration(
            siteId: "test-site",
            dataCenter: "US",
            instanceId: "instance",
            endpoint: "https://engine",
            messageId: "message",
            properties: nil
        )

        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(configuration)) as? [String: Any]

        XCTAssertEqual(json?["siteId"] as? String, "test-site")
        XCTAssertNil(json?["key"])
    }

    func test_encode_givenEmptySiteId_expectSiteIdOmitted() throws {
        let configuration = EngineWebConfiguration(
            siteId: "",
            key: "pk_us_abc",
            dataCenter: "US",
            instanceId: "instance",
            endpoint: "https://engine",
            messageId: "message",
            properties: nil
        )

        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(configuration)) as? [String: Any]

        XCTAssertNil(json?["siteId"])
        XCTAssertEqual(json?["key"] as? String, "pk_us_abc")
    }

    func test_messageManager_givenPublicKeyAndNoSiteId_expectNoSiteIdPassedToEngine() {
        let state = InAppMessageState(publicKey: "pk_us_abc", dataCenter: "US")

        _ = ModalMessageManager(state: state, message: Message(messageId: "test-message"))

        XCTAssertEqual(engineWebProvider.lastConfiguration?.key, "pk_us_abc")
        XCTAssertNil(engineWebProvider.lastConfiguration?.siteId)
    }

    func test_encode_givenKey_expectKeyEncoded() throws {
        let configuration = EngineWebConfiguration(
            siteId: "test-site",
            key: "pk_us_abc",
            dataCenter: "US",
            instanceId: "instance",
            endpoint: "https://engine",
            messageId: "message",
            properties: nil
        )

        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(configuration)) as? [String: Any]

        XCTAssertEqual(json?["key"] as? String, "pk_us_abc")
        XCTAssertEqual(json?["siteId"] as? String, "test-site")
    }

    /// What the engine posts to the renderer once its page has loaded.
    private func loadScript(gist: String) throws -> String {
        let gist = try JSONSerialization.jsonObject(with: Data(gist.utf8))
        let message = Message(messageId: "message", properties: ["gist": gist])
        _ = ModalMessageManager(state: InAppMessageState(siteId: "test-site", dataCenter: "US"), message: message)
        let configuration = try XCTUnwrap(engineWebProvider.lastConfiguration)

        let engine = EngineWeb(configuration: configuration, state: InAppMessageState(), message: message)
        engine.cleanEngineWeb()
        let webView = ScriptRecordingWebView()
        engine.webView = webView
        engine.webView(webView, didFinish: nil)

        return try XCTUnwrap(webView.scripts.first)
    }
}

private class ScriptRecordingWebView: WKWebView {
    private(set) var scripts: [String] = []

    override func evaluateJavaScript(_ javaScriptString: String, completionHandler: (@MainActor @Sendable (Any?, Error?) -> Void)? = nil) {
        scripts.append(javaScriptString)
    }
}
