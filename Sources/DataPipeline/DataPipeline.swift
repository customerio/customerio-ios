import CioAnalytics
import CioInternalCommon
import CioTrackingMigration

public protocol DataPipelineInstance: CustomerIOInstance, DataPipelineMigrationAction {
    var analytics: Analytics { get }
}

public class DataPipeline: ModuleTopLevelObject<DataPipelineInstance>, DataPipelineInstance {
    /**
     ModuleTopLevelObject is intentionally designed to allow null implementations, matching our requirements overall. Customer who have correctly initialized the SDK will consistently find the implementation set correctly and operational. However, customers who attempt to use functions dependent on this implementation without initializing the SDK may not see the desired results, which is an expected behavior. To align our SDK with Segment API practices (e.g., add(Plugin)), which require returning non-null objects, we face a challenge when the SDK is not initialized.
     To avoid force unwrapping and to maintain consistency with Segment APIs, we’ve introduced a ‘dead instance’ to handle these edge cases. This implementation acts as a safeguard, capturing calls made without SDK initialization and logging a warning, yet it does not perform any operations for these calls. This approach ensures stability and consistency in the API’s behavior.
     */
    public var analytics: CioAnalytics.Analytics {
        implementation?.analytics ?? Analytics(configuration: Configuration(writeKey: "DEADINSTANCE"))
    }

    /// The gateway every event and identity read goes through: the implementation's own, or one in
    /// front of `analytics` (the dead instance, or a unit test's stand-in).
    var segment: SegmentGateway {
        (implementation as? DataPipelineImplementation)?.segment ?? LoggingSegmentGateway(analytics: analytics)
    }

    @CioInternalCommon.Atomic public private(set) static var shared = DataPipeline()
    @CioInternalCommon.Atomic public private(set) static var moduleConfig: DataPipelineConfigOptions!

    private static let moduleName = "DataPipeline"

    private init() {
        super.init(moduleName: Self.moduleName)
    }

    #if DEBUG
    // Methods to set up the test environment.
    // In unit tests, any implementation of the interface works, while integration tests use the actual implementation.

    @discardableResult
    public static func setUpSharedInstanceForUnitTest(implementation: DataPipelineInstance, config: DataPipelineConfigOptions) -> DataPipelineInstance {
        // initialize static properties before implementation creation, as they may be directly used by other classes
        moduleConfig = config
        shared._implementation = implementation

        return implementation
    }

    @discardableResult
    public static func setUpSharedInstanceForIntegrationTest(diGraphShared: DIGraphShared, config: DataPipelineConfigOptions) -> DataPipelineInstance {
        let implementation = DataPipelineImplementation(diGraph: diGraphShared, moduleConfig: config)
        implementation.startPushEnabledRefresh()
        implementation.subscribeToPushSetupStatus()
        return setUpSharedInstanceForUnitTest(implementation: implementation, config: config)
    }

    static func resetTestEnvironment() {
        // The instance being replaced stops as it would with its process: its Segment pipeline would
        // otherwise go on processing and flushing (its interval flush timer) next to the new one, over
        // the same write key's storage.
        (shared._implementation as? DataPipelineImplementation)?.analytics.enabled = false
        moduleConfig = nil
        shared = DataPipeline()
    }
    #endif

    /**
     Initializes the shared `instance` of `DataPipeline`.
     This function is automatically called when the SDK initialization is called, which should ideally be done on app launch,
     before using any `DataPipeline` features.
     */
    @discardableResult
    public static func initialize(moduleConfig: DataPipelineConfigOptions) -> DataPipelineInstance {
        shared.initializeModuleIfNotAlready {
            Self.moduleConfig = moduleConfig

            // A new instance numbers its inputs from 1 again, as a new process does on a device
            DataPipelineLogTail.newProcess()
            return DataPipelineLogTail.input("api.initialize") {
                let implementation = DataPipelineImplementation(diGraph: DIGraphShared.shared, moduleConfig: moduleConfig)
                implementation.replayMissedLaunchLifecycleEvents(enabled: moduleConfig.trackApplicationLifecycleEvents)
                implementation.startPushEnabledRefresh()
                implementation.subscribeToPushSetupStatus()
                return implementation
            }
        }

        return shared
    }

    // MARK: - DataPipelineInstance implementation

    // The app's calls: each is logged as an input (`DataPipelineLogTail`), and what it hands to Segment carries its call id

    @available(*, deprecated, message: "Use setProfileAttributes() instead")
    public var profileAttributes: [String: Any] {
        get { implementation?.profileAttributes ?? [:] }
        set { setProfileAttributes(newValue) }
    }

    public func setProfileAttributes(_ attributes: [String: Any]) {
        DataPipelineLogTail.input("api.profile_attributes", [("attrs", String(attributes.count))]) {
            implementation?.setProfileAttributes(attributes.sanitizedForJSON())
        }
    }

    public func identify(userId: String, traits: [String: Any]?) {
        DataPipelineLogTail.input("api.identify", [("user", userId), ("traits", traits.map { String($0.count) })]) {
            implementation?.identify(userId: userId, traits: traits?.sanitizedForJSON())
        }
    }

    public func identify<RequestBody: Codable>(userId: String, traits: RequestBody?) {
        DataPipelineLogTail.input("api.identify", [("user", userId), ("traits", traits == nil ? nil : "codable")]) {
            implementation?.identify(userId: userId, traits: traits)
        }
    }

    public func clearIdentify() {
        DataPipelineLogTail.input("api.clear_identify") {
            implementation?.clearIdentify()
        }
    }

    @available(*, deprecated, message: "Use setDeviceAttributes method instead. This property getter always returns an empty dictionary.")
    public var deviceAttributes: [String: Any] {
        get { [:] }
        set {
            setDeviceAttributes(newValue)
        }
    }

    public func setDeviceAttributes(_ attributes: [String: Any]) {
        DataPipelineLogTail.input("api.device_attributes", [("attrs", String(attributes.count))]) {
            implementation?.setDeviceAttributes(attributes.sanitizedForJSON())
        }
    }

    public var registeredDeviceToken: String? {
        implementation?.registeredDeviceToken
    }

    public func registerDeviceToken(_ deviceToken: String) {
        DataPipelineLogTail.input("api.register_token", [("token", deviceToken)]) {
            implementation?.registerDeviceToken(deviceToken)
        }
    }

    public func deleteDeviceToken() {
        DataPipelineLogTail.input("api.delete_token") {
            implementation?.deleteDeviceToken()
        }
    }

    public func track(name: String, properties: [String: Any]?) {
        DataPipelineLogTail.input("api.track", [("event", name)]) {
            implementation?.track(name: name, properties: properties?.sanitizedForJSON())
        }
    }

    public func track<RequestBody: Codable>(name: String, properties: RequestBody?) {
        DataPipelineLogTail.input("api.track", [("event", name)]) {
            implementation?.track(name: name, properties: properties)
        }
    }

    public func screen(title: String, properties: [String: Any]?) {
        DataPipelineLogTail.input("api.screen", [("event", title)]) {
            implementation?.screen(title: title, properties: properties?.sanitizedForJSON())
        }
    }

    public func screen<RequestBody: Codable>(title: String, properties: RequestBody?) {
        DataPipelineLogTail.input("api.screen", [("event", title)]) {
            implementation?.screen(title: title, properties: properties)
        }
    }

    public func trackMetric(deliveryID: String, event: Metric, deviceToken: String) {
        DataPipelineLogTail.input("api.track_metric", [("metric", event.rawValue), ("delivery", deliveryID)]) {
            implementation?.trackMetric(deliveryID: deliveryID, event: event, deviceToken: deviceToken)
        }
    }
}

// MARK: Background queue migration

public extension DataPipeline {
    func processAlreadyIdentifiedUser(identifier: String) {
        implementation?.processAlreadyIdentifiedUser(identifier: identifier)
    }

    func processIdentifyFromBGQ(identifier: String, timestamp: String, body: [String: Any]? = nil) {
        implementation?.processIdentifyFromBGQ(identifier: identifier, timestamp: timestamp, body: body)
    }

    func processScreenEventFromBGQ(identifier: String, name: String, timestamp: String?, properties: [String: Any]) {
        implementation?.processScreenEventFromBGQ(identifier: identifier, name: name, timestamp: timestamp, properties: properties)
    }

    func processEventFromBGQ(identifier: String, name: String, timestamp: String?, properties: [String: Any]) {
        implementation?.processEventFromBGQ(identifier: identifier, name: name, timestamp: timestamp, properties: properties)
    }

    func processDeleteTokenFromBGQ(identifier: String, token: String, timestamp: String) {
        implementation?.processDeleteTokenFromBGQ(identifier: identifier, token: token, timestamp: timestamp)
    }

    func processRegisterDeviceFromBGQ(identifier: String, token: String, timestamp: String, attributes: [String: Any]? = nil) {
        implementation?.processRegisterDeviceFromBGQ(identifier: identifier, token: token, timestamp: timestamp, attributes: attributes)
    }

    func processMetricsFromBGQ(token: String?, event: String, deliveryId: String, timestamp: String, metaData: [String: Any] = [:]) {
        implementation?.processMetricsFromBGQ(token: token, event: event, deliveryId: deliveryId, timestamp: timestamp, metaData: metaData)
    }
}
