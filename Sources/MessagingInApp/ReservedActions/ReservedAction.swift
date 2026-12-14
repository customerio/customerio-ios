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
    /// Tracks an event for the identified profile. `properties` is the decoded `properties` query value, if any.
    case trackEvent(name: String, properties: String?)
    /// Sets a profile attribute. `value` is the decoded `value` query value, if any.
    case setProfileAttribute(name: String, value: String?)

    /// Recognizes a reserved URL, ignoring the case of its scheme and host.
    ///
    /// The renderer can wrap a link as `gist://loadPage?url=<url>`; the URL inside is read then.
    /// Returns nil for every other action.
    init?(action: String) {
        guard let url = ReservedActionUrl.parse(action) else { return nil }

        switch url.host {
        case ReservedActionUrl.requestPushPermissionHost:
            self = .requestPushPermission
        case ReservedActionUrl.openNotificationSettingsHost:
            self = .openNotificationSettings
        case ReservedActionUrl.trackEventHost:
            self = .trackEvent(name: url.query[ReservedActionUrl.nameParameter] ?? "", properties: url.query[ReservedActionUrl.propertiesParameter])
        case ReservedActionUrl.setProfileAttributeHost:
            self = .setProfileAttribute(name: url.query[ReservedActionUrl.nameParameter] ?? "", value: url.query[ReservedActionUrl.valueParameter])
        default:
            return nil
        }
    }

    /// For logs: the action and any event or attribute name, never a value.
    var describeForLogs: String {
        switch self {
        case .requestPushPermission:
            return "requestPushPermission"
        case .openNotificationSettings:
            return "openNotificationSettings"
        case .trackEvent(let name, _):
            return "trackEvent(\(name))"
        case .setProfileAttribute(let name, _):
            return "setProfileAttribute(\(name))"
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
    /// `customerio://track-event?name=<event>&properties=<url-encoded JSON object, optional>`
    static let trackEventHost = "track-event"
    /// `customerio://set-profile-attribute?name=<attribute>&value=<url-encoded JSON literal>`
    static let setProfileAttributeHost = "set-profile-attribute"
    static let nameParameter = "name"
    static let propertiesParameter = "properties"
    static let valueParameter = "value"
    /// The query keys reserved actions read. An escaped `&` (`%26`) right before one of them separates parameters.
    static let queryKeys = [nameParameter, propertiesParameter, valueParameter]

    /// The renderer's own scheme, and the action it uses to wrap a plain link.
    private static let gistLoadPagePrefix = "gist://loadpage?"
    private static let wrappedUrlParameter = "url"

    /// A reserved URL taken apart: the lowercased host and the query values, each percent-decoded exactly once.
    struct Parts: Equatable {
        let host: String
        let query: [String: String]
    }

    /// Takes a reserved URL apart, or returns nil when `action` is not one.
    ///
    /// The renderer wraps a plain link as `gist://loadPage?url=<href>` and escapes only the href's `&` (`%26`).
    /// Captured on a simulator:
    /// `gist://loadPage?url=customerio://track-event?name=wishlist_added%26properties=%7B%22category%22%3A%22sneakers%22%7D`.
    /// So the wrapped query is split first, at a raw `&` or at a `%26` right before a known key, and each value is
    /// then decoded once. A value's own `%26`, `%23`, `%25` or `%3D` survives as `&`, `#`, `%` or `=`.
    static func parse(_ action: String) -> Parts? {
        var href = wrappedHref(action) ?? action
        // A fully percent-encoded href (`customerio%3A%2F%2F...`) is decoded once; its values stay encoded once.
        if !href.contains("://"), let decoded = href.removingPercentEncoding, decoded.contains("://") {
            href = decoded
        }
        guard let schemeEnd = href.range(of: "://"),
              href[..<schemeEnd.lowerBound].lowercased() == scheme
        else { return nil }

        // A raw `#` starts the fragment; a value's own `#` arrives encoded (`%23`).
        let rest = href[schemeEnd.upperBound...].prefix { $0 != "#" }
        let hostAndQuery = rest.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false)
        let host = String(hostAndQuery[0]).lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !host.isEmpty else { return nil }
        let query = hostAndQuery.count > 1 ? queryValues(String(hostAndQuery[1])) : [:]
        return Parts(host: host, query: query)
    }

    /// The href a `gist://loadPage` action wraps, still raw. Nil when `action` is not a `loadPage` action.
    private static func wrappedHref(_ action: String) -> String? {
        guard action.lowercased().hasPrefix(gistLoadPagePrefix) else { return nil }

        let query = action.dropFirst(gistLoadPagePrefix.count)
        let firstParameterPrefix = "\(wrappedUrlParameter)="
        if query.hasPrefix(firstParameterPrefix) {
            // Everything after `url=`: the href's own query is not escaped as a whole.
            return String(query.dropFirst(firstParameterPrefix.count))
        }
        // `url` is not the first parameter: read it as a normal query item, which decodes it once.
        let items = URLComponents(string: action.percentEncode(character: "#"))?.queryItems ?? []
        return items.first { $0.name == wrappedUrlParameter }?.value
    }

    /// Splits `query` into its parameters before decoding anything, then decodes each value once.
    /// The first value wins when a name repeats.
    private static func queryValues(_ query: String) -> [String: String] {
        var values: [String: String] = [:]
        for parameter in splitParameters(query) {
            let pair = parameter.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard pair.count == 2 else { continue }
            let name = String(pair[0]).removingPercentEncoding ?? String(pair[0])
            let rawValue = String(pair[1])
            if values[name] == nil {
                values[name] = rawValue.removingPercentEncoding ?? rawValue
            }
        }
        return values
    }

    /// Splits at a raw `&`, or at an escaped `&` (`%26`) followed by a known key and `=`.
    private static func splitParameters(_ query: String) -> [String] {
        let escapedAmpersand = "%26"
        var parameters: [String] = []
        var current = ""
        var index = query.startIndex
        while index < query.endIndex {
            let remainder = query[index...]
            if remainder.hasPrefix("&") {
                parameters.append(current)
                current = ""
                index = query.index(after: index)
                continue
            }
            if remainder.prefix(escapedAmpersand.count).lowercased() == escapedAmpersand {
                let afterEscape = remainder.dropFirst(escapedAmpersand.count)
                if queryKeys.contains(where: { afterEscape.hasPrefix("\($0)=") }) {
                    parameters.append(current)
                    current = ""
                    index = query.index(index, offsetBy: escapedAmpersand.count)
                    continue
                }
            }
            current.append(query[index])
            index = query.index(after: index)
        }
        parameters.append(current)
        return parameters.filter { !$0.isEmpty }
    }
}
