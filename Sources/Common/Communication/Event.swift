import Foundation

public typealias AnyEventRepresentable = any EventRepresentable

/// Protocol defining the structure and requirements of events in the system.
/// Conformance to this protocol ensures compatibility with the EventBus system.
/// Events can carry additional data through a `params` dictionary, offering flexibility for different use cases.
public protocol EventRepresentable: Equatable, Codable {
    /// A unique key representing the event type.
    /// This is used to differentiate and manage different kinds of events.
    var key: String { get }
    /// A unique identifier for each event instance.
    /// This identifier aids in storage and retrieval operations.
    var storageId: String { get }
    /// A dictionary containing parameters or data associated with the event.
    var params: [String: String] { get }
    /// Timestamp indicating when the event was created.
    var timestamp: Date { get }
    /// Whether the event should be persisted to disk when posted with no observers, so it can be
    /// replayed once an observer registers. Defaults to `true`; transient events override to `false`
    /// and are dropped when unobserved. The in-memory cache applies regardless.
    var isPersistent: Bool { get }
}

// Default implementation for `EventRepresentable`
public extension EventRepresentable {
    // Provides a default implementation of the `key` property.
    /// It uses the type's name as a unique key.
    static var key: String {
        String(describing: Self.self)
    }

    /// Returns the default `key` for the instance.
    var key: String {
        Self.key
    }

    var isPersistent: Bool { true }
}

// MARK: - Event Types Registry

/// A registry for all event types used within the system.
/// This enum can be extended to include new event types as they are defined.
public enum EventTypesRegistry {
    /// Returns an array of all event types available in the system.
    /// This is used to manage and interact with different types of events.
    static func allEventTypes() -> [any EventRepresentable.Type] {
        // Add all your event types here
        [
            ProfileIdentifiedEvent.self,
            AnonymousProfileIdentifiedEvent.self,
            ScreenViewedEvent.self,
            ResetEvent.self,
            TrackMetricEvent.self,
            TrackInAppMetricEvent.self,
            TrackInAppActionEvent.self,
            SetProfileAttributeInAppActionEvent.self,
            TrackGeofenceMetricEvent.self,
            RegisterDeviceTokenEvent.self,
            DeleteDeviceTokenEvent.self,
            PushSetupStatusChangedEvent.self,
            NewSubscriptionEvent.self,
            LocationAcquiredEvent.self
        ]
    }

    static func getEventType(for key: String) throws -> (any EventRepresentable.Type) {
        guard let eventType = allEventTypes().first(where: { $0.key == key }) else {
            throw EventBusError.invalidEventType
        }
        return eventType
    }
}

// MARK: - Event Structs

// Each event struct should have properties relevant to its specific use case.
// They must include `storageId`, `params`, and any other relevant information.

public struct ProfileIdentifiedEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let identifier: String
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, identifier: String, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.identifier = identifier
        self.timestamp = timestamp
        self.params = params
    }
}

public struct AnonymousProfileIdentifiedEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let identifier: String
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, identifier: String, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.identifier = identifier
        self.timestamp = timestamp
        self.params = params
    }
}

public struct ScreenViewedEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let name: String
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, name: String, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.name = name
        self.timestamp = timestamp
        self.params = params
    }
}

public struct ResetEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.timestamp = timestamp
        self.params = params
    }
}

public struct TrackMetricEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let deliveryID: String
    public let event: String
    public let deviceToken: String
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, deliveryID: String, event: String, deviceToken: String, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.params = params
        self.deliveryID = deliveryID
        self.event = event
        self.deviceToken = deviceToken
        self.timestamp = timestamp
    }
}

public struct TrackInAppMetricEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let deliveryID: String
    public let event: String
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, deliveryID: String, event: String, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.params = params
        self.deliveryID = deliveryID
        self.event = event
        self.timestamp = timestamp
    }
}

/// An event an in-app message button asks DataPipeline to track (`customerio://track-event`).
/// DataPipeline tracks it for whoever tapped: for the profile `userId` only while it is still the identified one, and
/// for an anonymous person under the anonymous ID of the tap, even if a profile was identified since. Not persisted:
/// an event nobody handles right away is dropped rather than replayed later, possibly for another profile.
public struct TrackInAppActionEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let timestamp: Date
    /// The profile identified when the button was tapped, or nil when nobody was.
    public let userId: String?
    /// The anonymous ID when the button was tapped.
    public let anonymousId: String
    public let name: String
    /// The event properties as a JSON object, or nil for none.
    public let propertiesJson: String?

    public var isPersistent: Bool { false }

    public init(storageId: String = UUID().uuidString, userId: String?, anonymousId: String, name: String, propertiesJson: String?, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.params = params
        self.timestamp = timestamp
        self.userId = userId
        self.anonymousId = anonymousId
        self.name = name
        self.propertiesJson = propertiesJson
    }
}

/// A profile attribute an in-app message button asks DataPipeline to set (`customerio://set-profile-attribute`).
/// DataPipeline sets it only while `userId` is still the identified profile. Not persisted, like `TrackInAppActionEvent`.
public struct SetProfileAttributeInAppActionEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let timestamp: Date
    /// The profile identified when the button was tapped.
    public let userId: String
    public let name: String
    /// The attribute value as a JSON literal: `true` stays a boolean, `42` a number, `"text"` a string.
    public let valueJson: String

    public var isPersistent: Bool { false }

    public init(storageId: String = UUID().uuidString, userId: String, name: String, valueJson: String, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.params = params
        self.timestamp = timestamp
        self.userId = userId
        self.name = name
        self.valueJson = valueJson
    }
}

/// A geofence transition to be tracked by DataPipeline. Geofencing is identified-only, so `userId`
/// is always present; DataPipeline pins the track to the identity captured when the transition fired,
/// not the current one.
public struct TrackGeofenceMetricEvent: EventRepresentable, GeofenceMetric {
    public let storageId: String
    public let params: [String: String]
    public let geofenceId: String
    public let transition: GeofenceTransition
    public let timestamp: Date
    public let name: String?
    public let transitionId: String
    public let userId: String
    /// The geoset this event was fanned out for; `nil` when the geofence is in no geoset.
    public let geosetId: String?
    /// Workspace-defined geofence metadata; `nil` when none.
    public let metadata: [String: GeofenceMetadataValue]?
    public let visitId: String?
    public let enteredAt: Date?
    public let dwellThresholdSeconds: Int?
    public let dwellDurationSeconds: Int?
    public let visitDurationSeconds: Int?
    public let visitDurationUncertaintySeconds: Int?
    public let detectionSource: String?

    public init(
        storageId: String = UUID().uuidString,
        geofenceId: String,
        transition: GeofenceTransition,
        timestamp: Date = Date(),
        name: String?,
        transitionId: String,
        userId: String,
        geosetId: String? = nil,
        metadata: [String: GeofenceMetadataValue]? = nil,
        params: [String: String] = [:],
        visitId: String? = nil,
        enteredAt: Date? = nil,
        dwellThresholdSeconds: Int? = nil,
        dwellDurationSeconds: Int? = nil,
        visitDurationSeconds: Int? = nil,
        visitDurationUncertaintySeconds: Int? = nil,
        detectionSource: String? = nil
    ) {
        self.storageId = storageId
        self.params = params
        self.geofenceId = geofenceId
        self.transition = transition
        self.timestamp = timestamp
        self.name = name
        self.transitionId = transitionId
        self.userId = userId
        self.geosetId = geosetId
        self.metadata = metadata
        self.visitId = visitId
        self.enteredAt = enteredAt
        self.dwellThresholdSeconds = dwellThresholdSeconds
        self.dwellDurationSeconds = dwellDurationSeconds
        self.visitDurationSeconds = visitDurationSeconds
        self.visitDurationUncertaintySeconds = visitDurationUncertaintySeconds
        self.detectionSource = detectionSource
    }
}

public struct RegisterDeviceTokenEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let token: String
    public let tokenType: DeviceTokenType?
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, token: String, tokenType: DeviceTokenType? = nil, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.token = token
        self.tokenType = tokenType
        self.timestamp = timestamp
        self.params = params
    }
}

public extension RegisterDeviceTokenEvent {
    /// Params on the event DataPipeline posts after it stores a token registered directly through `registerDeviceToken`.
    static let storedByDataPipeline = ["source": "data_pipeline"]

    /// Whether DataPipeline posted this event for a token it has already stored. Events can be delivered late and out of
    /// order, so observers that need the current token read the stored one instead of this event's.
    var isStoredByDataPipeline: Bool {
        params == Self.storedByDataPipeline
    }
}

public struct DeleteDeviceTokenEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.timestamp = timestamp
        self.params = params
    }
}

/// Posted when the stored `PushSetupStatus` changes without a new token to register, so the status is sent on its own.
public struct PushSetupStatusChangedEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let timestamp: Date

    public init(storageId: String = UUID().uuidString, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.timestamp = timestamp
        self.params = params
    }
}

public struct NewSubscriptionEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let subscribedEventType: String
    public let timestamp: Date

    init<E: EventRepresentable>(storageId: String = UUID().uuidString, subscribedEventType: E.Type, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.subscribedEventType = E.key
        self.timestamp = timestamp
        self.params = params
    }
}

/// Posted whenever the Location module finishes processing a fresh location fix
/// (the fix has been cached and evaluated for sync). Observed by the geofence wiring
/// to re-arm its first-run refresh after a fix arrives following an earlier
/// "no cached location" skip. Routing this through the EventBus keeps geofence
/// decoupled from `LocationSyncCoordinator`'s internals.
public struct LocationAcquiredEvent: EventRepresentable {
    public let storageId: String
    public let params: [String: String]
    public let location: LocationData
    public let timestamp: Date

    /// Not persisted: a location fix is only useful in the moment, so it is dropped when unobserved
    /// rather than written to disk for replay.
    public var isPersistent: Bool { false }

    public init(storageId: String = UUID().uuidString, location: LocationData, timestamp: Date = Date(), params: [String: String] = [:]) {
        self.storageId = storageId
        self.location = location
        self.timestamp = timestamp
        self.params = params
    }
}
