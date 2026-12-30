import Foundation

/// A `customerio://` link tapped in an in-app message: an action the SDK runs itself, with no handler in the host app.
///
/// `ReservedActionPerformer` decides which hosts it knows. A link with any other host keeps its normal handling.
struct ReservedAction: Equatable {
    /// The scheme every reserved action link uses.
    static let scheme = "customerio"
    static let nameParameter = "name"
    static let propertiesParameter = "properties"
    static let valueParameter = "value"
    /// The query keys reserved actions read. In a wrapped link, an escaped `&` (`%26`) right before one of them
    /// separates parameters.
    static let queryKeys = [nameParameter, propertiesParameter, valueParameter]

    /// Which action it is, in lowercase, such as `track-event`.
    let host: String
    /// The query values, each percent-decoded exactly once. A parameter with no `=` is left out.
    let query: [String: String]

    /// For logs: the action and any event or attribute name, never a value.
    var describeForLogs: String {
        guard let name = query[Self.nameParameter] else { return host }
        return "\(host)(\(name))"
    }
}

// MARK: - Parsing

/// The rules here are shared with the Android SDK, which reads the same links: change both together.
extension ReservedAction {
    /// The renderer's own scheme, and the action it uses to wrap a plain link.
    private static let gistLoadPagePrefix = "gist://loadpage?"
    private static let wrappedUrlParameter = "url="
    private static let encodedSchemePrefix = "\(scheme)%3a"
    private static let escapedAmpersand = "%26"

    /// Reads a `customerio://` link, plain or wrapped by the renderer, or returns nil when `action` is not one.
    ///
    /// The renderer wraps a plain link as `gist://loadPage?url=<href>` and escapes only the href's `&` (`%26`).
    /// Captured on a simulator:
    /// `gist://loadPage?url=customerio://track-event?name=wishlist_added%26properties=%7B%22category%22%3A%22sneakers%22%7D`.
    /// So the wrapped query is split first, at a raw `&` or at a `%26` right before a known key, and each value is
    /// then decoded once. A value's own `%26`, `%23`, `%25` or `%3D` survives as `&`, `#`, `%` or `=`.
    init?(action: String) {
        let action = action.trimmingCharacters(in: .whitespacesAndNewlines)
        guard action.lowercased().hasPrefix(Self.gistLoadPagePrefix) else {
            self.init(link: action, isWrapped: false)
            return
        }

        guard let href = Self.wrappedHref(in: action.dropFirst(Self.gistLoadPagePrefix.count)) else { return nil }
        if href.lowercased().hasPrefix(Self.encodedSchemePrefix), let decoded = href.removingPercentEncoding {
            // The whole link was encoded. One decode gives the plain link, whose values are still encoded once.
            self.init(link: decoded, isWrapped: false)
        } else {
            self.init(link: href, isWrapped: true)
        }
    }

    private init?(link: String, isWrapped: Bool) {
        guard let schemeEnd = link.range(of: "://"),
              link[..<schemeEnd.lowerBound].lowercased() == Self.scheme
        else { return nil }

        // A raw `#` starts the fragment; a value's own `#` arrives encoded (`%23`).
        let rest = link[schemeEnd.upperBound...].prefix { $0 != "#" }
        let host = rest.prefix { $0 != "/" && $0 != "?" }.lowercased()
        guard !host.isEmpty else { return nil }

        let query = rest.firstIndex(of: "?").map { String(rest[rest.index(after: $0)...]) } ?? ""
        self.init(host: host, query: Self.queryValues(query, isWrapped: isWrapped))
    }

    /// Everything after `url=`: the renderer does not escape the href's own query as a whole, so the href runs to the end.
    private static func wrappedHref(in query: Substring) -> String? {
        if query.hasPrefix(wrappedUrlParameter) {
            return String(query.dropFirst(wrappedUrlParameter.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let parameter = query.range(of: "&\(wrappedUrlParameter)") else { return nil }
        return String(query[parameter.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Splits `query` into its parameters before decoding anything, then decodes each value once.
    /// The first value wins when a name repeats.
    private static func queryValues(_ query: String, isWrapped: Bool) -> [String: String] {
        var values: [String: String] = [:]
        for parameter in splitParameters(query, isWrapped: isWrapped) {
            let pair = parameter.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard pair.count == 2 else { continue }
            let name = decode(pair[0])
            if values[name] == nil {
                values[name] = decode(pair[1])
            }
        }
        return values
    }

    /// Percent-decodes `text` once. A `+` stays a plus sign: a space is written as `%20`.
    private static func decode(_ text: Substring) -> String {
        String(text).removingPercentEncoding ?? String(text)
    }

    /// Splits at a raw `&`. In a wrapped link the renderer escaped the link's own `&`, so a `%26` followed by a known
    /// key and `=` separates parameters too. Any other `%26` is part of a value.
    private static func splitParameters(_ query: String, isWrapped: Bool) -> [Substring] {
        guard isWrapped else { return query.split(separator: "&") }

        var parameters: [Substring] = []
        var start = query.startIndex
        var index = query.startIndex
        while index < query.endIndex {
            let separatorLength: Int
            if query[index] == "&" {
                separatorLength = 1
            } else if isEscapedSeparator(query[index...]) {
                separatorLength = escapedAmpersand.count
            } else {
                index = query.index(after: index)
                continue
            }
            parameters.append(query[start ..< index])
            index = query.index(index, offsetBy: separatorLength)
            start = index
        }
        parameters.append(query[start...])
        return parameters
    }

    private static func isEscapedSeparator(_ text: Substring) -> Bool {
        guard text.hasPrefix(escapedAmpersand) else { return false }
        let afterEscape = text.dropFirst(escapedAmpersand.count)
        return queryKeys.contains { afterEscape.hasPrefix("\($0)=") }
    }
}
