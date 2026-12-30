import Foundation

/// Represents an action that can be dispatched to InAppMessage store.
/// It acts like a sealed class, so that only the cases defined here can be used with InAppMessage store.
enum InAppMessageAction: Equatable {
    case initialize(siteId: String, dataCenter: String, environment: GistEnvironment, colorScheme: ColorScheme = .auto, publicKey: String? = nil)
    case setColorScheme(colorScheme: ColorScheme)
    case setPollingInterval(interval: Double)
    case setSseEnabled(enabled: Bool)
    case setUserIdentifier(user: String)
    case setAnonymousIdentifier(anonymousId: String)
    case setPageRoute(route: String)
    /// `streamKey` is the identity of the SSE stream that delivered the messages; nil for any other source.
    case processMessageQueue(messages: [Message], streamKey: QueueFetchKey? = nil)
    /// Checks the messages already queued again, read from the state in the same store turn. Carries no messages, so
    /// it can never replace a newer queue (or another user's) with an older snapshot.
    case reprocessMessageQueue
    /// `streamKey` is the identity of the SSE stream that delivered the messages; nil for any other source.
    /// `expectedSseRevision` is the `sseInboxRevision` a queue response applies at, the one when it was sent; nil is an SSE snapshot, which advances it.
    /// `fromCache` is a 304 replaying the cached queue body, which leaves out inbox deletes the server accepted.
    case processInboxMessages(messages: [InboxMessage], streamKey: QueueFetchKey? = nil, expectedSseRevision: Int? = nil, fromCache: Bool = false)
    case restoreInboxMessage(message: InboxMessage)
    case recordFailedInboxDelete(failedDelete: FailedInboxDelete)
    case retryFailedInboxDeletes
    case inboxDeleteRetrySucceeded(queueId: String)
    case clearMessageQueue
    case messageDisplayChanged
    case loadMessage(message: Message)
    /// Lets go of a modal that hasn't been shown. It stays in the queue and the host app gets no dismissed event.
    case cancelLoadingMessage(message: Message)
    case embedMessages(messages: [Message])
    case displayMessage(message: Message)
    case dismissMessage(message: Message, shouldLog: Bool = true, viaCloseAction: Bool = true)
    case reportError(message: String)
    case engineAction(action: EngineAction)
    case inboxAction(action: InboxAction)
    /// Marks each message opened through `updateOpened`, all in one store turn, only if the store
    /// still serves `fetchKey`'s profile. One turn means no reset or queue refresh can land between
    /// the profile check and the marks, or between two marks.
    case markInboxMessagesOpened(messages: [InboxMessage], fetchKey: QueueFetchKey)
    case resetState

    /// Represents an action that can be dispatched to InAppMessage store.
    /// It only contains actions that are related to Gist engine view.
    enum EngineAction: Equatable, CustomStringConvertible {
        case tap(message: Message, route: String, name: String, action: String)
        case messageLoadingFailed(message: Message, error: InAppMessageError)

        /// The store logs every action. A reserved link can carry profile values, so only its kind and name are shown;
        /// the renderer can also pass the link itself as `name`.
        var description: String {
            switch self {
            case .tap(let message, let route, let name, let action):
                if let reservedAction = ReservedAction(action: action) {
                    return "tap(message: \(message), route: \(route), action: reserved \(reservedAction.describeForLogs))"
                }
                return "tap(message: \(message), route: \(route), name: \(name), action: \(action))"
            case .messageLoadingFailed(let message, let error):
                return "messageLoadingFailed(message: \(message), error: \(error))"
            }
        }
    }

    /// Represents an action that can be dispatched to InAppMessage store.
    /// It only contains actions that are related to inbox messages.
    enum InboxAction: Equatable {
        case updateOpened(message: InboxMessage, opened: Bool)
        case deleteMessage(message: InboxMessage)
        case trackClicked(message: InboxMessage, actionName: String?, actionValue: String?)

        /// The message associated with this inbox action
        var message: InboxMessage {
            switch self {
            case .updateOpened(let message, _):
                return message
            case .deleteMessage(let message):
                return message
            case .trackClicked(let message, _, _):
                return message
            }
        }
    }

    // swiftlint:disable cyclomatic_complexity function_body_length
    static func == (lhs: InAppMessageAction, rhs: InAppMessageAction) -> Bool {
        switch (lhs, rhs) {
        case (.initialize(let lhsSiteId, let lhsDataCenter, let lhsEnvironment, let lhsColorScheme, let lhsPublicKey), .initialize(let rhsSiteId, let rhsDataCenter, let rhsEnvironment, let rhsColorScheme, let rhsPublicKey)):
            return lhsSiteId == rhsSiteId && lhsDataCenter == rhsDataCenter && lhsEnvironment == rhsEnvironment && lhsColorScheme == rhsColorScheme && lhsPublicKey == rhsPublicKey

        case (.setColorScheme(let lhsColorScheme), .setColorScheme(let rhsColorScheme)):
            return lhsColorScheme == rhsColorScheme

        case (.setPollingInterval(let lhsInterval), .setPollingInterval(let rhsInterval)):
            return lhsInterval == rhsInterval

        case (.setSseEnabled(let lhsEnabled), .setSseEnabled(let rhsEnabled)):
            return lhsEnabled == rhsEnabled

        case (.setUserIdentifier(let lhsUser), .setUserIdentifier(let rhsUser)):
            return lhsUser == rhsUser

        case (.setAnonymousIdentifier(let lhsAnonymousId), .setAnonymousIdentifier(let rhsAnonymousId)):
            return lhsAnonymousId == rhsAnonymousId

        case (.setPageRoute(let lhsRoute), .setPageRoute(let rhsRoute)):
            return lhsRoute == rhsRoute

        case (.processMessageQueue(let lhsMessages, let lhsStreamKey), .processMessageQueue(let rhsMessages, let rhsStreamKey)):
            return lhsMessages == rhsMessages && lhsStreamKey == rhsStreamKey

        case (.processInboxMessages(let lhsMessages, let lhsStreamKey, let lhsRevision, let lhsFromCache), .processInboxMessages(let rhsMessages, let rhsStreamKey, let rhsRevision, let rhsFromCache)):
            return lhsMessages == rhsMessages && lhsStreamKey == rhsStreamKey && lhsRevision == rhsRevision && lhsFromCache == rhsFromCache

        case (.restoreInboxMessage(let lhsMessage), .restoreInboxMessage(let rhsMessage)):
            return lhsMessage == rhsMessage

        case (.recordFailedInboxDelete(let lhsFailedDelete), .recordFailedInboxDelete(let rhsFailedDelete)):
            return lhsFailedDelete == rhsFailedDelete

        case (.retryFailedInboxDeletes, .retryFailedInboxDeletes):
            return true

        case (.inboxDeleteRetrySucceeded(let lhsQueueId), .inboxDeleteRetrySucceeded(let rhsQueueId)):
            return lhsQueueId == rhsQueueId

        case (.clearMessageQueue, .clearMessageQueue), (.messageDisplayChanged, .messageDisplayChanged):
            return true

        case (.reprocessMessageQueue, .reprocessMessageQueue):
            return true

        case (.loadMessage(let lhsMessage), .loadMessage(let rhsMessage)):
            return lhsMessage == rhsMessage

        case (.cancelLoadingMessage(let lhsMessage), .cancelLoadingMessage(let rhsMessage)):
            return lhsMessage == rhsMessage

        case (.embedMessages(let lhsMessages), .embedMessages(let rhsMessages)):
            return lhsMessages == rhsMessages

        case (.displayMessage(let lhsMessage), .displayMessage(let rhsMessage)):
            return lhsMessage == rhsMessage

        case (.dismissMessage(let lhsMessage, let lhsShouldLog, let lhsViaCloseAction), .dismissMessage(let rhsMessage, let rhsShouldLog, let rhsViaCloseAction)):
            return lhsMessage == rhsMessage && lhsShouldLog == rhsShouldLog && lhsViaCloseAction == rhsViaCloseAction

        case (.reportError(let lhsMessage), .reportError(let rhsMessage)):
            return lhsMessage == rhsMessage

        case (.engineAction(let lhsAction), .engineAction(let rhsAction)):
            return lhsAction == rhsAction

        case (.inboxAction(let lhsAction), .inboxAction(let rhsAction)):
            return lhsAction == rhsAction

        case (.markInboxMessagesOpened(let lhsMessages, let lhsKey), .markInboxMessagesOpened(let rhsMessages, let rhsKey)):
            return lhsMessages == rhsMessages && lhsKey == rhsKey

        case (.resetState, .resetState):
            return true

        default:
            return false
        }
    }
    // swiftlint:enable cyclomatic_complexity function_body_length
}

extension InAppMessageAction {
    /// The identity of the SSE stream that delivered this action, or nil when it didn't come from one.
    var streamKey: QueueFetchKey? {
        switch self {
        case .processMessageQueue(_, let streamKey), .processInboxMessages(_, let streamKey, _, _):
            return streamKey
        default:
            return nil
        }
    }

    /// Whether an SSE stream opened for another identity than `state`'s delivered this action: another user, or the
    /// same one before a logout. Checked the way `QueueManager.cacheSseMessages` checks the cache write.
    func isFromPreviousIdentity(_ state: InAppMessageState) -> Bool {
        guard let streamKey else { return false }
        return QueueFetchKey(state: state) != streamKey
    }

    /// Determines whether the message should be tracked viewed and added to `shownMessageQueueIds` or not.
    ///
    /// - Returns: `true` if the message is non-persistent in `displayMessage` case or if it's persistent and
    ///   meets the conditions in `dismissMessage` case, otherwise `false`.
    var shouldMarkMessageAsShown: Bool {
        switch self {
        case .displayMessage(let message):
            // Mark the message as shown if it's not persistent
            return message.gistProperties.persistent != true

        case .dismissMessage(let message, let shouldLog, let viaCloseAction):
            // Mark the message as shown if it's persistent and should be logged and dismissed via close action only
            return message.gistProperties.persistent == true && shouldLog && viaCloseAction

        default:
            return false
        }
    }
}

/// An inbox delete the server rejected, kept with its message so it can be restored.
struct FailedInboxDelete: Equatable {
    static let maxRetries = 3

    let message: InboxMessage
    let retries: Int
    var inFlight = false
}
