import CioInternalCommon
import Foundation
import UIKit

/// Abstract base class that contains shared logic for both Modal and Inline message managers.
open class BaseMessageManager {
    // MARK: - Dependencies

    let logger: Logger
    let inAppMessageManager: InAppMessageManager
    let threadUtil: ThreadUtil
    let gist: GistProvider
    let engineWebProvider: EngineWebProvider
    let applicationStateProvider: ApplicationStateProvider

    // MARK: - Message & State

    let currentMessage: Message
    var currentRoute: String
    let isMessageEmbed: Bool

    @Atomic var isMessageLoaded: Bool = false
    var elapsedTimer = ElapsedTimer()
    var engine: EngineWebInstance!
    var gistView: GistView!
    var deeplinkUtil: DeepLinkUtil
    /// Runs the SDK's reserved `customerio://` actions. A property so tests can replace what it runs.
    var reservedActionRouter: ReservedActionRouter
    private var lastResolvedColorScheme: String?
    private var colorSchemeSubscriber: InAppMessageStoreSubscriber?

    // MARK: - Initializers

    /**
     Designated initializer where you inject all dependencies.
     Useful for testing (you can pass mock dependencies).
     */
    init(
        state: InAppMessageState,
        message: Message
    ) {
        self.currentMessage = message
        self.currentRoute = message.messageId
        self.isMessageEmbed = !(message.gistProperties.elementId?.isBlankOrEmpty() ?? true)

        let diGraph = DIGraphShared.shared
        self.inAppMessageManager = diGraph.inAppMessageManager
        self.threadUtil = diGraph.threadUtil
        self.gist = diGraph.gistProvider
        self.engineWebProvider = diGraph.engineWebProvider
        self.applicationStateProvider = diGraph.applicationStateProvider
        self.logger = diGraph.logger
        self.deeplinkUtil = diGraph.deepLinkUtil
        self.reservedActionRouter = Self.makeReservedActionRouter(diGraph: diGraph)

        // Create engine
        let resolvedColorScheme = MessagingInAppImplementation.currentColorScheme.resolve(with: UITraitCollection.current)
        let engineWebConfiguration = EngineWebConfiguration(
            siteId: state.siteId,
            key: state.publicKey,
            dataCenter: state.dataCenter,
            instanceId: message.instanceId,
            endpoint: state.environment.networkSettings.engineAPI,
            messageId: message.messageId,
            properties: message.properties.mapValues { AnyEncodable($0) },
            colorScheme: resolvedColorScheme
        )
        self.engine = engineWebProvider.getEngineWebInstance(
            configuration: engineWebConfiguration,
            state: state,
            message: message
        )
        engine.delegate = nil // Will assign below

        // Create GistView
        self.gistView = GistView(message: currentMessage, engineView: engine.view)
        self.lastResolvedColorScheme = resolvedColorScheme

        // Set delegate and subscribe
        engine.delegate = self

        // Subscribe to runtime colorScheme changes
        subscribeToColorSchemeChanges()

        // Handle system trait collection changes (dark mode toggle)
        gistView.onTraitCollectionChange = { [weak self] traitCollection in
            self?.handleTraitCollectionChange(traitCollection)
        }
    }

    private static func makeReservedActionRouter(diGraph: DIGraphShared) -> ReservedActionRouter {
        let inAppMessageManager = diGraph.inAppMessageManager
        return ReservedActionRouter(
            performer: ReservedActionPerformer(
                pushPermissionActions: PushPermissionActions(
                    system: DevicePushPermissionSystem(logger: diGraph.logger),
                    threadUtil: diGraph.threadUtil,
                    logger: diGraph.logger
                )
            ),
            logger: diGraph.logger,
            dismiss: { message in
                inAppMessageManager.dispatch(action: ReservedActionPolicy.dismissal(of: message))
            }
        )
    }

    private func subscribeToColorSchemeChanges() {
        colorSchemeSubscriber = {
            let subscriber = InAppMessageStoreSubscriber { [weak self] state in
                guard let self else { return }
                let resolved = state.colorScheme.resolve(with: UITraitCollection.current)
                if resolved != self.lastResolvedColorScheme {
                    self.lastResolvedColorScheme = resolved
                    self.threadUtil.runMain {
                        self.engine.updateColorScheme(resolved)
                    }
                }
            }
            self.inAppMessageManager.subscribe(keyPath: \.colorScheme, subscriber: subscriber)
            return subscriber
        }()
    }

    private func handleTraitCollectionChange(_ traitCollection: UITraitCollection) {
        let resolved = MessagingInAppImplementation.currentColorScheme.resolve(with: traitCollection)
        if resolved != lastResolvedColorScheme {
            lastResolvedColorScheme = resolved
            threadUtil.runMain { [weak self] in
                self?.engine.updateColorScheme(resolved)
            }
        }
    }

    deinit {
        if let subscriber = colorSchemeSubscriber {
            inAppMessageManager.unsubscribe(subscriber: subscriber)
        }
        removeEngineWebView()
    }

    // MARK: - Engine Cleanup

    open func removeEngineWebView() {
        guard engine.delegate != nil else { return }
        logger.logWithModuleTag("Cleaning EngineWebView from BaseMessageManager", level: .debug)
        engine.cleanEngineWeb()
        engine.delegate = nil
    }

    // MARK: - Helpers

    public func showNewMessage(url: URL) {
        logger.logWithModuleTag("Showing new message from action: \(url.absoluteString)", level: .info)
        var properties: [String: Any]?

        if let stringProps = url.queryParameters?["properties"],
           let decodedData = Data(base64Encoded: stringProps),
           let decodedString = String(data: decodedData, encoding: .utf8),
           let convertedProps = convertToDictionary(text: decodedString) {
            properties = convertedProps
        }

        if let messageId = url.queryParameters?["messageId"] {
            let message = Message(messageId: messageId, properties: properties)
            inAppMessageManager.dispatch(action: .loadMessage(message: message))
        }
    }

    public func convertToDictionary(text: String) -> [String: Any]? {
        if let data = text.data(using: .utf8) {
            do {
                return try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
            } catch {
                print(error.localizedDescription)
            }
        }
        return nil
    }
}

// MARK: - EngineWebDelegate Conformance

extension BaseMessageManager: EngineWebDelegate {
    public func bootstrapped() {
        logger.logWithModuleTag("Bourbon Engine bootstrapped", level: .debug)
        // If empty message ID, clean engine
        if currentMessage.messageId.isEmpty {
            engine.cleanEngineWeb()
        }
    }

    public func tap(name: String, action: String, system: Bool) {
        // A reserved action can carry profile values (an attribute value, event properties), so only its kind and
        // name are logged; the renderer also passes the link itself as `name`.
        if let reservedAction = ReservedAction(action: action) {
            logger.logWithModuleTag("Action triggered: reserved \(reservedAction.describeForLogs)", level: .info)
        } else {
            logger.logWithModuleTag("Action triggered: \(action) with name: \(name)", level: .info)
        }

        // Reserved `customerio://` actions run in the SDK, before any host-app deep link handling.
        if reservedActionRouter.route(action: action, message: currentMessage, recordTap: { recordTap(name: name, action: action) }) {
            return
        }

        recordTap(name: name, action: action)

        // Gist-based or other?
        guard let url = URL(string: action), url.scheme == "gist" else {
            // Non-gist actions (deep links, system actions, etc.)
            handleNonGistAction(action, system: system)
            return
        }

        // Switch on gist action
        switch url.host {
        case "close":
            handleGistCloseAction(action: action)
        case "loadPage":
            handleGistLoadPageAction(url: url, originalAction: action)
        case "showMessage":
            handleGistShowMessageAction(url: url)
        default:
            break
        }
    }

    /// Records a button tap: the engine tap event (click metric, listener callback) and the view delegate.
    private func recordTap(name: String, action: String) {
        // 1) Dispatch engine tap event
        inAppMessageManager.dispatch(
            action: .engineAction(
                action: .tap(
                    message: currentMessage,
                    route: currentRoute,
                    name: name,
                    action: action
                )
            )
        )
        // 2) Notify gistView
        gistView.delegate?.action(
            message: currentMessage,
            currentRoute: currentRoute,
            action: action,
            name: name
        )
    }

    private func handleGistCloseAction(action: String) {
        logger.logWithModuleTag("Dismissing from action: \(action)", level: .info)
        inAppMessageManager.dispatch(
            action: .dismissMessage(
                message: currentMessage,
                viaCloseAction: true
            )
        )
    }

    private func handleGistLoadPageAction(url: URL, originalAction: String) {
        // Encode '#' in url action string and creates encoded URL to handle fragments
        let encodedUrl = URL(string: originalAction.percentEncode(character: "#")) ?? url
        if let page = encodedUrl.queryParameters?["url"],
           let pageUrl = URL(string: page) {
            // `canOpenURL` returns false for schemes omitted from the host's
            // `LSApplicationQueriesSchemes`, even when the system can open them. Attempt the
            // configured action directly and use the completion result as the source of truth.
            let logger = logger
            let message = currentMessage.describeForLogs
            let scheme = pageUrl.scheme ?? "none"
            threadUtil.runMain {
                UIApplication.shared.open(pageUrl, options: [:]) { didOpen in
                    guard !didOpen else { return }
                    logger.logWithModuleTag(
                        "Unable to open in-app message page action. Message: \(message), scheme: \(scheme).",
                        level: .error
                    )
                }
            }
        }
    }

    private func handleGistShowMessageAction(url: URL) {
        if currentMessage.isEmbedded {
            showNewMessage(url: url)
        } else {
            inAppMessageManager.dispatch(
                action: .dismissMessage(
                    message: currentMessage,
                    shouldLog: false
                )
            )
            showNewMessage(url: url)
        }
    }

    private func handleNonGistAction(_ action: String, system: Bool) {
        if system {
            inAppMessageManager.dispatch(
                action: .dismissMessage(
                    message: currentMessage,
                    shouldLog: false
                )
            )
            if let url = URL(string: action) {
                deeplinkUtil.handleDeepLink(url)
            }
        }
    }

    public func routeChanged(newRoute: String) {
        logger.info("Message route changed to: \(newRoute)")
    }

    public func sizeChanged(width: CGFloat, height: CGFloat) {
        gistView.delegate?.sizeChanged(message: currentMessage, width: width, height: height)
        logger.logWithModuleTag("Message size changed Width: \(width) - Height: \(height)", level: .debug)
    }

    public func routeError(route: String) {
        // The renderer has not emitted `routeError` since the 3.0 bundle, so this path is
        // effectively unreachable today. Classified anyway so it behaves like the live sites if a
        // future renderer brings it back.
        let error = InAppMessageError(reason: .renderFailed, detail: "Failed to load route: \(route)")
        logger.logWithModuleTag(
            "Message \(currentMessage.describeForLogs) failed: \(error.describeForLogs)",
            level: .error
        )
        self.error(error)
    }

    public func error() {
        // Only reachable from a conformer that predates the classified callback. `EngineWeb` always
        // classifies, so treat an unlabelled failure as an SDK-side gap rather than inventing a cause.
        // Logged here because, unlike the classified sites, nothing upstream has logged this one.
        logger.logWithModuleTag("Error loading message with id: \(currentMessage.describeForLogs)", level: .error)
        error(InAppMessageError(reason: .internalError, detail: "Engine reported a failure with no reason"))
    }

    public func error(_ error: InAppMessageError) {
        inAppMessageManager.dispatch(
            action: .engineAction(
                action: .messageLoadingFailed(message: currentMessage, error: error)
            )
        )
    }

    public func routeLoaded(route: String) {
        logger.logWithModuleTag("Message loaded with route: \(route)", level: .info)
        currentRoute = route

        // Only mark the message as loaded once
        if route == currentMessage.messageId, !isMessageLoaded {
            isMessageLoaded = true
            if !PushPrimerSkipRule.shouldDisplay(currentMessage, logger: logger) {
                // The notification permission changed while the message loaded. Closed without a metric, so the
                // message stays queued and the queue checks it again on the next permission change.
                inAppMessageManager.dispatch(action: .dismissMessage(message: currentMessage, shouldLog: false, viaCloseAction: false))
            } else if isMessageEmbed {
                inAppMessageManager.dispatch(action: .displayMessage(message: currentMessage))
            } else {
                displayModalWhenActive()
            }
        }
    }

    /// A modal needs an active scene to show in, so it waits out a short interruption such as a system alert.
    /// In the background it is let go: the queue is fetched again on return and may no longer have it.
    private func displayModalWhenActive() {
        switch MainActor.assumeIsolated({ applicationStateProvider.applicationState }) {
        case .active:
            displayModal()
        case .background:
            cancelModal()
        default:
            let notificationCenter = NotificationCenter.default
            notificationCenter.addObserver(self, selector: #selector(displayModal), name: UIApplication.didBecomeActiveNotification, object: nil)
            notificationCenter.addObserver(self, selector: #selector(cancelModal), name: UIApplication.didEnterBackgroundNotification, object: nil)
        }
    }

    func stopWaitingForActiveApp() {
        let notificationCenter = NotificationCenter.default
        notificationCenter.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        notificationCenter.removeObserver(self, name: UIApplication.didEnterBackgroundNotification, object: nil)
    }

    @objc
    private func displayModal() {
        stopWaitingForActiveApp()
        inAppMessageManager.dispatch(action: .displayMessage(message: currentMessage))
    }

    @objc
    private func cancelModal() {
        stopWaitingForActiveApp()
        inAppMessageManager.dispatch(action: .cancelLoadingMessage(message: currentMessage))
    }
}
