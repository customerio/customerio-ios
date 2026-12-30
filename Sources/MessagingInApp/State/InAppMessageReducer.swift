import CioInternalCommon
import Foundation

/// Returns a reducer function after wrapping it in a logging function.
/// The wrapper function logs the action and state before and after the reducer is called.
/// Also, it ensures that the action is of type InAppMessageAction and utilizes custom defined types instead
/// of referring to ReSwift's Action type directly.
func inAppMessageReducer(logger: Logger) -> InAppMessageReducer {
    { action, state in
        let currentState = state ?? InAppMessageState()
        logger.logWithModuleTag("Action received: \(action) with current state: \(currentState)", level: .debug)
        let result = reducer(action: action, state: currentState)

        let changes = InAppMessageState.changes(from: currentState, to: result)
        if !changes.isEmpty {
            logger.logWithModuleTag("State changes after action '\(action)': \(changes)", level: .debug)
        } else {
            logger.logWithModuleTag("No state changes after action '\(action)'", level: .debug)
        }

        return result
    }
}

// swiftlint:disable cyclomatic_complexity function_body_length
/// Reducer function implementation for managing InAppMessageState based on the action received.
private func reducer(action: InAppMessageAction, state: InAppMessageState) -> InAppMessageState {
    // An SSE delivery can land after a reset, since `dispatch` runs each action in its own task; it is the previous identity's.
    if action.isFromPreviousIdentity(state) { return state }

    switch action {
    case .initialize(let siteId, let dataCenter, let environment, let colorScheme, let publicKey):
        return InAppMessageState(siteId: siteId, publicKey: publicKey, dataCenter: dataCenter, environment: environment, colorScheme: colorScheme)

    case .setColorScheme(let colorScheme):
        return state.copy(colorScheme: colorScheme)

    case .setPollingInterval(let interval):
        return state.copy(pollInterval: interval)

    case .setSseEnabled(let enabled):
        return state.copy(useSse: enabled)

    case .setUserIdentifier(let user):
        return state.copy(userId: user)

    case .setAnonymousIdentifier(let anonymousId):
        return state.copy(anonymousId: anonymousId)

    case .setPageRoute(let route):
        return state.copy(currentRoute: route)

    case .processMessageQueue(let messages, _):
        return state.copy(messagesInQueue: Set(messages))

    case .processInboxMessages(let messages, _, let expectedSseRevision, let fromCache):
        // A queue response requested before the latest SSE inbox snapshot is older than it, a 204 included.
        if let expectedSseRevision, expectedSseRevision != state.sseInboxRevision { return state }
        // Already deduplicated/sorted by middleware.
        //
        // Dismiss-resurrection guard: a poll's `/queue` response can still contain a message the user
        // just deleted (eventual consistency / cached queue). Replacing the whole list with the server
        // response would resurrect that row and keep the overlay chrome visible. So:
        //  1. Filter incoming to exclude any tombstoned or failed-delete id (don't resurrect a deleted message).
        //  2. Prune any tombstone whose id is NOT in the incoming list — the server has caught up, so
        //     the tombstone is no longer needed (and a later, genuinely-new message reusing the id
        //     wouldn't be wrongly suppressed).
        //  Only a NON-EMPTY poll is authoritative enough to prune (step 2): an empty/transient
        //  response carries no "server forgot this id" signal, so keep all tombstones then —
        //  otherwise a later poll re-echoing a dismissed id would resurrect it.
        let incomingIds = Set(messages.map(\.queueId))
        let hiddenIds = state.deletedInboxMessageIds.union(state.failedInboxDeletes.keys)
        let filteredMessages = messages.filter { !hiddenIds.contains($0.queueId) }
        let prunedTombstones: Set<String>
        let failedDeletes: [String: FailedInboxDelete]
        if fromCache {
            // The replayed body leaves out deletes the server accepted, so it can't prune any delete
            prunedTombstones = state.deletedInboxMessageIds
            failedDeletes = state.failedInboxDeletes
        } else if incomingIds.isEmpty {
            // Empty list: nothing left to retry or restore; failed ids become tombstones
            prunedTombstones = hiddenIds
            failedDeletes = [:]
        } else {
            prunedTombstones = state.deletedInboxMessageIds.intersection(incomingIds)
            failedDeletes = state.failedInboxDeletes.filter { incomingIds.contains($0.key) }
        }
        return state.copy(
            inboxMessages: filteredMessages,
            deletedInboxMessageIds: prunedTombstones,
            failedInboxDeletes: failedDeletes,
            sseInboxRevision: expectedSseRevision == nil ? state.sseInboxRevision + 1 : nil
        )

    case .restoreInboxMessage(let message):
        // Undo a delete the server rejected, unless a reset or a newer poll already dropped it
        guard state.failedInboxDeletes[message.queueId] != nil else { return state }
        let restoredMessages = (state.inboxMessages + [message]).sorted { $0.sentAt > $1.sentAt }
        var failedDeletes = state.failedInboxDeletes
        failedDeletes[message.queueId] = nil
        return state.copy(
            inboxMessages: restoredMessages,
            deletedInboxMessageIds: state.deletedInboxMessageIds.subtracting([message.queueId]),
            failedInboxDeletes: failedDeletes
        )

    case .recordFailedInboxDelete(let failedDelete):
        let queueId = failedDelete.message.queueId
        let isPending = failedDelete.retries == 0 ? state.deletedInboxMessageIds.contains(queueId) : state.failedInboxDeletes[queueId] != nil
        guard isPending else { return state }
        var failedDeletes = state.failedInboxDeletes
        failedDeletes[queueId] = failedDelete
        // Out of the tombstones so the cached queue body keeps it for a 304; still hidden above
        return state.copy(deletedInboxMessageIds: state.deletedInboxMessageIds.subtracting([queueId]), failedInboxDeletes: failedDeletes)

    case .retryFailedInboxDeletes:
        return state.copy(failedInboxDeletes: state.failedInboxDeletes.mapValues { FailedInboxDelete(message: $0.message, retries: $0.retries, inFlight: true) })

    case .inboxDeleteRetrySucceeded(let queueId):
        // Ends as a first-try delete does: a tombstone, unless a reset or a newer poll already dropped it
        guard state.failedInboxDeletes[queueId] != nil else { return state }
        var failedDeletes = state.failedInboxDeletes
        failedDeletes[queueId] = nil
        return state.copy(deletedInboxMessageIds: state.deletedInboxMessageIds.union([queueId]), failedInboxDeletes: failedDeletes)

    case .embedMessages(let messages):
        var newEmbeddedMessages = state.embeddedMessagesState
        for message in messages {
            if let elementId = message.elementId {
                newEmbeddedMessages.add(message: message, elementId: elementId)
            }
        }
        return state.copy(embeddedMessagesState: newEmbeddedMessages)

    case .clearMessageQueue:
        return state.copy(messagesInQueue: [])

    case .messageDisplayChanged:
        guard case .loading(let message) = state.modalMessageState else { return state }
        return state.copy(modalMessageState: .initial, cancelledLoadIds: state.cancelledLoadIds.union([message.instanceId]))

    case .loadMessage(let message):
        return state.copy(modalMessageState: .loading(message: message))

    case .cancelLoadingMessage(let message):
        guard state.modalMessageState.isLoading(message) else { return state }
        return state.copy(modalMessageState: .initial, cancelledLoadIds: state.cancelledLoadIds.union([message.instanceId]))

    case .displayMessage(let message):
        guard let queueId = message.queueId else { return state }

        // Update shownMessageQueueIds if the message should be tracked
        let shownMessageQueueIds = action.shouldMarkMessageAsShown
            ? state.shownMessageQueueIds.union([queueId])
            : state.shownMessageQueueIds

        // Remove the message from the queue
        let messagesInQueue = state.messagesInQueue.filter { $0.queueId != queueId }

        if message.isEmbedded {
            // Update embedded message state
            return state.updateEmbeddedMessage(
                queueId: queueId,
                newState: .embedded(message: message, elementId: message.elementId ?? ""),
                shownMessageQueueIds: shownMessageQueueIds,
                messagesInQueue: messagesInQueue
            )
        }

        // Update modal message state
        return state.copy(
            modalMessageState: .displayed(message: message),
            messagesInQueue: messagesInQueue,
            shownMessageQueueIds: shownMessageQueueIds
        )

    case .dismissMessage(let message, _, _):
        let shownMessageQueueIds = action.shouldMarkMessageAsShown && message.queueId != nil
            ? state.shownMessageQueueIds.union([message.queueId!])
            : state.shownMessageQueueIds

        if message.isEmbedded, let queueId = message.queueId {
            // Update embedded message state
            return state.updateEmbeddedMessage(
                queueId: queueId,
                newState: InlineMessageState.dismissed(message: message),
                shownMessageQueueIds: shownMessageQueueIds
            )
        }

        // Update modal message state
        return state.copy(
            modalMessageState: .dismissed(message: message),
            shownMessageQueueIds: shownMessageQueueIds
        )

    case .engineAction(let engineAction):
        switch engineAction {
        case .tap:
            return state
        case .messageLoadingFailed(let message, _):
            // An inline message isn't the modal, so its failure leaves the modal state alone.
            guard !message.isEmbedded else { return state }
            return state.copy(modalMessageState: .dismissed(message: message))
        }

    case .inboxAction(let inboxAction):
        switch inboxAction {
        case .updateOpened(let message, let opened):
            // Update opened status for the matching message
            let updatedMessages = state.inboxMessages.map { inboxMessage in
                if inboxMessage.queueId == message.queueId {
                    return inboxMessage.copy(opened: opened)
                }
                return inboxMessage
            }
            return state.copy(inboxMessages: updatedMessages)

        case .deleteMessage(let message):
            // Remove deleted message from the current list AND tombstone its id so a stale poll
            // response (eventual consistency) can't resurrect it on the next `processInboxMessages`.
            let updatedMessages = state.inboxMessages.filter { inboxMessage in
                inboxMessage.queueId != message.queueId
            }
            let updatedTombstones = state.deletedInboxMessageIds.union([message.queueId])
            return state.copy(inboxMessages: updatedMessages, deletedInboxMessageIds: updatedTombstones)

        case .trackClicked:
            // No state update needed for tracking clicks
            return state
        }

    case .reprocessMessageQueue:
        // Turned into `processMessageQueue` by the queue processor middleware; nothing left to apply.
        return state

    case .reportError:
        return state

    case .markInboxMessagesOpened:
        // Applied by the inbox middleware, which dispatches `updateOpened` for each message.
        return state

    case .resetState:
        return InAppMessageState(
            siteId: state.siteId,
            publicKey: state.publicKey,
            dataCenter: state.dataCenter,
            environment: state.environment,
            colorScheme: state.colorScheme,
            cancelledLoadIds: state.cancelledLoadIds,
            queueFetchGeneration: state.queueFetchGeneration + 1,
            sseInboxRevision: state.sseInboxRevision + 1
        )
    }
}

// swiftlint:enable cyclomatic_complexity function_body_length

extension InAppMessageState {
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
