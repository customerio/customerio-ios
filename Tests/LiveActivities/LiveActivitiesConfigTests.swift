import Foundation
import Testing

@testable import CioLiveActivities

// MARK: - LiveActivityConfig defaults

struct LiveActivityConfigDefaultTests {
    @Test func defaultLogLevel_isNil() {
        let config = LiveActivityConfig()
        #expect(config.logLevel == nil)
    }

    @Test func defaultRegistrations_isEmpty() {
        let config = LiveActivityConfig()
        #expect(config.registrations.isEmpty)
    }

    @Test func initWithLogLevel_setsLogLevel() {
        let config = LiveActivityConfig(logLevel: .debug)
        #expect(config.logLevel == .debug)
    }
}

// MARK: - LiveActivityConfigBuilder (iOS only)

#if os(iOS)
import ActivityKit
import CioLiveActivities_Attributes

@available(iOS 17.2, *)
private struct TestActivityAttributes: CIOActivityAttribute {
    struct ContentState: Codable, Hashable {
        var progress: Double
    }

    var cioInstanceId: String
}

@available(iOS 17.2, *)
private struct AnotherActivityAttributes: CIOActivityAttribute {
    struct ContentState: Codable, Hashable {
        var label: String
    }

    var cioInstanceId: String
}

@available(iOS 16.2, *)
private struct PlainActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {}
}

struct LiveActivityConfigBuilderTests {
    @Test func defaultBuilder_hasNoRegistrations() {
        let config = LiveActivityConfigBuilder().build()
        #expect(config.registrations.isEmpty)
    }

    @Test func logLevelFluent_setsLogLevel() {
        let config = LiveActivityConfigBuilder()
            .logLevel(.error)
            .build()
        #expect(config.logLevel == .error)
    }

    @Test func register_addsOneRegistration() {
        guard #available(iOS 17.2, *) else { return }
        let config = LiveActivityConfigBuilder()
            .register(TestActivityAttributes.self, identifier: "com.test.activity")
            .build()
        #expect(config.registrations.count == 1)
    }

    @Test func register_setsCorrectActivityIdentifier() {
        guard #available(iOS 17.2, *) else { return }
        let config = LiveActivityConfigBuilder()
            .register(TestActivityAttributes.self, identifier: "com.test.activity")
            .build()
        #expect(config.registrations[0].activityIdentifier == "com.test.activity")
    }

    @Test func registerMultiple_addsAllRegistrations() {
        guard #available(iOS 17.2, *) else { return }
        let config = LiveActivityConfigBuilder()
            .register(TestActivityAttributes.self, identifier: "com.test.activity")
            .register(AnotherActivityAttributes.self, identifier: "com.test.another")
            .build()
        #expect(config.registrations.count == 2)
    }

    @Test func registerMultiple_preservesDistinctIdentifiers() {
        guard #available(iOS 17.2, *) else { return }
        let config = LiveActivityConfigBuilder()
            .register(TestActivityAttributes.self, identifier: "com.test.activity")
            .register(AnotherActivityAttributes.self, identifier: "com.test.another")
            .build()
        let ids = Set(config.registrations.map(\.activityIdentifier))
        #expect(ids.contains("com.test.activity"))
        #expect(ids.contains("com.test.another"))
    }

    /// Customer.io can start only a type whose push-to-start token is observed. An app's own generic
    /// helper picks the `ActivityAttributes` overload, whatever the type is.
    @Test func register_throughGenericHelper_observesPushToStartOnlyForCIOActivityAttribute() {
        guard #available(iOS 17.2, *) else { return }
        func register<T: ActivityAttributes>(_ type: T.Type) -> Bool {
            LiveActivityConfigBuilder().register(type, identifier: "com.test.activity").build().registrations[0].observesPushToStart
        }

        #expect(register(TestActivityAttributes.self))
        #expect(!register(PlainActivityAttributes.self))
    }

    @Test func builderIsValueType_mutationsDoNotAlias() {
        let base = LiveActivityConfigBuilder()
        let withLog = base.logLevel(.debug)
        let baseConfig = base.build()
        let withLogConfig = withLog.build()
        #expect(baseConfig.logLevel == nil)
        #expect(withLogConfig.logLevel == .debug)
    }
}
#endif
