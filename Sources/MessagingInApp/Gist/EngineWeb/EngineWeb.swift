import CioInternalCommon
import Foundation
import UIKit
import WebKit

public protocol EngineWebDelegate: AnyObject {
    func bootstrapped()
    func tap(name: String, action: String, system: Bool)
    func routeChanged(newRoute: String)
    func routeError(route: String)
    func routeLoaded(route: String)
    func sizeChanged(width: CGFloat, height: CGFloat)
    func error()
    /// Called when a message fails to load or render, with the reason it failed.
    func error(_ error: InAppMessageError)
}

public extension EngineWebDelegate {
    /// Defaulted so conformers written against the reason-less callback keep compiling.
    func error(_ error: InAppMessageError) {
        self.error()
    }
}

protocol EngineWebInstance: AutoMockable {
    var delegate: EngineWebDelegate? { get set }
    var view: UIView { get }
    func cleanEngineWeb()
    func updateColorScheme(_ scheme: String)
}

public class EngineWeb: NSObject, EngineWebInstance {
    private let logger: Logger = DIGraphShared.shared.logger
    private let currentMessage: Message
    private var _currentRoute = ""
    private var _timeoutTimer: Timer?
    private var _elapsedTimer = ElapsedTimer()

    /// How long the engine gets to report `bootstrapped` before the message is treated as failed.
    static let bootstrapTimeoutSeconds: TimeInterval = 5.0

    public weak var delegate: EngineWebDelegate? {
        didSet {
            // `loadMessage()` runs from `init`, before the delegate exists, so a failure raised
            // there has nobody to report to yet. Deliver it as soon as one is attached.
            guard delegate != nil, let failure = pendingFailure else { return }
            pendingFailure = nil
            delegate?.error(failure)
        }
    }

    /// A failure raised before a delegate was attached, held until one is.
    private var pendingFailure: InAppMessageError?

    /// Set once the first failure is accepted. An engine instance renders one message, so it fails
    /// at most once.
    private var hasReportedFailure = false
    var webView = WKWebView()

    public var view: UIView {
        webView
    }

    private var currentConfiguration: EngineWebConfiguration
    private let colorSchemeMode: ColorScheme
    private let rendererURL: URL?

    public private(set) var currentRoute: String {
        get { _currentRoute }
        set { _currentRoute = newValue }
    }

    /// Initializes the EngineWeb instance with the given configuration, state, and message.
    init(configuration: EngineWebConfiguration, state: InAppMessageState, message: Message) {
        self.currentMessage = message
        self.currentConfiguration = configuration
        self.colorSchemeMode = state.colorScheme
        self.rendererURL = URL(string: state.environment.networkSettings.renderer)

        super.init()

        setupWebView()
        injectJavaScriptListener()
        loadMessage(with: state)
    }

    /// Sets up the properties and appearance of the WKWebView.
    private func setupWebView() {
        _elapsedTimer.start(title: "Engine render for message: \(currentConfiguration.messageId)")

        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never
    }

    /// Injects a JavaScript listener to handle messages from the web content.
    private func injectJavaScriptListener() {
        let js = """
        window.addEventListener('message', function(event) {
            webkit.messageHandlers.gist.postMessage(event.data);
        });
        """
        let messageHandlerScript = WKUserScript(source: js, injectionTime: .atDocumentEnd, forMainFrameOnly: false)

        webView.configuration.userContentController.add(self, name: "gist")
        webView.configuration.userContentController.addUserScript(messageHandlerScript)
    }

    private func loadMessage(with state: InAppMessageState) {
        let messageUrl = "\(state.environment.networkSettings.renderer)/index.html"
        logger.logWithModuleTag("Rendering message with URL: \(messageUrl)", level: .debug)

        if let url = URL(string: messageUrl) {
            _timeoutTimer?.invalidate()
            _timeoutTimer = Timer.scheduledTimer(timeInterval: Self.bootstrapTimeoutSeconds, target: self, selector: #selector(forcedTimeout), userInfo: nil, repeats: false)
            webView.load(URLRequest(url: url))
        } else {
            reportFailure(InAppMessageError(reason: .internalError, detail: "Invalid renderer URL: \(messageUrl)"))
        }
    }

    public func updateColorScheme(_ scheme: String) {
        applyInterfaceStyle(scheme)

        do {
            let jsonData = try JSONEncoder().encode(["action": "updateColorScheme", "colorScheme": scheme])
            guard let jsonString = String(data: jsonData, encoding: .utf8) else { return }
            let js = "window.postMessage(\(jsonString), '*');"
            webView.evaluateJavaScript(js, completionHandler: nil)
        } catch {
            logger.logWithModuleTag("Failed to encode color scheme update: \(error)", level: .error)
        }
    }

    private func applyInterfaceStyle(_ scheme: String) {
        switch scheme {
        case "dark":
            webView.overrideUserInterfaceStyle = .dark
        case "light":
            webView.overrideUserInterfaceStyle = .light
        default:
            webView.overrideUserInterfaceStyle = .unspecified
        }
    }

    public func cleanEngineWeb() {
        _timeoutTimer?.invalidate()
        _timeoutTimer = nil
        webView.removeFromSuperview()
        webView.configuration.userContentController.removeAllUserScripts()
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "gist")
    }

    /// Single exit for every failure in this class: classify, log, then tell the delegate.
    ///
    /// `MessageManager` owns the resulting `messageLoadingFailed` dispatch — see `forcedTimeout`.
    /// A failure raised before the delegate is attached is held and delivered on assignment, so no
    /// path here reports into the void.
    ///
    /// The first failure wins and every later one is dropped. WebKit can deliver more than one
    /// failure callback for a single load, and the bootstrap timer is still armed when a failure
    /// arrives — the dispatch it triggers is asynchronous, so without latching, a host could be told
    /// `.network` and then `.timeout` about the same message. That is deterministic for inline
    /// messages, whose dismissal never reaches `cleanEngineWeb()`.
    private func reportFailure(_ error: InAppMessageError) {
        guard !hasReportedFailure else { return }
        hasReportedFailure = true

        // The timer retains self through its target, so leaving it armed also keeps this instance
        // alive for the rest of the timeout after the message has already failed.
        _timeoutTimer?.invalidate()
        _timeoutTimer = nil

        logger.logWithModuleTag(
            "Message \(currentMessage.describeForLogs) failed: \(error.describeForLogs)",
            level: .error
        )
        guard let delegate = delegate else {
            pendingFailure = error
            return
        }
        delegate.error(error)
    }

    @objc
    func forcedTimeout() {
        // Report through the delegate only. `MessageManager` turns this into a single
        // `messageLoadingFailed` dispatch, the same as every other failure site in this class.
        // Dispatching here as well delivered the host's error callback twice for a timeout.
        reportFailure(InAppMessageError(reason: .timeout, detail: "Engine did not bootstrap within \(Int(Self.bootstrapTimeoutSeconds))s"))
    }
}

// swiftlint:disable cyclomatic_complexity
extension EngineWeb: WKScriptMessageHandler {
    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let dict = message.body as? [String: AnyObject],
              let eventProperties = dict["gist"] as? [String: AnyObject],
              let method = eventProperties["method"] as? String,
              let engineEventMethod = EngineEvent(rawValue: method)
        else {
            return
        }

        handleEngineEvent(engineEventMethod, eventProperties: eventProperties)
    }

    private func handleEngineEvent(_ engineEventMethod: EngineEvent, eventProperties: [String: AnyObject]) {
        switch engineEventMethod {
        case .bootstrapped:
            _timeoutTimer?.invalidate()
            _timeoutTimer = nil
            delegate?.bootstrapped()
        case .routeLoaded:
            _elapsedTimer.end()
            if let route = EngineEventHandler.getRouteLoadedProperties(properties: eventProperties) {
                delegate?.routeLoaded(route: route)
            }
        case .routeChanged:
            if let route = EngineEventHandler.getRouteChangedProperties(properties: eventProperties) {
                _elapsedTimer.start(title: "Engine render for message: \(route)")
                delegate?.routeChanged(newRoute: route)
            }
        case .routeError:
            if let route = EngineEventHandler.getRouteErrorProperties(properties: eventProperties) {
                delegate?.routeError(route: route)
            }
        case .sizeChanged:
            if let size = EngineEventHandler.getSizeProperties(properties: eventProperties) {
                delegate?.sizeChanged(width: size.width, height: size.height)
            }
        case .tap:
            if let tapProperties = EngineEventHandler.getTapProperties(properties: eventProperties) {
                delegate?.tap(name: tapProperties.name, action: tapProperties.action, system: tapProperties.system)
            }
        case .error:
            reportFailure(InAppMessageError(
                reason: .renderFailed,
                detail: EngineEventHandler.getErrorProperties(properties: eventProperties)
            ))
        }
    }
}

// swiftlint:enable cyclomatic_complexity
extension EngineWeb {
    /// The scheme, host and port a main-frame navigation has to match to be allowed.
    struct NavigationOrigin: Hashable {
        let scheme: String
        let host: String
        let port: Int

        init?(_ url: URL?) {
            guard let url = url, let scheme = url.scheme?.lowercased(), let host = url.host?.lowercased() else {
                return nil
            }
            self.scheme = scheme
            self.host = host
            switch scheme {
            case "https": self.port = url.port ?? 443
            case "http": self.port = url.port ?? 80
            default: self.port = url.port ?? -1
            }
        }
    }

    /// The renderer URL answers with a redirect to this host, so the main frame legitimately lands here
    /// on every load. The Android SDK allows the same host.
    private static let rendererRedirectOrigin = NavigationOrigin(URL(string: "https://code.gist.build"))

    /// Whether the message view may navigate to `url`.
    ///
    /// Only the main frame is restricted, which is what the Android SDK does: without this a link or
    /// script in a message could replace the message with any page, and that page would still have the
    /// `gist` message handler attached. Subframes (the message content the renderer embeds) are left alone.
    static func allowsNavigation(to url: URL?, inMainFrame: Bool, rendererURL: URL?) -> Bool {
        guard inMainFrame else { return true }
        guard let origin = NavigationOrigin(url) else { return false }
        return origin == NavigationOrigin(rendererURL) || origin == rendererRedirectOrigin
    }
}

extension EngineWeb: WKNavigationDelegate {
    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        // A nil target frame is a new window (`target="_blank"`, `window.open`), which has no
        // frame to leave alone, so it is held to the main-frame rule.
        let inMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
        let url = navigationAction.request.url

        if Self.allowsNavigation(to: url, inMainFrame: inMainFrame, rendererURL: rendererURL) {
            decisionHandler(.allow)
        } else {
            logger.logWithModuleTag("Blocked navigation of message \(currentMessage.describeForLogs) to \(url?.host ?? "an unknown host")", level: .info)
            decisionHandler(.cancel)
        }
    }

    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let resolvedScheme = colorSchemeMode.resolve(with: webView.traitCollection)
        applyInterfaceStyle(resolvedScheme)
        currentConfiguration = EngineWebConfiguration(
            siteId: currentConfiguration.siteId,
            key: currentConfiguration.key,
            dataCenter: currentConfiguration.dataCenter,
            instanceId: currentConfiguration.instanceId,
            endpoint: currentConfiguration.endpoint,
            messageId: currentConfiguration.messageId,
            properties: currentConfiguration.properties,
            colorScheme: resolvedScheme
        )
        injectConfiguration(currentConfiguration)
    }

    private func injectConfiguration(_ configuration: EngineWebConfiguration) {
        do {
            let jsonData = try JSONEncoder().encode(["options": configuration])
            guard let jsonString = String(data: jsonData, encoding: .utf8) else {
                throw NSError(domain: "EngineWeb", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create JSON string"])
            }

            let js = "window.postMessage(\(jsonString), '*');"

            webView.evaluateJavaScript(js) { [weak self] _, error in
                if let error = error {
                    self?.reportFailure(InAppMessageError(
                        reason: .internalError,
                        detail: "Configuration injection failed: \(error.localizedDescription)"
                    ))
                } else {
                    self?.logger.logWithModuleTag("Configuration injected successfully", level: .info)
                }
            }
        } catch {
            reportFailure(InAppMessageError(
                reason: .internalError,
                detail: "Failed to encode configuration: \(error.localizedDescription)"
            ))
        }
    }

    public func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        reportFailure(InAppMessageError(reason: .webViewCrashed, detail: "WebView content process terminated"))
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        reportFailure(InAppMessageError(networkError: error))
    }

    public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        reportFailure(InAppMessageError(networkError: error))
    }
}
