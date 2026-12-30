import Foundation

/// Abstraction for sending track events to the data pipeline.
///
/// Modules resolve an implementation via `DIGraphShared.getOptional(DataPipelineTracking.self)`
/// to send events directly when the DataPipelines module is present.
/// When no implementation is registered (e.g. DataPipelines not initialized), resolution returns nil
/// and the caller no-ops for track when no implementation is registered.
///
/// Internal SDK contract — not intended for use by host app developers.
public protocol DataPipelineTracking: AnyObject {
    /// True when a user is currently identified (non-anonymous); false when anonymous or after clearIdentify.
    var isUserIdentified: Bool { get }

    /// The identified user's ID; nil when anonymous or after clearIdentify. Read when a user acts, to pin the result to them.
    var registeredUserId: String? { get }

    /// The anonymous ID events carry right now, whether or not a user is identified.
    var anonymousId: String { get }

    /// API key the SDK was set up with, so modules use the same one.
    var apiKey: String { get }

    /// Region the SDK was set up with, so modules use the same one.
    var region: Region { get }

    /// Sends a track event with the given name and properties.
    func track(name: String, properties: [String: Any])

    /// Sends a "Report Delivery Event" using the original delivery timestamp rather than the current time.
    /// Use this when flushing persisted push delivery metrics that were queued by the Notification Service Extension.
    func trackDeliveryEvent(token: String?, event: String, deliveryId: String, timestamp: String)
}
