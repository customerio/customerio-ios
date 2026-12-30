import CioInternalCommon

/// Defines configuration options for the Customer.io In-App Messaging module.
///
/// Use `MessagingInAppConfigBuilder` for constructing its instances. For detailed usage, see builder class documentation.
public struct MessagingInAppConfigOptions {
    public let siteId: String
    @available(*, deprecated, message: "Ignored, in-app uses the region CustomerIO is set up with.")
    public let region: Region
    public let colorScheme: ColorScheme
    /// Whether queued popups start paused when the module initializes.
    public let messageDisplayPaused: Bool
    /// Host-provided VoiceOver labels for the Visual Notification Inbox UI. All nil by default (the SDK
    /// emits no strings of its own). See ``NotificationInboxAccessibilityLabels``.
    public let notificationInboxAccessibilityLabels: NotificationInboxAccessibilityLabels
}
