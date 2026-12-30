import CioInternalCommon
import Foundation

public protocol MessagingInAppInstance: AutoMockable {
    /// Access to the message inbox functionality.
    var inbox: NotificationInbox { get }

    // sourcery:Name=setEventListener
    func setEventListener(_ eventListener: InAppEventListener?)

    // sourcery:Name=setInboxEventListener
    func setInboxEventListener(_ inboxEventListener: InboxEventListener?)

    func dismissMessage()

    /// Holds queued popups until resume, including any still loading. An open popup stays visible.
    /// Inline messages and the inbox remain available.
    /// Does nothing before `MessagingInApp.initialize`. To start paused, use `setMessageDisplayPaused(true)` on `MessagingInAppConfigBuilder`.
    func pauseMessageDisplay()

    /// Checks the queue immediately against the current screen and message priorities.
    func resumeMessageDisplay()

    func setColorScheme(_ colorScheme: ColorScheme)
}

public extension MessagingInAppInstance {
    /// Default no-op so adding inbox listener support to this protocol stays source-compatible for
    /// existing external conformers and test doubles. `MessagingInApp` itself forwards to the
    /// implementation; only conformers that predate the inbox fall back to this.
    func setInboxEventListener(_: InboxEventListener?) {}

    /// Defaults keep existing conformers source-compatible.
    func pauseMessageDisplay() {}
    func resumeMessageDisplay() {}
}

public class MessagingInApp: ModuleTopLevelObject<MessagingInAppInstance>, MessagingInAppInstance {
    @Atomic public internal(set) static var shared = MessagingInApp()
    private static let moduleName = "MessagingInApp"

    // constructor that is called by test classes
    // This function's job is to populate the `shared` property with
    // overrides such as DI graph.
    init(implementation: MessagingInAppInstance?) {
        super.init(moduleName: Self.moduleName, implementation: implementation)
    }

    // constructor used in production with default DI graph
    // singleton constructor
    private init() {
        super.init(moduleName: Self.moduleName)
    }

    #if DEBUG
    // Methods to set up the test environment.
    // In unit tests, any implementation of the interface works, while integration tests use the actual implementation.

    @discardableResult
    static func setUpSharedInstanceForUnitTest(implementation: MessagingInAppInstance) -> MessagingInAppInstance {
        shared._implementation = implementation
        return implementation
    }

    @discardableResult
    static func setUpSharedInstanceForIntegrationTest(diGraphShared: DIGraphShared, config: MessagingInAppConfigOptions) -> MessagingInAppInstance {
        let implementation = MessagingInAppImplementation(diGraph: diGraphShared, moduleConfig: config)
        return setUpSharedInstanceForUnitTest(implementation: implementation)
    }

    static func resetTestEnvironment() {
        shared = MessagingInApp()
    }
    #endif

    // MARK: static initialized functions for customers.

    // static functions are identical to initialize functions in InAppInstance protocol to try and make a more convenient
    // API for customers. Customers can use `MessagingInApp.initialize(...)` instead of `MessagingInApp.shared.initialize(...)`.
    // Trying to follow the same API as `CustomerIO` class with `initialize()`.

    /**
     Initialize the shared `instance` of `MessagingInApp`.
     Call this function when your app launches, before using `MessagingInApp.shared`.
     */
    @available(iOSApplicationExtension, unavailable)
    @discardableResult
    public static func initialize(withConfig config: MessagingInAppConfigOptions) -> MessagingInAppInstance {
        shared.initializeModuleIfNotAlready {
            let implementation = MessagingInAppImplementation(diGraph: DIGraphShared.shared, moduleConfig: config)
            // Started here rather than in the initializer, so unit tests that build the implementation directly
            // never reach `UNUserNotificationCenter`.
            implementation.startPushPermissionMonitor()
            return implementation
        }

        return shared
    }

    /// Access to the message inbox functionality.
    ///
    /// - Important: You must call `MessagingInApp.initialize(withConfig:)` before accessing this property.
    public var inbox: NotificationInbox {
        implementation?.inbox ?? NoOpNotificationInbox()
    }

    public func setEventListener(_ eventListener: InAppEventListener?) {
        implementation?.setEventListener(eventListener)
    }

    /// Registers a listener notified when the user takes an action on a Visual Notification Inbox
    /// message. The listener can intercept the action (return `true`) to suppress the SDK's default
    /// navigation. See ``InboxEventListener``.
    public func setInboxEventListener(_ inboxEventListener: InboxEventListener?) {
        implementation?.setInboxEventListener(inboxEventListener)
    }

    // Dismiss in-app message
    public func dismissMessage() {
        implementation?.dismissMessage()
    }

    public func pauseMessageDisplay() {
        implementation?.pauseMessageDisplay()
    }

    public func resumeMessageDisplay() {
        implementation?.resumeMessageDisplay()
    }

    public func setColorScheme(_ colorScheme: ColorScheme) {
        implementation?.setColorScheme(colorScheme)
    }
}
