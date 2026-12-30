import CioInternalCommon
import Foundation
import UIKit
import UserNotifications

/// The app's notification permission, as the reserved push actions see it.
enum PushPermissionState: Equatable {
    /// Never asked, so iOS can still show the system prompt.
    case notDetermined
    /// Declined. iOS won't show the prompt again; only the Settings app can change it.
    case denied
    /// Allowed.
    case granted
    /// Provisional: notifications arrive quietly. Asking again still shows the system prompt.
    case provisional

    init(_ status: UNAuthorizationStatus) {
        switch status {
        case .notDetermined:
            self = .notDetermined
        case .denied:
            self = .denied
        case .authorized, .ephemeral:
            self = .granted
        case .provisional:
            self = .provisional
        @unknown default:
            self = .denied
        }
    }

    /// True while asking still shows the system prompt.
    var canShowSystemPrompt: Bool {
        self == .notDetermined || self == .provisional
    }
}

/// System calls behind the reserved push actions, kept apart so tests never reach the OS.
protocol PushPermissionSystem {
    /// Reads the current permission. The completion can run on any queue.
    func fetchPermission(completion: @escaping (PushPermissionState) -> Void)
    /// Shows the system prompt. The completion can run on any queue, with whether the user allowed it.
    func requestPermission(completion: @escaping (Bool) -> Void)
    /// Opens the app's notification settings. Called on the main thread.
    func openNotificationSettings()
}

/// `UNUserNotificationCenter` and `UIApplication` behind `PushPermissionSystem`.
struct DevicePushPermissionSystem: PushPermissionSystem {
    let logger: Logger

    func fetchPermission(completion: @escaping (PushPermissionState) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            completion(PushPermissionState(settings.authorizationStatus))
        }
    }

    func requestPermission(completion: @escaping (Bool) -> Void) {
        // The options most host apps ask for. `.provisional` would grant quiet delivery without a prompt instead.
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            completion(granted)
        }
    }

    func openNotificationSettings() {
        // iOS 16+ opens the app's Notifications page; older versions open the app's page in Settings.
        let urlString: String
        if #available(iOS 16.0, *) {
            urlString = UIApplication.openNotificationSettingsURLString
        } else {
            urlString = UIApplication.openSettingsURLString
        }
        guard let url = URL(string: urlString) else { return }
        let logger = logger
        UIApplication.shared.open(url, options: [:]) { opened in
            logger.logWithModuleTag("Reserved action: opened \(urlString): \(opened)", level: .debug)
        }
    }
}

/// Runs `customerio://request-push-permission` and `customerio://open-notification-settings`.
struct PushPermissionActions {
    let system: PushPermissionSystem
    let threadUtil: ThreadUtil
    let logger: Logger

    /// Shows the system prompt while iOS still can. Once the user has declined, opens notification settings instead,
    /// the only place left to turn notifications on. Does nothing when notifications are already allowed.
    func requestPermission() {
        system.fetchPermission { [system, threadUtil, logger] state in
            switch state {
            case .notDetermined, .provisional:
                logger.logWithModuleTag("Reserved action: asking for notification permission (\(state))", level: .info)
                system.requestPermission { granted in
                    logger.logWithModuleTag("Reserved action: notification permission granted=\(granted)", level: .info)
                }
            case .denied:
                logger.logWithModuleTag("Reserved action: permission denied before, opening notification settings", level: .info)
                threadUtil.runMain { system.openNotificationSettings() }
            case .granted:
                logger.logWithModuleTag("Reserved action: notification permission already granted, nothing to ask", level: .info)
            }
        }
    }

    func openNotificationSettings() {
        logger.logWithModuleTag("Reserved action: opening notification settings", level: .info)
        threadUtil.runMain { [system] in system.openNotificationSettings() }
    }
}
