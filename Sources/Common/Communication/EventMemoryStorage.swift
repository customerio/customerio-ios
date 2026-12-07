import Foundation

public protocol EventCache: AutoMockable {
    func addEvent(event: AnyEventRepresentable) async
    func storeEvents(_ events: [AnyEventRepresentable], forKey key: String) async
    func getEvent(_ key: String) async -> [AnyEventRepresentable]
    func removeAllEventsForKey(_ key: String) async
}
