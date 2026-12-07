import Foundation

// Stores the settings that override behavior of the Customer.io SDK in the app.
public class CioSettingsManager {
    private let keyValueStorage: KeyValueStore = .init()

    public init() {}

    public var appSetSettings: CioSettings? {
        get {
            keyValueStorage.cioSettings
        }
        set {
            keyValueStorage.cioSettings = newValue
        }
    }
}
