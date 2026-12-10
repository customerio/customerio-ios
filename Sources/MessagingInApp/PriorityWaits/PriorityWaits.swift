import Foundation

/// A workspace's priority waits: once a message starts displaying on the device, how long, in
/// seconds, a message of each tier is held back. A wait of 0 holds nothing back.
///
/// Every queue response carries them in the `X-CIO-Priority-Waits` header.
struct PriorityWaits: Codable, Equatable {
    static let headerName = "X-CIO-Priority-Waits"

    /// What a response without the header means, so reverting the header on the server switches
    /// waits off and a workspace that never set any needs no special case.
    static let none = PriorityWaits(high: 0, medium: 0, low: 0)

    let high: Int
    let medium: Int
    let low: Int
}

extension PriorityWaits {
    /// The waits a 200 or 304 sets once the SDK accepts it: its header's waits, or no waits when the
    /// header is missing. `nil` for any other status, which sets nothing. The caller decides
    /// whether the response is accepted; one that turns out to be an error sets nothing either.
    init?(queueResponse response: HTTPURLResponse) {
        guard response.statusCode == 200 || response.statusCode == 304 else { return nil }

        // `value(forHTTPHeaderField:)` matches case-insensitively, unlike an `allHeaderFields` subscript.
        self.init(headerValue: response.value(forHTTPHeaderField: Self.headerName))
    }

    /// Reads the header's value, compact JSON such as `{"high":0,"medium":1800,"low":3600}`.
    ///
    /// A missing header, or a value that isn't a JSON object, reads as no waits. A tier that is
    /// missing, negative or not a whole number reads as 0.
    init(headerValue: String?) {
        guard let data = headerValue?.data(using: .utf8),
              let tiers = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else {
            self = .none
            return
        }

        self.init(
            high: Self.seconds(tiers["high"]),
            medium: Self.seconds(tiers["medium"]),
            low: Self.seconds(tiers["low"])
        )
    }

    private static func seconds(_ value: Any?) -> Int {
        // JSON booleans arrive as NSNumber too, and `true as? Int` is 1.
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
              let seconds = value as? Int, seconds > 0
        else {
            return 0
        }
        return seconds
    }
}
