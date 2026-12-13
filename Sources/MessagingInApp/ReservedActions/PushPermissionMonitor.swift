import CioInternalCommon
import Foundation
import UIKit

/// Keeps `PushPermissionCache` current for the push primer skip rule.
///
/// Reads the permission at start and each time the app becomes active, which covers answering the system prompt
/// and coming back from the Settings app. When the permission changes, the queued messages are checked again, so a
/// primer or win-back held back under the old permission can show.
final class PushPermissionMonitor {
    private let system: PushPermissionSystem
    private let inAppMessageManager: InAppMessageManager
    private let logger: Logger
    private let notificationCenter: NotificationCenter
    private var observer: NSObjectProtocol?

    init(
        system: PushPermissionSystem,
        inAppMessageManager: InAppMessageManager,
        logger: Logger,
        notificationCenter: NotificationCenter = .default
    ) {
        self.system = system
        self.inAppMessageManager = inAppMessageManager
        self.logger = logger
        self.notificationCenter = notificationCenter
    }

    deinit {
        if let observer {
            notificationCenter.removeObserver(observer)
        }
    }

    func start() {
        guard observer == nil else { return }
        refresh()
        observer = notificationCenter.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        system.fetchPermission { [logger, inAppMessageManager] permission in
            let previous = PushPermissionCache.lastKnown
            PushPermissionCache.lastKnown = permission
            guard previous != permission else { return }

            logger.logWithModuleTag(
                "Notification permission: \(previous.map { "\($0)" } ?? "not read") -> \(permission)",
                level: .info
            )
            inAppMessageManager.fetchState { state in
                guard !state.messagesInQueue.isEmpty else { return }
                inAppMessageManager.dispatch(action: .processMessageQueue(messages: Array(state.messagesInQueue)))
            }
        }
    }
}
