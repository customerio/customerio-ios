import CioInternalCommon
import UserNotifications

public extension MessagingPush {
    func trackCarouselCardOpened(deliveryID: String, deviceToken: String, cardId: String) {
        implementation?.trackCarouselCardOpened(deliveryID: deliveryID, deviceToken: deviceToken, cardId: cardId)
    }

    /**
     The card of a push carousel the user tapped to open the notification with `requestIdentifier`, whose payload is
     `userInfo`. `nil` when the user opened it some other way, or when the app and the carousel extension don't share an
     App Group.

     The SDK's own push handling reads the same record. Call it when you handle notification responses yourself and only
     have the payload, then open the selection's `deepLink` and report the open with ``trackCarouselCardOpened(deliveryID:deviceToken:cardId:)``.
     Call it while handling the response; a tap counts for one minute, after which this returns `nil`.
     */
    @available(iOSApplicationExtension, unavailable)
    func pushCarouselSelection(forRequestIdentifier requestIdentifier: String, userInfo: [AnyHashable: Any]) -> PushCarouselSelection? {
        DIGraphShared.shared.pushCarouselAppGroup?.selection(forRequestIdentifier: requestIdentifier, userInfo: userInfo)
    }
}

extension MessagingPush {
    /// In an app with the carousel extension, registers the carousel category, which Apple asks apps to do for a
    /// content extension, and marks the App Group so the extension can check it names the app's. An app without the
    /// extension is left as it is.
    @available(iOSApplicationExtension, unavailable)
    static func prepareForPushCarousels() {
        guard DIGraphShared.shared.pushCarouselExtensionLookup.appHasCarouselExtension() else { return }
        let center = UNUserNotificationCenter.current()
        // Merged on the next main-queue turn, after the launch code that called initialize has set the app's own
        // categories. Read before that, the app's set would be missing from ours and ours would replace it.
        DispatchQueue.main.async {
            center.addCategory(UNNotificationCategory(identifier: PushCarousel.category, actions: [], intentIdentifiers: []))
        }

        let appGroup = DIGraphShared.shared.pushCarouselAppGroup
        let logger = DIGraphShared.shared.logger
        DispatchQueue.global(qos: .utility).async {
            do {
                try appGroup?.markSharedWithApp()
            } catch {
                logger.error("Push carousel: couldn't mark the App Group, so the carousel extension shows each push's fallback.", nil, error)
            }
        }
    }
}

private extension UNUserNotificationCenter {
    /// Registers `category` alongside the app's own categories, since setting categories replaces the whole set. An
    /// app category with the same identifier is kept.
    ///
    /// The app replaces this category if it sets its own categories later without it.
    func addCategory(_ category: UNNotificationCategory) {
        getNotificationCategories { categories in
            guard !categories.contains(where: { $0.identifier == category.identifier }) else { return }
            self.setNotificationCategories(categories.union([category]))
        }
    }
}
