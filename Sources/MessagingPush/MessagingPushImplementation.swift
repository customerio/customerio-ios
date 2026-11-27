@_spi(Internal) import CioInternalCommon
import Foundation
#if canImport(UserNotifications)
import UserNotifications
#endif

class MessagingPushImplementation: MessagingPushInstance {
    let pushLogger: PushNotificationLogger
    private let moduleConfig: MessagingPushConfigOptions
    private let logger: Logger
    private let jsonAdapter: JsonAdapter
    private let eventBusHandler: EventBusHandler
    private let taskSpawner: TaskSpawning

    private let nseCoordinatorsLock = NSLock()
    private var activeNSECoordinators: [NSEPushCoordinator] = []

    init(diGraph: DIGraphShared, moduleConfig: MessagingPushConfigOptions) {
        self.moduleConfig = moduleConfig
        self.logger = diGraph.logger
        self.jsonAdapter = diGraph.jsonAdapter
        self.eventBusHandler = diGraph.eventBusHandler
        self.pushLogger = diGraph.pushNotificationLogger
        self.taskSpawner = diGraph.taskSpawning
    }

    func deleteDeviceToken() {
        CustomerIO.shared.deleteDeviceToken()
        // Live Activities clears its device token on this event
        eventBusHandler.postEvent(DeleteDeviceTokenEvent())
    }

    func registerDeviceToken(_ deviceToken: String) {
        registerDeviceToken(deviceToken, tokenType: nil)
    }

    func registerDeviceToken(_ deviceToken: String, tokenType: DeviceTokenType?) {
        eventBusHandler.postEvent(RegisterDeviceTokenEvent(token: deviceToken, tokenType: tokenType))
    }

    func trackMetric(deliveryID: String, event: Metric, deviceToken: String) {
        eventBusHandler.postEvent(TrackMetricEvent(deliveryID: deliveryID, event: event.rawValue, deviceToken: deviceToken))
    }

    func trackCarouselCardOpened(deliveryID: String, deviceToken: String, cardId: String) {
        eventBusHandler.postEvent(TrackMetricEvent(
            deliveryID: deliveryID,
            event: Metric.opened.rawValue,
            deviceToken: deviceToken,
            params: ["actionName": cardId]
        ))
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
    func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) -> Bool {
        let push = UNNotificationWrapper(notificationRequest: request)
        pushLogger.logReceivedPushMessage(notification: push)

        guard push.cioDelivery != nil else {
            pushLogger.logReceivedNonCioPushMessage()
            return false
        }

        pushLogger.logReceivedCioPushMessage()

        let autoTrackDelivery = moduleConfig.autoTrackPushEvents

        // Build a dedicated HttpClient + tracker + rich-push handler per notification so `cancel()` / `stopAll()`
        // only affect this coordinator (not concurrent NSE work). Resolve DI here so wrapper SDKs can override first.
        let (nseHttpClient, deliveryTracker) = DIGraphShared.shared.makeNSEScopedHttpClientAndDeliveryTracker()
        let coordinator = NSEPushCoordinator(
            deliveryTracker: RichPushNSEDeliveryTracking(
                tracker: deliveryTracker,
                pushLogger: pushLogger
            ),
            pushLogger: pushLogger,
            logger: logger,
            richPushHandler: NSEPushRichPushRequestHandler(httpClient: nseHttpClient),
            httpClient: nseHttpClient,
            pendingPushDeliveryStore: DIGraphShared.shared.pendingPushDeliveryStore
        )
        addNSECoordinator(coordinator)
        coordinator.prepareNotification(request: request, withContentHandler: contentHandler)
        // Detached so concurrent `didReceive` calls are not serialized on the caller's executor (e.g. MainActor in XCTest),
        // which would otherwise prevent a second notification from starting delivery tracking while the first waits on HTTP.
        taskSpawner.spawnDetached(priority: .userInitiated) { [weak self] in
            await coordinator.handle(
                request: request,
                withContentHandler: contentHandler,
                autoTrackDelivery: autoTrackDelivery
            )
            self?.removeNSECoordinator(coordinator)
        }
        return true
    }

    /**
     iOS telling the notification service to hurry up and stop modifying the push notifications.
     */
    func serviceExtensionTimeWillExpire() {
        logger.info("notification service time will expire. Stopping all notification requests early.")
        let coordinators = takeAllNSECoordinatorsForExpiry()
        for coordinator in coordinators {
            coordinator.cancel()
        }
    }

    private func addNSECoordinator(_ coordinator: NSEPushCoordinator) {
        nseCoordinatorsLock.lock()
        defer { nseCoordinatorsLock.unlock() }
        activeNSECoordinators.append(coordinator)
    }

    private func removeNSECoordinator(_ coordinator: NSEPushCoordinator) {
        nseCoordinatorsLock.lock()
        defer { nseCoordinatorsLock.unlock() }
        activeNSECoordinators.removeAll { ObjectIdentifier($0) == ObjectIdentifier(coordinator) }
    }

    /// Clears the list before `cancel()` so completed tasks do not call `removeNSECoordinator` for already-cancelled coordinators.
    private func takeAllNSECoordinatorsForExpiry() -> [NSEPushCoordinator] {
        nseCoordinatorsLock.lock()
        defer { nseCoordinatorsLock.unlock() }
        let copy = activeNSECoordinators
        activeNSECoordinators.removeAll()
        return copy
    }
    #endif
}
