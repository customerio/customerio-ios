import CioInternalCommon
import Foundation
#if canImport(UserNotifications)
import UserNotifications
#endif

/**
 Functions that customers can call when they want to perform manual push click handling.

 Example: MessagingPush.shared.userNotificationCenter(center, didReceive: response, withCompletionHandler: completionHandler)
 */

#if canImport(UserNotifications)
@available(iOSApplicationExtension, unavailable)
public extension MessagingPush {
    /**
     A push notification was interacted with.

     - returns: If the SDK called the completion handler for you indicating if the SDK took care of the request or not.
     */
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) -> Bool {
        // Cast to concrete type since method was removed from protocol
        guard let implementation = implementation as? MessagingPushImplementation else {
            completionHandler()
            return false
        }

        return implementation.userNotificationCenter(
            center,
            didReceive: response,
            withCompletionHandler: completionHandler
        )
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) -> CustomerIOParsedPushPayload? {
        // Cast to concrete type since method was removed from protocol
        guard let implementation = implementation as? MessagingPushImplementation else {
            return nil
        }

        return implementation.userNotificationCenter(center, didReceive: response)
    }
}

@available(iOSApplicationExtension, unavailable)
extension MessagingPushImplementation {
    /**
     A push notification was interacted with.

     - returns: If the SDK called the completion handler for you indicating if the SDK took care of the request or not.
     */
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) -> Bool {
        // to keep this code DRY, forward the request to another function to perform all the logic:
        guard userNotificationCenter(center, didReceive: response) != nil else {
            // push did not come from CIO
            // Do not call completionHandler() because push did not come from CIO. Another service might have sent it so
            // allow another SDK
            // to call the completionHandler()
            return false
        }

        completionHandler()

        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) -> CustomerIOParsedPushPayload? {
        let push = UNNotificationWrapper(notification: response.notification)
        pushLogger.logClickedPushMessage(notification: push)

        guard push.isPushSentFromCio else {
            pushLogger.logClickedNonCioPushMessage()
            return nil
        }

        pushLogger.logClickedCioPushMessage()

        if response.didClickOnPush {
            manualPushClickHandling(push: push)
        }

        return push
    }

    // Function that contains the logic for when a customer is wanting to manual handle a push click event.
    // Function created for logic to be testable since automated test suite crashes when trying to access some UserNotification framework classes such as UNUserNotificationCenter.
    func manualPushClickHandling(push: PushNotification) {
        // A hack to get an instance of pushClickHandler without making it a property of the MessagingPushImplementation class. pushClickHandler is not available to app extensions but MessagingPushImplementation is.
        // We get around this by getting a instance in this function, only.
        let pushClickHandler = DIGraphShared.shared.pushClickHandler
        // The notification's request id is its push id. Read once, so the metric and the link agree.
        let carouselSelection = DIGraphShared.shared.pushCarouselAppGroup?.selection(forRequestIdentifier: push.pushId, userInfo: push.data)
        pushClickHandler.trackPushMetrics(for: push, carouselSelection: carouselSelection)
        pushClickHandler.cleanupAfterPushInteractedWith(for: push)
        pushClickHandler.handleDeepLink(for: push, carouselSelection: carouselSelection)
    }
}
#endif
