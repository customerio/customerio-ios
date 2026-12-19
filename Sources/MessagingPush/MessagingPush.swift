@_spi(Internal) import CioInternalCommon
import Foundation

#if canImport(UserNotifications)
import UserNotifications
#endif

/// Swift code goes into this module that are common to *all* of the Messaging Push modules (APN, FCM, etc).
/// So, performing an HTTP request to the API with a device token goes here.
public class MessagingPush: ModuleTopLevelObject<MessagingPushInstance>, MessagingPushInstance {
    @_spi(Internal) public static var appDelegateIntegratedExplicitly: Bool = false

    @Atomic public private(set) static var shared = MessagingPush()
    @Atomic public private(set) static var moduleConfig: MessagingPushConfigOptions =
        MessagingPushConfigBuilder().build()

    /// The background push receipt sender, once created. See ``backgroundPushReceiptSenderCreatingIfNeeded()``.
    static let backgroundPushReceiptSender = Synchronized<BackgroundPushReceiptSender?>(nil)

    private static let moduleName = "MessagingPush"

    /// Retains the detached task that flushes pending push delivery metrics on startup so it can be awaited or
    /// cancelled. Without a handle the flush is un-awaitable: a flush scheduled by one unit test can outlive that
    /// test and land on the next test's freshly-overridden DI mocks, forwarding a stray metric. Test teardown
    /// drains this via ``awaitPendingMetricsFlushForTests()`` so a flush can never outlive its test.
    private(set) static var pendingMetricsFlushTask: Task<Void, Never>?

    var globalDataStore: GlobalDataStore

    /// Holds a strong reference to the installed CioNotificationCenterDelegate. UNUserNotificationCenter only holds a weak reference.
    /// AnyObject avoids a stored-property availability conflict (CioNotificationCenterDelegate is unavailable in app extensions).
    @Atomic var notificationCenterDelegate: AnyObject?

    /// Guards against swizzling the delegate setter more than once; swizzling twice would undo the first swap.
    static var delegateSetterSwizzled = false

    /// Increments whenever an intercepted assignment explicitly clears the delegate. The first-install path
    /// snapshots this under ``installLock`` before reading the notification-center delegate outside the lock.
    /// A later non-nil assignment is additive and must not erase the captured pre-existing delegate, while a
    /// later nil assignment is authoritative and must prevent that captured delegate from being resurrected.
    static var notificationDelegateClearGeneration: UInt64 = 0

    /// Serializes the install path, which is a check-then-act: reuse the installed proxy or create the one
    /// proxy. `@Atomic` cannot express that atomically, and two concurrent installs would create two proxies,
    /// only one of which the notification center would keep.
    ///
    /// A lock rather than an actor because the delegate setter this runs under is a synchronous Objective-C API
    /// that cannot `await`. The center-provider closure and logger resolution run before the lock. During the
    /// first install, a clear-generation check reconciles the center getter after unlocking because a previous
    /// getter or setter swizzler may execute app code and reenter installation. Center getters, setters, and
    /// logging all run outside this lock.
    static let installLock = NSLock()

    /// Marks the synchronous setter call used to install the proxy. If an earlier setter swizzler assigns a
    /// delegate reentrantly, that nested assignment is registered immediately but leaves proxy reassertion to
    /// the outermost call. This prevents recursive swizzler chains from repeatedly setting the proxy.
    static let proxyInstallationThreadKey = "io.customer.notification-center-delegate.installing-proxy"

    // singleton constructor
    private init() {
        self.globalDataStore = DIGraphShared.shared.globalDataStore
        super.init(moduleName: Self.moduleName)
    }

    #if DEBUG
    // Methods to set up the test environment.
    // In unit tests, any implementation of the interface works, while integration tests use the actual implementation.

    @discardableResult
    static func setUpSharedInstanceForUnitTest(
        implementation: MessagingPushInstance, diGraphShared: DIGraphShared,
        config: MessagingPushConfigOptions
    ) -> MessagingPushInstance {
        // initialize static properties before implementation creation, as they may be directly used by other classes
        moduleConfig = config
        shared.globalDataStore = diGraphShared.globalDataStore
        shared._implementation = implementation
        return implementation
    }

    @discardableResult
    static func setUpSharedInstanceForIntegrationTest(
        diGraphShared: DIGraphShared, config: MessagingPushConfigOptions
    ) -> MessagingPushInstance {
        moduleConfig = config
        let implementation = MessagingPushImplementation(
            diGraph: diGraphShared, moduleConfig: config
        )
        return setUpSharedInstanceForUnitTest(
            implementation: implementation, diGraphShared: diGraphShared, config: config
        )
    }

    static func resetTestEnvironment() {
        // A receipt drain still running would send through the next test's mocks.
        if let sender = backgroundPushReceiptSender.wrappedValue {
            let semaphore = DispatchSemaphore(value: 0)
            Task.detached { await sender.waitUntilIdle()
                semaphore.signal()
            }
            semaphore.wait()
        }
        backgroundPushReceiptSender.wrappedValue = nil
        wrapperBackgroundPushHandlerStorage.wrappedValue = nil
        wrapperBackgroundPushTimeout.wrappedValue = defaultWrapperBackgroundPushTimeout
        // Drain any in-flight startup flush before tearing down so a leaked detached task cannot resolve the
        // next test's freshly-overridden DataPipeline/store mocks and forward a stray metric.
        awaitPendingMetricsFlushForTests()
        moduleConfig = MessagingPushConfigBuilder().build()
        shared = MessagingPush()
    }

    /// Deterministically drains the pending push delivery metrics flush scheduled by ``initialize(withConfig:)``.
    /// The flush runs as a detached background task; teardown and tests call this to block until it finishes so a
    /// leaked flush can never outlive the test and contaminate the next test's DI overrides, and so tests can
    /// await the flush exactly instead of racing a `wait(for:timeout:)`. Bridges the async task to this
    /// synchronous reset path with a semaphore: the flush runs on a background executor, so blocking the calling
    /// thread cannot deadlock. Cancellation is not enough on its own — the flush body has no cancellation
    /// checkpoints, so an in-flight `forEach` must be awaited to completion.
    static func awaitPendingMetricsFlushForTests() {
        guard let task = pendingMetricsFlushTask else { return }
        let semaphore = DispatchSemaphore(value: 0)
        Task {
            await task.value
            semaphore.signal()
        }
        semaphore.wait()
        pendingMetricsFlushTask = nil
    }

    @available(iOSApplicationExtension, unavailable)
    static func resetNotificationCenterDelegate() {
        shared.notificationCenterDelegate = nil
        notificationDelegateClearGeneration = 0
    }
    #endif

    /**
     Initialize the shared `instance` of `MessagingPush`.
     Call this function when your app launches, before using `MessagingPush.shared`.
     */
    @discardableResult
    @available(iOSApplicationExtension, unavailable)
    public static func initialize(
        withConfig config: MessagingPushConfigOptions = MessagingPushConfigBuilder().build()
    ) -> MessagingPushInstance {
        shared.initializeModuleIfNotAlready {
            // set moduleConfig before creating implementation instance as dependencies inside instance may directly use moduleConfig from MessagingPush.
            Self.moduleConfig = config
            // Some part of the initialize is specific only to non-NSE targets.
            // Put those parts in this non-NSE initialize method.
            if config.autoTrackPushEvents {
                Self.installNotificationCenterDelegate(centerProvider: { UNUserNotificationCenter.current() })
            }
            DIGraphShared.shared.registerPendingPushDeliveryStore()
            Self.schedulePendingPushDeliveryMetricsFlush()
            Self.startBackgroundPushReceipts(config: config)
            Self.prepareForPushCarousels()

            return shared.getImplementation(config: config)
        }

        return shared
    }

    /// MessagingPush initializer for Notification Service Extension
    @available(iOS, unavailable)
    @available(visionOS, unavailable)
    @available(iOSApplicationExtension, introduced: 13.0)
    @available(visionOSApplicationExtension, introduced: 1.0)
    @discardableResult
    public static func initializeForExtension(withConfig config: MessagingPushConfigOptions)
        -> MessagingPushInstance {
        initializeExtensionModule(config: config)
    }

    /// Body of ``initializeForExtension(withConfig:)`` without its availability limits, so tests can call it.
    @discardableResult
    static func initializeExtensionModule(config: MessagingPushConfigOptions) -> MessagingPushInstance {
        // Secret keys must not ship in apps. `MessagingPushConfigBuilder` already logged the error.
        // Without an implementation, `didReceive` passes the notification through and sends nothing.
        guard !ApiKey.isSecret(config.cdpApiKey) else {
            return shared
        }

        shared.initializeModuleIfNotAlready {
            // set moduleConfig before creating implementation instance as dependencies inside instance may directly use moduleConfig from MessagingPush.
            Self.moduleConfig = config
            // set logLevel of shared logger only when module is initialized from NotificationServiceExtension.
            DIGraphShared.shared.logger.setLogLevel(config.logLevel)
            DIGraphShared.shared.registerPendingPushDeliveryStore()
            return shared.getImplementation(config: config)
        }

        return shared
    }

    private func getImplementation(config: MessagingPushConfigOptions) -> MessagingPushInstance {
        MessagingPushImplementation(diGraph: DIGraphShared.shared, moduleConfig: config)
    }

    /**
     Register a new device token with Customer.io, associated with the current active customer. If there
     is no active customer, this will fail to register the device
     */
    public func registerDeviceToken(_ deviceToken: String) {
        registerDeviceToken(deviceToken, tokenType: nil)
    }

    /// Registers a token the SDK fetched from Firebase, along with its type.
    /// `confirmsPushSetup` is false for a token that doesn't show push works, so the push setup status is kept.
    @_spi(Internal)
    public func registerDeviceToken(_ deviceToken: String, tokenType: DeviceTokenType?, confirmsPushSetup: Bool = true) {
        // Saved before the token is registered, so the token's device update carries it. DataPipeline drops a blank token.
        let isSetupStatusToSend = recordRegisteredToken(deviceToken, confirmsPushSetup: confirmsPushSetup)
        // Skip tokens already registered, as registerDeviceToken is already called on SDK initialization.
        guard !globalDataStore.isPushDeviceTokenStored(deviceToken, type: tokenType) else {
            // No device update follows, so a status to send goes on its own; a first ok waits for the next one
            if isSetupStatusToSend { postPushSetupStatusChanged() }
            return
        }

        // The implementation registers the token and updates the globalDataStore as well.
        if let implementation = implementation {
            // The typed call isn't on the public MessagingPushInstance protocol
            if let implementation = implementation as? MessagingPushImplementation {
                implementation.registerDeviceToken(deviceToken, tokenType: tokenType)
            } else {
                implementation.registerDeviceToken(deviceToken)
            }
        } else {
            // The implementation may be nil due to lifecycle issues in wrappers SDKs.
            globalDataStore.savePushDeviceToken(deviceToken, type: tokenType)
        }
    }

    /**
     Delete the currently registered device token
     */
    public func deleteDeviceToken() {
        implementation?.deleteDeviceToken()
    }

    /**
     Track a push metric
     */
    public func trackMetric(
        deliveryID: String,
        event: Metric,
        deviceToken: String
    ) {
        implementation?.trackMetric(deliveryID: deliveryID, event: event, deviceToken: deviceToken)
    }

    #if canImport(UserNotifications)
    /**
     - returns:
     `true` if Customer.io sent this push. The SDK then calls `contentHandler` exactly once, with the original
     content when it can't process the push (for example, when the SDK is not initialized).
     `false` if Customer.io did not send this push, whether or not the SDK is initialized. The SDK never calls
     `contentHandler` in that case, so your extension must deliver the push, for example
     `contentHandler(request.content)`.
     */
    @discardableResult
    public func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) -> Bool {
        guard let implementation = implementation else {
            // Without an implementation the SDK can't process the push. It still owns the handler for a push that
            // Customer.io sent, so the push shows unchanged. Any other push is left to the caller.
            guard UNNotificationWrapper(notificationRequest: request).isPushSentFromCio else {
                return false
            }
            contentHandler(request.content)
            return true
        }

        return implementation.didReceive(request, withContentHandler: contentHandler)
    }

    /**
     iOS telling the notification service to hurry up and stop modifying the push notifications.
     Stop all network requests and modifying and show the push for what it looks like now.
     */
    public func serviceExtensionTimeWillExpire() {
        implementation?.serviceExtensionTimeWillExpire()
    }
    #endif

    /// Dispatches a background flush of any pending push delivery metrics persisted by the NSE.
    /// Must be called after ``DIGraphShared/registerPendingPushDeliveryStore()`` so the store reflects
    /// the correct app group. Skipped entirely when ``DataPipelineTracking`` is unavailable — metrics
    /// are preserved in the store for a future launch where DataPipeline is present.
    private static func schedulePendingPushDeliveryMetricsFlush() {
        // Capture store and logger at call time so they are snapshotted to the correct registrations
        // before the task runs. Resolving these inside the Task body risks picking up a mutated DI
        // graph if initialize() is called concurrently with other DI graph setup.
        let store = DIGraphShared.shared.pendingPushDeliveryStore
        let logger = DIGraphShared.shared.logger
        // Retain the task handle so tests can await it deterministically and teardown can drain it, preventing a
        // leaked flush from outliving its test. Production behavior is otherwise unchanged: the live spawner
        // starts exactly this `Task.detached(priority: .utility)`; a test's spawner can also tell when it is done.
        pendingMetricsFlushTask = DIGraphShared.shared.taskSpawning.spawnDetached(priority: .utility) {
            // Unreadable is not empty: "nothing to flush" would report a backlog as cleared. No
            // later-launch promise either — an unresolvable app group gives the same result.
            guard case .rows(let pending) = store.read() else {
                logger.debug(
                    "Pending push delivery store: could not be read on MessagingPush startup; nothing was flushed and nothing was discarded"
                )
                return
            }
            guard !pending.isEmpty else {
                logger.debug(
                    "Pending push delivery store: nothing to flush on MessagingPush startup"
                )
                return
            }

            // DataPipelineTracking is resolved inside the Task intentionally. On Flutter and
            // React Native, MessagingPush.initialize() is called from the native AppDelegate
            // before the cross-platform runtime has started, so DataPipeline may not be
            // registered yet at call time. The scheduler delay gives the runtime time to
            // complete its own initialization before we check for DataPipeline's presence.
            guard let pipeline = DIGraphShared.shared.getOptional(DataPipelineTracking.self) else {
                logger.debug(
                    "Pending push delivery store: DataPipeline unavailable, skipping flush to preserve \(pending.count) metric(s)"
                )
                return
            }
            logger.debug(
                "Pending push delivery store: flushing \(pending.count) metric(s) on MessagingPush startup"
            )
            pending.forEach { metric in
                pipeline.trackDeliveryEvent(
                    token: metric.deviceToken,
                    event: metric.event.rawValue,
                    deliveryId: metric.deliveryId,
                    timestamp: metric.timestamp.string(format: .iso8601WithMilliseconds)
                )
            }
            let ids = Set(pending.map(\.id))
            if !store.removeAll(ids: ids) {
                logger.error(
                    "Pending push delivery store: failed to remove \(ids.count) flushed metric(s) (rows may re-send on next launch)"
                )
            }
            logger.debug(
                "Pending push delivery store: finished flush attempt for \(pending.count) metric(s) on MessagingPush startup"
            )
        }
    }
}

// Convenient way for other modules to access instance as well as being able to mock instance in tests.
public extension DIGraphShared {
    var messagingPushInstance: MessagingPushInstance {
        if let override: MessagingPushInstance = getOverriddenInstance() {
            return override
        }

        return MessagingPush.shared
    }
}

extension DIGraphShared {
    /// Re-registers ``PendingPushDeliveryStore`` using the push module config's `appGroupId` so rich push / NSE use the customer-configured app group (or bundle inference when `nil`).
    func registerPendingPushDeliveryStore() {
        registerPendingPushDeliveryStore(appGroupId: messagingPushConfigOptions.appGroupId)
    }

    #if canImport(UserNotifications)
    /// Production: new `RichPushHttpClient` per notification (isolated cancel). Tests: use DI overrides when set.
    func makeNSEScopedHttpClientAndDeliveryTracker() -> (HttpClient, RichPushDeliveryTracker) {
        let nseHttpClient: HttpClient
        if let overridden: HttpClient = getOverriddenInstance() {
            nseHttpClient = overridden
        } else {
            nseHttpClient = RichPushHttpClient(
                jsonAdapter: jsonAdapter,
                httpRequestRunner: httpRequestRunner,
                logger: logger,
                userAgentUtil: userAgentUtil
            )
        }

        let deliveryTracker: RichPushDeliveryTracker
        if let overridden: RichPushDeliveryTracker = getOverriddenInstance() {
            deliveryTracker = overridden
        } else {
            deliveryTracker = RichPushDeliveryTrackerImpl(
                httpClient: nseHttpClient, logger: logger
            )
        }

        return (nseHttpClient, deliveryTracker)
    }
    #endif
}
