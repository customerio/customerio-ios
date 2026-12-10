@_spi(Internal) import CioInternalCommon
import Foundation

extension MessagingPush {
    /// The one receipt sender, created on first use. A host can handle a push before calling `initialize`,
    /// so that push's receipt is saved then and left for `initialize` to send or remove.
    @available(iOSApplicationExtension, unavailable)
    static func backgroundPushReceiptSenderCreatingIfNeeded() -> BackgroundPushReceiptSender {
        backgroundPushReceiptSender.mutating { existing in
            if let existing { return existing }
            let graph = DIGraphShared.shared
            let created = BackgroundPushReceiptSender(
                store: CioAppGroupPendingPushDeliveryStore(privateFileURL: BackgroundPushReceiptSender.defaultFileURL(), logger: graph.logger),
                httpClient: graph.backgroundDeliveryHttpClient,
                taskRunner: backgroundPushReceiptTaskRunner(graph: graph),
                logger: graph.logger,
                taskSpawner: graph.taskSpawning
            )
            existing = created
            return created
        }
    }

    /// The runner that asks UIKit for background time while receipts send, unless a test overrides it.
    @available(iOSApplicationExtension, unavailable)
    static func backgroundPushReceiptTaskRunner(graph: DIGraphShared) -> BackgroundTaskRunner {
        // Bound first: with `??` inline, Swift infers the lookup's type as the concrete UIKit runner,
        // so an override registered for the protocol would never be found.
        let overridden: BackgroundTaskRunner? = graph.getOverriddenInstance()
        return overridden ?? UIKitBackgroundTaskRunner(name: "io.customer.background-push-receipt")
    }

    /// Starts sending saved receipts, or removes them when `autoTrackPushEvents` is off.
    @available(iOSApplicationExtension, unavailable)
    static func startBackgroundPushReceipts(config: MessagingPushConfigOptions) {
        let receiptSender = backgroundPushReceiptSenderCreatingIfNeeded()
        receiptSender.observeContextReadiness(DIGraphShared.shared.eventBusHandler)
        receiptSender.start(autoTrackPushEvents: config.autoTrackPushEvents)
    }
}
