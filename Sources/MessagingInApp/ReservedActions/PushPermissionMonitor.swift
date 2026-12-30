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
    private let readGeneration = Synchronized(0)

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

    /// Reads the permission. Primers and win-backs wait while the read is in flight, and only the newest read is
    /// accepted, so a slow earlier read can't bring back a permission the user just changed in Settings.
    func refresh() {
        let generation = readGeneration.mutating { value -> Int in
            value += 1
            PushPermissionCache.isReading = true
            return value
        }
        system.fetchPermission { [weak self] permission in
            self?.accept(permission, fromRead: generation)
        }
    }

    private func accept(_ permission: PushPermissionState, fromRead generation: Int) {
        let outcome: (accepted: Bool, previous: PushPermissionState?) = readGeneration.mutating { latest in
            guard generation == latest else { return (false, nil) }
            let previous = PushPermissionCache.lastKnown
            PushPermissionCache.lastKnown = permission
            PushPermissionCache.isReading = false
            return (true, previous)
        }
        guard outcome.accepted else {
            logger.logWithModuleTag("Notification permission read \(generation) ignored: a newer read is in flight", level: .debug)
            return
        }
        let previous = outcome.previous
        if previous != permission {
            logger.logWithModuleTag(
                "Notification permission: \(previous.map { "\($0)" } ?? "not read") -> \(permission)",
                level: .info
            )
        }
        // Primers and win-backs that arrived during the read were held back: check the queue as it is now.
        inAppMessageManager.dispatch(action: .reprocessMessageQueue)
    }
}
