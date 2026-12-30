import CioInternalCommon
import Foundation

class MessagingInAppImplementation: MessagingInAppInstance {
    // Synchronous storage for color scheme to avoid a race condition where
    // setColorScheme() dispatches to the async store but a message displays
    // before the store processes it. The store dispatch keeps state consistent
    // for subscribers; this static provides the immediate value for rendering.
    @Atomic static var currentColorScheme: ColorScheme = .auto

    /// Host-configured Visual Inbox accessibility labels, published for the inbox UI module (via the
    /// `VisualInboxProvider` SPI) the same way `currentColorScheme` is: the UI module has no access to
    /// this module's config instance, only to the shared DI graph. Read at render time rather than
    /// captured, so inbox UI constructed before `initialize(withConfig:)` still sees the host's labels.
    @Atomic static var currentNotificationInboxAccessibilityLabels = NotificationInboxAccessibilityLabels()

    // Store dispatches run in separate tasks and may arrive out of order. Each reads the latest choice.
    static let messageDisplayPaused = Synchronized(false)

    private let moduleConfig: MessagingInAppConfigOptions

    private let logger: Logger
    private let inAppMessageManager: InAppMessageManager
    private let gist: GistProvider
    private let threadUtil: ThreadUtil
    private let eventBusHandler: EventBusHandler
    private let notificationInbox: NotificationInbox
    private let dataPipeline: DataPipelineTracking?
    /// Keeps the notification permission the push primer skip rule reads up to date.
    private let pushPermissionMonitor: PushPermissionMonitor

    init(diGraph: DIGraphShared, moduleConfig: MessagingInAppConfigOptions) {
        self.moduleConfig = moduleConfig
        self.logger = diGraph.logger
        self.inAppMessageManager = diGraph.inAppMessageManager
        self.gist = diGraph.gistProvider
        self.threadUtil = diGraph.threadUtil
        self.eventBusHandler = diGraph.eventBusHandler
        self.notificationInbox = diGraph.notificationInbox
        // Set up by `CustomerIO.initialize`, which holds the key and region the SDK uses.
        self.dataPipeline = diGraph.getOptional(DataPipelineTracking.self)
        self.pushPermissionMonitor = PushPermissionMonitor(
            // Overridden in tests that start the whole module: `UNUserNotificationCenter` crashes without a host app.
            system: diGraph.getOptional(PushPermissionSystem.self) ?? DevicePushPermissionSystem(logger: diGraph.logger),
            inAppMessageManager: diGraph.inAppMessageManager,
            logger: diGraph.logger
        )

        Self.messageDisplayPaused.wrappedValue = moduleConfig.messageDisplayPaused
        Self.currentColorScheme = moduleConfig.colorScheme
        Self.currentNotificationInboxAccessibilityLabels = moduleConfig.notificationInboxAccessibilityLabels
        subscribeToInAppMessageState()
    }

    func startPushPermissionMonitor() {
        pushPermissionMonitor.start()
    }

    private func subscribeToInAppMessageState() {
        if dataPipeline == nil {
            logger.logWithModuleTag("CustomerIO isn't initialized yet, so in-app uses the US region and no public key. Initialize CustomerIO first.", level: .error)
        }
        // Only public `pk_` keys are sent to in-app APIs.
        let publicKey = dataPipeline.map(\.apiKey).flatMap { ApiKey.isPublic($0) ? $0 : nil }
        if moduleConfig.siteId.isEmpty, publicKey == nil {
            logger.logWithModuleTag("In-app messaging needs a site ID, or CustomerIO set up with a public (pk_) key.", level: .error)
        }

        inAppMessageManager.dispatch(action: .initialize(
            siteId: moduleConfig.siteId,
            dataCenter: (dataPipeline?.region ?? .US).rawValue,
            environment: GistEnvironment.production,
            colorScheme: moduleConfig.colorScheme,
            publicKey: publicKey
        )) {
            self.subscribeToEventBus()
        }
    }

    private func subscribeToEventBus() {
        // if identifier is already present, set the userToken again so in case if the customer was already identified and
        // module was added later on, we can notify gist about it.
        eventBusHandler.addObserver(ProfileIdentifiedEvent.self) { [weak self] event in
            guard let self else { return }
            self.logger.logWithModuleTag("registering profile \(event.identifier) for in-app", level: .debug)
            self.gist.setUserToken(event.identifier)
        }

        eventBusHandler.addObserver(AnonymousProfileIdentifiedEvent.self) { [weak self] event in
            guard let self else { return }
            self.logger.logWithModuleTag("registering anonymous profile \(event.identifier) for in-app", level: .debug)
            self.gist.setAnonymousId(event.identifier)
        }

        eventBusHandler.addObserver(ScreenViewedEvent.self) { [weak self] event in
            guard let self else { return }
            self.logger.logWithModuleTag("setting route for in-app to \(event.name)", level: .debug)
            self.gist.setCurrentRoute(event.name)
        }

        eventBusHandler.addObserver(ResetEvent.self) { [weak self] _ in
            guard let self else { return }
            self.logger.logWithModuleTag("removing profile for in-app", level: .debug)
            self.gist.resetState()
        }
    }

    var inbox: NotificationInbox {
        notificationInbox
    }

    func setEventListener(_ eventListener: InAppEventListener?) {
        gist.setEventListener(eventListener)
    }

    func setInboxEventListener(_ inboxEventListener: InboxEventListener?) {
        notificationInbox.setInboxEventListener(inboxEventListener)
    }

    // Dismiss in-app message
    func dismissMessage() {
        gist.dismissMessage()
    }

    func pauseMessageDisplay() {
        setMessageDisplayPaused(true)
    }

    func resumeMessageDisplay() {
        setMessageDisplayPaused(false)
    }

    private func setMessageDisplayPaused(_ paused: Bool) {
        guard Self.messageDisplayPaused.atomicSetAndFetch(paused) != paused else { return }
        inAppMessageManager.dispatch(action: .messageDisplayChanged)
    }

    func setColorScheme(_ colorScheme: ColorScheme) {
        Self.currentColorScheme = colorScheme
        inAppMessageManager.dispatch(action: .setColorScheme(colorScheme: colorScheme))
    }
}
