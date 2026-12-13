import Foundation

/// An in-app message action the SDK runs itself, with no handler in the host app.
///
/// A marketer sets one of the reserved `customerio://` URLs (`ReservedActionUrl`) as a button's action.
/// SDKs that don't know a URL pass it on as a normal action, as they do today.
enum ReservedAction: Equatable {
    /// Asks for notification permission, or opens the app's notification settings when iOS no longer shows the prompt.
    case requestPushPermission
    /// Opens the app's notification settings.
    case openNotificationSettings

    /// Recognizes a reserved URL, ignoring the case of its scheme and host.
    ///
    /// The renderer can wrap a link as `gist://loadPage?url=<url>`; the URL inside is read then.
    /// Returns nil for every other action.
    init?(action: String) {
        guard let url = ReservedActionUrl.unwrap(action),
              url.scheme?.lowercased() == ReservedActionUrl.scheme
        else { return nil }

        switch url.host?.lowercased() {
        case ReservedActionUrl.requestPushPermissionHost:
            self = .requestPushPermission
        case ReservedActionUrl.openNotificationSettingsHost:
            self = .openNotificationSettings
        default:
            return nil
        }
    }
}

/// The wire contract for reserved actions. Each string lives here only.
enum ReservedActionUrl {
    static let scheme = "customerio"
    /// `customerio://request-push-permission`
    static let requestPushPermissionHost = "request-push-permission"
    /// `customerio://open-notification-settings`
    static let openNotificationSettingsHost = "open-notification-settings"

    /// The renderer's own scheme, and the action it uses to wrap a plain link.
    private static let gistScheme = "gist"
    private static let gistLoadPageHost = "loadPage"

    /// The URL an action points to: the action itself, or the `url` query value of a `gist://loadPage` action.
    static func unwrap(_ action: String) -> URL? {
        guard let url = URL(string: action) else { return nil }
        guard url.scheme == gistScheme, url.host == gistLoadPageHost else { return url }

        // `#` is not percent-encoded in the wrapped URL, so it would end the query early.
        let encoded = URL(string: action.percentEncode(character: "#")) ?? url
        return encoded.queryParameters?["url"].flatMap { URL(string: $0) }
    }
}
