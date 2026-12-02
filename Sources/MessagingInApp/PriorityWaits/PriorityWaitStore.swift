import CioInternalCommon
import Foundation

/// Everything the device keeps for priority waits.
///
/// Stored as JSON that later SDK versions read back, so a field added later has to be optional: a
/// missing required field makes the whole stored value unreadable.
struct PriorityWaitState: Codable, Equatable {
    /// The most queue ids `startedShowingQueueIds` keeps. Gist sends at most 100 queue messages
    /// plus broadcasts, so this holds every showing one response can carry, with room to spare.
    static let maxStartedShowings = 200

    /// The waits of the last 200 or 304 the SDK accepted.
    var waits: PriorityWaits = .none
    /// When a message last started displaying while nobody was identified; `nil` until one has.
    var anonymousClock: Date?
    /// When a message last started displaying while someone was identified; `nil` until one has.
    var identifiedClock: Date?
    /// The queue ids whose showing has started and not ended, oldest first, so a message coming
    /// back within its showing can be told apart from a new one.
    var startedShowingQueueIds: [String] = []
}

/// Keeps what the priority-wait rule needs across launches: the workspace's waits, the device's
/// two clocks and the showings that have started. None of it belongs to one person, so all of it
/// survives identify, logout and `CustomerIO.reset()`.
protocol PriorityWaitStore: AutoMockable {
    /// Everything stored, read at once so one decision sees one consistent state.
    var state: PriorityWaitState { get }

    /// Replaces the stored waits.
    func setWaits(_ waits: PriorityWaits)

    /// Sets the identified clock when `identified`, and the anonymous clock otherwise.
    func setClock(_ date: Date, identified: Bool)

    /// Records that the showing of `queueId` has started. Recording a queue id already kept makes
    /// it the newest, and past `PriorityWaitState.maxStartedShowings` the oldest is dropped.
    func recordShowingStarted(queueId: String)

    /// Forgets the showing of `queueId` once it has ended, so its next display is a new showing.
    func endShowing(queueId: String)
}

// sourcery: InjectRegisterShared = "PriorityWaitStore"
// sourcery: InjectSingleton
/// Stores the state as one value under one key, which nothing that resets the SDK removes.
/// Writing one encoded value keeps every field exact, 0 included.
class PriorityWaitStoreImpl: PriorityWaitStore {
    private let keyValueStorage: SharedKeyValueStorage
    private let logger: Logger
    // A lock rather than an actor: a queue response's waits are stored just before its messages
    // are handed to the store, and the rule reads them in the middle of a store pass, so both need
    // synchronous access. It also keeps each read-modify-write whole.
    private let lock = NSLock()

    init(keyValueStorage: SharedKeyValueStorage, logger: Logger) {
        self.keyValueStorage = keyValueStorage
        self.logger = logger
    }

    var state: PriorityWaitState {
        lock.withLock { load() }
    }

    func setWaits(_ waits: PriorityWaits) {
        update { $0.waits = waits }
    }

    func setClock(_ date: Date, identified: Bool) {
        update { state in
            if identified {
                state.identifiedClock = date
            } else {
                state.anonymousClock = date
            }
        }
    }

    func recordShowingStarted(queueId: String) {
        update { state in
            state.startedShowingQueueIds.removeAll { $0 == queueId }
            state.startedShowingQueueIds.append(queueId)

            let overflow = state.startedShowingQueueIds.count - PriorityWaitState.maxStartedShowings
            if overflow > 0 {
                state.startedShowingQueueIds.removeFirst(overflow)
            }
        }
    }

    func endShowing(queueId: String) {
        update { $0.startedShowingQueueIds.removeAll { $0 == queueId } }
    }

    private func update(_ change: (inout PriorityWaitState) -> Void) {
        lock.withLock {
            var state = load()
            change(&state)
            save(state)
        }
    }

    private func load() -> PriorityWaitState {
        guard let data = keyValueStorage.data(.inAppPriorityWaitState) else {
            return PriorityWaitState()
        }

        do {
            return try JSONDecoder().decode(PriorityWaitState.self, from: data)
        } catch {
            logger.logWithModuleTag("Stored priority waits and clocks can't be read, so they start again unset: \(error)", level: .error)
            return PriorityWaitState()
        }
    }

    private func save(_ state: PriorityWaitState) {
        do {
            try keyValueStorage.setData(JSONEncoder().encode(state), forKey: .inAppPriorityWaitState)
        } catch {
            logger.logWithModuleTag("Failed to store priority waits: \(error)", level: .error)
        }
    }
}
