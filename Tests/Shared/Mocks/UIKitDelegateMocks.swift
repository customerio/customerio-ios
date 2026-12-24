import ObjectiveC
import UIKit

// Custom UIApplicationDelegate mock
public class MockAppDelegate: NSObject, UIApplicationDelegate {
    public var didFinishLaunchingCalled = false
    public var didRegisterForRemoteNotificationsCalled = false
    public var didFailToRegisterForRemoteNotificationsCalled = false
    public var didBecomeActiveCalled = false
    public var continueUserActivityCalled = false
    public var launchOptionsReceived: [UIApplication.LaunchOptionsKey: Any]?
    public var deviceTokenReceived: Data?
    public var errorReceived: Error?
    public var openUrlCalled = false
    public var urlReceived: URL?
    public var optionsReceived: [UIApplication.OpenURLOptionsKey: Any]?

    public func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        didFinishLaunchingCalled = true
        launchOptionsReceived = launchOptions
        return true
    }

    public func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        didRegisterForRemoteNotificationsCalled = true
        deviceTokenReceived = deviceToken
    }

    public func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        didFailToRegisterForRemoteNotificationsCalled = true
        errorReceived = error
    }

    public func applicationDidBecomeActive(_ application: UIApplication) {
        didBecomeActiveCalled = true
    }

    public func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        continueUserActivityCalled = true
        return true
    }

    public func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        openUrlCalled = true
        urlReceived = url
        optionsReceived = options
        return true
    }
}

// Custom UNUserNotificationCenterDelegate mock
public class MockNotificationCenterDelegate: NSObject, UNUserNotificationCenterDelegate {
    public var didReceiveNotificationResponseCalled = false
    public var willPresentNotificationCalled = false
    public var openSettingsForNotificationCalled = false
    public var respondsToSelectors: [Selector: Bool] = [
        #selector(UNUserNotificationCenterDelegate.userNotificationCenter(_:willPresent:withCompletionHandler:)): true,
        #selector(UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:withCompletionHandler:)): true,
        #selector(UNUserNotificationCenterDelegate.userNotificationCenter(_:openSettingsFor:)): true
    ]
    /// When true, the completion handler is dispatched asynchronously to simulate a bridge (e.g. React Native JS
    /// bridge) that holds the closure and calls it from a different thread or run-loop turn.
    public var callWillPresentHandlerAsync: Bool = false
    public var callDidReceiveHandlerAsync: Bool = false

    override public func responds(to aSelector: Selector!) -> Bool {
        if let shouldRespond = respondsToSelectors[aSelector] {
            return shouldRespond
        }
        return super.responds(to: aSelector)
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        willPresentNotificationCalled = true
        if callWillPresentHandlerAsync {
            DispatchQueue.main.async { completionHandler([]) }
        } else {
            completionHandler([])
        }
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        didReceiveNotificationResponseCalled = true
        if callDidReceiveHandlerAsync {
            DispatchQueue.main.async { completionHandler() }
        } else {
            completionHandler()
        }
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {
        openSettingsForNotificationCalled = true
    }
}

public extension UNUserNotificationCenter {
    static func swizzleNotificationCenter() {
        let originalMethod = class_getClassMethod(UNUserNotificationCenter.self, #selector(UNUserNotificationCenter.current))!
        let swizzledMethod = class_getClassMethod(UNUserNotificationCenter.self, #selector(UNUserNotificationCenter.currentMock))!
        method_exchangeImplementations(originalMethod, swizzledMethod)
    }

    static func unswizzleNotificationCenter() {
        NotificationCenterStub.shared = NotificationCenterStub() // reset before swapping back
        swizzleNotificationCenter() // Calling again will swap back
    }

    @objc class func currentMock() -> UNUserNotificationCenter {
        unsafeBitCast(NotificationCenterStub.shared, to: UNUserNotificationCenter.self)
    }
}

/// Backing object for the swizzled `UNUserNotificationCenter.current()`.
/// Declares `delegate` as an ObjC dynamic property so reads and writes via
/// the cast `UNUserNotificationCenter` reference resolve correctly at runtime.
/// A single shared instance is used per swizzle cycle so that `.delegate` state
/// is consistent across multiple calls to `current()` within one test.
private class NotificationCenterStub: NSObject {
    @objc dynamic var delegate: UNUserNotificationCenterDelegate?
    private var categories: Set<UNNotificationCategory> = []
    static var shared = NotificationCenterStub()

    @objc func getNotificationCategories(completionHandler: @escaping (Set<UNNotificationCategory>) -> Void) {
        completionHandler(categories)
    }

    @objc func setNotificationCategories(_ categories: Set<UNNotificationCategory>) {
        self.categories = categories
    }
}
