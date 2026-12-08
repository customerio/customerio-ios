// swiftlint:disable file_length
import CioInternalCommon
import Foundation

/// In-app messaging state, updated by dispatching actions through the store's reducer.
struct InAppMessageState: Equatable, CustomStringConvertible {
    let siteId: String
    /// Public `pk_` key the SDK is set up with, if any. Requests send it instead of `siteId`.
    let publicKey: String?
    let dataCenter: String
    let environment: GistEnvironment
    let colorScheme: ColorScheme
    let pollInterval: Double
    let userId: String?
    let anonymousId: String?
    /// Separates queue requests made before and after logout, even for the same user.
    let queueFetchGeneration: Int
    let currentRoute: String?
    let useSse: Bool
    let modalMessageState: ModalMessageState
    let embeddedMessagesState: EmbeddedMessagesState
    let messagesInQueue: Set<Message>
    let inboxMessages: [InboxMessage] // Array allows all-properties equality to work
    let shownMessageQueueIds: Set<String>
    /// Inbox deletion tombstones prevent stale polls from resurrecting deleted rows. Filter them
    /// from incoming messages, and prune once the server no longer returns them.
    /// Internal-only: not part of equality / public API.
    let deletedInboxMessageIds: Set<String>
    /// Deletes the server rejected, hidden but not tombstoned and retried after the next successful queue fetch while listed. Not part of equality.
    let failedInboxDeletes: [String: FailedInboxDelete]

    init(
        siteId: String = "",
        publicKey: String? = nil,
        dataCenter: String = "",
        environment: GistEnvironment = .production,
        colorScheme: ColorScheme = .auto,
        pollInterval: Double = 600,
        userId: String? = nil,
        anonymousId: String? = nil,
        currentRoute: String? = nil,
        useSse: Bool = false,
        modalMessageState: ModalMessageState = .initial,
        embeddedMessagesState: EmbeddedMessagesState = EmbeddedMessagesState(),
        messagesInQueue: Set<Message> = [],
        inboxMessages: [InboxMessage] = [],
        shownMessageQueueIds: Set<String> = [],
        deletedInboxMessageIds: Set<String> = [],
        failedInboxDeletes: [String: FailedInboxDelete] = [:],
        queueFetchGeneration: Int = 0
    ) {
        self.siteId = siteId
        self.publicKey = publicKey
        self.dataCenter = dataCenter
        self.environment = environment
        self.colorScheme = colorScheme
        self.pollInterval = pollInterval
        self.userId = userId
        self.anonymousId = anonymousId
        self.queueFetchGeneration = queueFetchGeneration
        self.currentRoute = currentRoute
        self.useSse = useSse
        self.modalMessageState = modalMessageState
        self.embeddedMessagesState = embeddedMessagesState
        self.messagesInQueue = messagesInQueue
        self.inboxMessages = inboxMessages
        self.shownMessageQueueIds = shownMessageQueueIds
        self.deletedInboxMessageIds = deletedInboxMessageIds
        self.failedInboxDeletes = failedInboxDeletes
    }

    /// Copies the state, replacing the supplied properties.
    func copy(
        colorScheme: ColorScheme? = nil,
        pollInterval: Double? = nil,
        userId: String? = nil,
        anonymousId: String? = nil,
        currentRoute: String? = nil,
        useSse: Bool? = nil,
        modalMessageState: ModalMessageState? = nil,
        embeddedMessagesState: EmbeddedMessagesState? = nil,
        messagesInQueue: Set<Message>? = nil,
        inboxMessages: [InboxMessage]? = nil,
        shownMessageQueueIds: Set<String>? = nil,
        deletedInboxMessageIds: Set<String>? = nil,
        failedInboxDeletes: [String: FailedInboxDelete]? = nil
    ) -> InAppMessageState {
        InAppMessageState(
            siteId: siteId,
            publicKey: publicKey,
            dataCenter: dataCenter,
            environment: environment,
            colorScheme: colorScheme ?? self.colorScheme,
            pollInterval: pollInterval ?? self.pollInterval,
            userId: userId ?? self.userId,
            anonymousId: anonymousId ?? self.anonymousId,
            currentRoute: currentRoute ?? self.currentRoute,
            useSse: useSse ?? self.useSse,
            modalMessageState: modalMessageState ?? self.modalMessageState,
            embeddedMessagesState: embeddedMessagesState ?? self.embeddedMessagesState,
            messagesInQueue: messagesInQueue ?? self.messagesInQueue,
            inboxMessages: inboxMessages ?? self.inboxMessages,
            shownMessageQueueIds: shownMessageQueueIds ?? self.shownMessageQueueIds,
            deletedInboxMessageIds: deletedInboxMessageIds ?? self.deletedInboxMessageIds,
            failedInboxDeletes: failedInboxDeletes ?? self.failedInboxDeletes,
            queueFetchGeneration: queueFetchGeneration
        )
    }

    static func == (lhs: InAppMessageState, rhs: InAppMessageState) -> Bool {
        lhs.siteId == rhs.siteId &&
            lhs.publicKey == rhs.publicKey &&
            lhs.dataCenter == rhs.dataCenter &&
            lhs.environment == rhs.environment &&
            lhs.colorScheme == rhs.colorScheme &&
            lhs.pollInterval == rhs.pollInterval &&
            lhs.userId == rhs.userId &&
            lhs.anonymousId == rhs.anonymousId &&
            lhs.queueFetchGeneration == rhs.queueFetchGeneration &&
            lhs.currentRoute == rhs.currentRoute &&
            lhs.useSse == rhs.useSse &&
            lhs.modalMessageState == rhs.modalMessageState &&
            lhs.messagesInQueue == rhs.messagesInQueue &&
            lhs.inboxMessages == rhs.inboxMessages &&
            lhs.shownMessageQueueIds == rhs.shownMessageQueueIds
    }

    var description: String {
        """
        InAppMessagingState(
            siteId: '\(siteId)',
            dataCenter: '\(dataCenter)',
            environment: \(environment),
            colorScheme: \(colorScheme),
            pollInterval: \(pollInterval),
            userId: \(String(describing: userId)),
            anonymousId: \(String(describing: anonymousId)),
            queueFetchGeneration: \(queueFetchGeneration),
            currentRoute: \(String(describing: currentRoute)),
            useSse: \(String(describing: useSse)),
            modalMessageState: \(modalMessageState),
            embeddedMessagesState: \(embeddedMessagesState),
            messagesInQueue: \(messagesInQueue.map(\.describeForLogs)),
            inboxMessages: \(inboxMessages.map(\.describeForLogs)),
            shownMessageQueueIds: \(shownMessageQueueIds)
        )
        """
    }

    // MARK: - SSE Eligibility

    /// Returns true if user is identified (has a non-empty userId).
    /// Anonymous users (only anonymousId) are not eligible for SSE.
    var isUserIdentified: Bool {
        guard let userId = userId else { return false }
        return !userId.isEmpty
    }

    /// Returns true if SSE should be used for real-time message delivery.
    /// SSE requires both: SSE flag enabled AND user is identified.
    /// Anonymous users always use polling even if SSE flag is enabled.
    var shouldUseSse: Bool {
        useSse && isUserIdentified
    }
}

extension InAppMessageState {
    /// Returns a dictionary of differences between the previous state and the current state.
    /// It is useful for logging and debugging purposes.
    static func changes(from previousState: InAppMessageState, to currentState: InAppMessageState) -> [String: Any] {
        var diffs: [String: Any] = [:]

        // Helper function to put a key-value pair in diffs if the value is different in current state.
        func putIfDifferent<T: Equatable>(_ keyPath: KeyPath<InAppMessageState, T>, as key: String) {
            if previousState[keyPath: keyPath] != currentState[keyPath: keyPath] {
                diffs[key] = currentState[keyPath: keyPath]
            }
        }

        // Put all the properties from InAppMessageState here to compare them.

        putIfDifferent(\.siteId, as: "siteId")
        putIfDifferent(\.dataCenter, as: "dataCenter")
        putIfDifferent(\.environment, as: "environment")
        putIfDifferent(\.colorScheme, as: "colorScheme")
        putIfDifferent(\.pollInterval, as: "pollInterval")
        putIfDifferent(\.userId, as: "userId")
        putIfDifferent(\.anonymousId, as: "anonymousId")
        putIfDifferent(\.queueFetchGeneration, as: "queueFetchGeneration")
        putIfDifferent(\.currentRoute, as: "currentRoute")
        putIfDifferent(\.useSse, as: "useSse")
        putIfDifferent(\.modalMessageState, as: "currentMessageState")
        putIfDifferent(\.embeddedMessagesState, as: "embeddedMessagesState")
        putIfDifferent(\.messagesInQueue, as: "messagesInQueue")
        putIfDifferent(\.inboxMessages, as: "inboxMessages") // Array equality compares all properties
        putIfDifferent(\.shownMessageQueueIds, as: "shownMessageQueueIds")

        return diffs
    }

    func updateEmbeddedMessage(
        queueId: String,
        newState: InlineMessageState,
        shownMessageQueueIds: Set<String>,
        messagesInQueue: Set<Message>? = nil
    ) -> InAppMessageState {
        var updatedEmbeddedMessages = embeddedMessagesState
        updatedEmbeddedMessages.updateState(forQueueId: queueId, to: newState)

        return copy(
            embeddedMessagesState: updatedEmbeddedMessages,
            messagesInQueue: messagesInQueue ?? self.messagesInQueue,
            shownMessageQueueIds: shownMessageQueueIds
        )
    }
}

/// An inbox delete the server rejected, kept with its message so it can be restored.
struct FailedInboxDelete: Equatable {
    static let maxRetries = 3

    let message: InboxMessage
    let retries: Int
    var inFlight = false
}

/// Modal message lifecycle from loading through display and dismissal.
enum ModalMessageState: Equatable, CustomStringConvertible {
    case initial
    case loading(message: Message)
    case displayed(message: Message)
    case dismissed(message: Message)

    static func == (lhs: ModalMessageState, rhs: ModalMessageState) -> Bool {
        switch (lhs, rhs) {
        case (.initial, .initial):
            return true
        case (.loading(let lhsMessage), .loading(let rhsMessage)),
             (.displayed(let lhsMessage), .displayed(let rhsMessage)),
             (.dismissed(let lhsMessage), .dismissed(let rhsMessage)):
            return lhsMessage == rhsMessage
        default:
            return false
        }
    }

    var description: String {
        switch self {
        case .initial:
            return "Initial"
        case .loading(let message):
            return "Loading(\(message.describeForLogs))"
        case .displayed(let message):
            return "Displayed(\(message.describeForLogs))"
        case .dismissed(let message):
            return "Dismissed(\(message.describeForLogs))"
        }
    }
}

/// Inline message lifecycle from readiness to embedding and dismissal.
enum InlineMessageState: Equatable, CustomStringConvertible, Hashable {
    case readyToEmbed(message: Message, elementId: String)
    case embedded(message: Message, elementId: String)
    case dismissed(message: Message)

    static func == (lhs: InlineMessageState, rhs: InlineMessageState) -> Bool {
        switch (lhs, rhs) {
        case (.readyToEmbed(let lhsMessage, let lhsElementId), .readyToEmbed(let rhsMessage, let rhsElementId)):
            return lhsMessage.queueId == rhsMessage.queueId && lhsElementId == rhsElementId
        case (.embedded(let lhsMessage, let lhsElementId), .embedded(let rhsMessage, let rhsElementId)):
            return lhsMessage.queueId == rhsMessage.queueId && lhsElementId == rhsElementId
        case (.dismissed(let lhsMessage), .dismissed(let rhsMessage)):
            return lhsMessage.queueId == rhsMessage.queueId
        default:
            return false
        }
    }

    var description: String {
        switch self {
        case .readyToEmbed(let message, let elementId):
            return "ReadyToEmbed(message: \(message.describeForLogs), elementId: \(elementId))"
        case .embedded(let message, _):
            return "Embedded(\(message.describeForLogs))"
        case .dismissed(let message):
            return "Dismissed(\(message.describeForLogs))"
        }
    }

    func hash(into hasher: inout Hasher) {
        switch self {
        case .readyToEmbed(let message, let elementId):
            hasher.combine(message.queueId)
            hasher.combine(elementId)
        case .embedded(let message, _),
             .dismissed(let message):
            hasher.combine(message.queueId)
        }
    }
}

/// In Swift, comparing enum cases with associated values directly can be cumbersome.
/// This extension simplifies access to `Message` associated with each state and
/// provides boolean properties that make it easy to check whether a `MessageState`
/// is currently in a specific state (e.g., loading, displayed, embedded, or dismissed).
extension ModalMessageState {
    var message: Message? {
        switch self {
        case .initial:
            return nil
        case .loading(let message),
             .displayed(let message),
             .dismissed(let message):
            return message
        }
    }

    /// Returns the message associated with the state only if the state is `loading` or `displayed`.
    var activeModalMessage: Message? {
        switch self {
        case .initial,
             .dismissed:
            return nil
        case .loading(let message),
             .displayed(let message):
            return message
        }
    }

    var isLoading: Bool {
        if case .loading = self {
            return true
        }
        return false
    }

    var isDisplayed: Bool {
        if case .displayed = self {
            return true
        }
        return false
    }

    var isDismissed: Bool {
        if case .dismissed = self {
            return true
        }
        return false
    }
}

extension InlineMessageState {
    var message: Message? {
        switch self {
        case .readyToEmbed(let message, _),
             .embedded(let message, _):
            return message
        case .dismissed(let message):
            return message
        }
    }

    var elementId: String? {
        switch self {
        case .readyToEmbed(_, let elementId),
             .embedded(_, let elementId):
            return elementId
        case .dismissed(let message):
            return message.elementId
        }
    }

    var isDismissed: Bool {
        if case .dismissed = self {
            return true
        }
        return false
    }

    var isEmbedded: Bool {
        if case .embedded = self {
            return true
        }
        return false
    }
}

struct EmbeddedMessagesState: Equatable {
    private var messagesByElementId: [String: InlineMessageState] = [:] // Maps elementId -> InLineMessageState

    // Add or update a message
    mutating func add(message: Message, elementId: String) {
        let state = InlineMessageState.readyToEmbed(message: message, elementId: elementId)
        messagesByElementId[elementId] = state
    }

    // Fetch the current message for an elementId
    func getMessage(forElementId elementId: String) -> InlineMessageState? {
        messagesByElementId[elementId]
    }

    // Fetch all messages for debugging or iteration
    func allMessages() -> [InlineMessageState] {
        Array(messagesByElementId.values)
    }

    // Conformance to Equatable
    static func == (lhs: EmbeddedMessagesState, rhs: EmbeddedMessagesState) -> Bool {
        lhs.messagesByElementId == rhs.messagesByElementId
    }
}

extension EmbeddedMessagesState {
    // Update the state of an existing message by queueId
    mutating func updateState(forQueueId queueId: String, to newState: InlineMessageState) {
        guard let (elementId, _) = messagesByElementId.first(where: { $0.value.message?.queueId == queueId }) else {
            return
        }
        messagesByElementId[elementId] = newState
    }
}

// swiftlint:enable file_length
