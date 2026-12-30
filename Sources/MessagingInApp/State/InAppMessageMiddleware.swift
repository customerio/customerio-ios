// swiftlint:disable file_length
import CioInternalCommon
import Foundation

/// Helper function to create middleware for InAppMessage module
/// - Parameter completion: A closure that takes in the necessary parameters to perform the middleware logic
/// - Returns: Middleware function with given completion closure
private func middleware(
    completion: @escaping MiddlewareCompletion
) -> InAppMessageMiddleware {
    { dispatch,
        // swiftlint:disable:next closure_parameter_position
        getState in {
            // swiftlint:disable:next closure_parameter_position
            next in {
                // swiftlint:disable:next closure_parameter_position
                action in
                let getStateOrDefault = { getState() ?? InAppMessageState() }
                completion(dispatch, getStateOrDefault, next, action)
            }
        }
    }
}

func userAuthenticationMiddleware() -> InAppMessageMiddleware {
    middleware { _, getState, next, action in
        let state = getState()

        // Block actions that require valid userId or anonymousId unless at least one is set.
        switch action {
        case .initialize,
             .setColorScheme,
             .messageDisplayChanged,
             .setUserIdentifier,
             .setAnonymousIdentifier,
             .setPageRoute,
             .resetState:
            return next(action)

        default:
            let userId = state.userId
            let anonymousId = state.anonymousId

            // Allow action if either userId or anonymousId is valid
            if let userId = userId, !userId.isBlankOrEmpty() {
                return next(action)
            } else if let anonymousId = anonymousId, !anonymousId.isBlankOrEmpty() {
                return next(action)
            } else {
                return next(.reportError(message: "Blocked action: \(action) because neither userId (\(String(describing: userId))) nor anonymousId (\(String(describing: anonymousId))) is valid"))
            }
        }
    }
}

func routeMatchingMiddleware(logger: Logger) -> InAppMessageMiddleware {
    middleware { dispatch, getState, next, action in
        let state = getState()
        // Check for page rule match if the action is setting new route and either userId or anonymousId is set.
        guard case .setPageRoute(let currentRoute) = action else {
            return next(action)
        }

        // Require either userId or anonymousId to be present
        let hasUserId = state.userId.map { !$0.isBlankOrEmpty() } ?? false
        let hasAnonymousId = state.anonymousId.map { !$0.isBlankOrEmpty() } ?? false
        guard hasUserId || hasAnonymousId else {
            return next(action)
        }

        // Update current route first
        next(action)

        // Check if there is a message displayed and if it has a page rule
        // If the message does not have a page rule, it will continue to be displayed
        // If the message has a page rule, it will be dismissed only if updated route does not match message's page rule
        if let message = state.modalMessageState.activeModalMessage,
           message.doesHavePageRule(),
           !message.doesPageRuleMatch(route: currentRoute) {
            // Dismiss message if the route does not match new route
            logger.logWithModuleTag("Dismissing message: \(message.describeForLogs) because route does not match current route: \(currentRoute)", level: .debug)
            dispatch(.dismissMessage(message: message, shouldLog: false))
        }

        // Process message queue to check if there is a message that matches the new route
        dispatch(.processMessageQueue(messages: Array(state.messagesInQueue)))
    }
}

func modalMessageDisplayStateMiddleware(logger: Logger, threadUtil: ThreadUtil) -> InAppMessageMiddleware {
    middleware { dispatch, getState, next, action in
        let paused = MessagingInAppImplementation.messageDisplayPaused.wrappedValue
        if paused, getState().modalMessageState.isLoading {
            next(.messageDisplayChanged)
        }
        // Read after the cancellation above, so it already counts for this very action.
        let state = getState()

        switch action {
        case .messageDisplayChanged:
            if !paused, !state.messagesInQueue.isEmpty {
                dispatch(.processMessageQueue(messages: Array(state.messagesInQueue)))
            }
            return
        case .displayMessage(let message), .dismissMessage(let message, _, _), .cancelLoadingMessage(let message),
             .engineAction(.messageLoadingFailed(let message, _)):
            if state.cancelledLoadIds.contains(message.instanceId) { return }
        default:
            break
        }

        // A modal can finish loading after it was dismissed, for example by a page rule or a sign-out. Displaying it then
        // would mark it as shown with nothing on screen, and block every later modal.
        if case .displayMessage(let message) = action, !message.isEmbedded, !state.modalMessageState.isLoading(message) {
            logger.logWithModuleTag("Ignoring display of message that is not loading: \(message.describeForLogs), current state: \(state.modalMessageState)", level: .debug)
            return
        }

        // Continue to next middleware if action is not loadMessage
        guard case .loadMessage(let message) = action else {
            return next(action)
        }

        guard !paused else { return }

        // If there is a message currently displayed, block loading new message
        guard !state.modalMessageState.isDisplayed else {
            let currentMessage = state.modalMessageState.message?.describeForLogs ?? "nil"
            return next(.reportError(message: "Blocked loading message: \(message.describeForLogs) because another message is currently displayed or cancelled: \(currentMessage)"))
        }

        logger.logWithModuleTag("Showing message: \(message)", level: .debug)
        // Show message on main thread to avoid unexpected crashes
        threadUtil.runMain {
            let messageManager = ModalMessageManager(state: state, message: message)
            messageManager.showMessage()
        }

        return next(action)
    }
}

private func logMessageView(logger: Logger, logManager: LogManager, state: InAppMessageState, message: Message) {
    logManager.logView(state: state, message: message) { response in
        if case .failure(let error) = response {
            logger.logWithModuleTag("Failed to log message view: \(error) for message: \(message.describeForLogs)", level: .error)
        }
    }
}

func messageMetricsMiddleware(logger: Logger, logManager: LogManager, anonymousMessageManager: AnonymousMessageManager) -> InAppMessageMiddleware {
    middleware { dispatch, getState, next, action in
        let state = getState()
        switch action {
        case .displayMessage(let message):
            // Handle anonymous message tracking
            if message.isAnonymousMessage {
                logger.logWithModuleTag("Anonymous message shown, tracking locally: \(message.describeForLogs)", level: .debug)
                anonymousMessageManager.markMessageAsSeen(messageId: message.messageId)
            }

            // Log message view only if message should be tracked as shown on display action
            if action.shouldMarkMessageAsShown {
                logger.logWithModuleTag("Message shown, logging view for message: \(message.describeForLogs)", level: .debug)
                logMessageView(logger: logger, logManager: logManager, state: state, message: message)
            } else {
                logger.logWithModuleTag("Persistent message shown, not logging view for message: \(message.describeForLogs)", level: .debug)
            }

        case .dismissMessage(let message, let shouldLog, let viaCloseAction):
            // Handle anonymous message dismissal tracking
            if message.isAnonymousMessage, shouldLog {
                logger.logWithModuleTag("Anonymous message dismissed, tracking locally: \(message.describeForLogs)", level: .debug)
                anonymousMessageManager.markMessageAsDismissed(messageId: message.messageId)
            }

            // Log message close only if message should be tracked as shown on dismiss action
            if action.shouldMarkMessageAsShown {
                logger.logWithModuleTag("Persistent message dismissed, logging view for message: \(message.describeForLogs), shouldLog: \(shouldLog), viaCloseAction: \(viaCloseAction)", level: .debug)
                logMessageView(logger: logger, logManager: logManager, state: state, message: message)
            } else {
                logger.logWithModuleTag("Message dismissed, not logging view for message: \(message.describeForLogs), shouldLog: \(shouldLog), viaCloseAction: \(viaCloseAction)", level: .debug)
            }

            // Process the DismissMessage action first so the reducer can update shownMessageQueueIds
            // This ensures the dismissed message is properly marked as shown before processing the queue
            next(action)

            // After the dismissal is processed, dispatch ProcessMessageQueue to show the next message
            // This matches Android's behavior in gistLoggingMessageMiddleware where it dispatches
            // ProcessMessageQueue(store.state.messagesInQueue) after DismissMessage when SSE is enabled.
            // The dismissed message will be filtered out by messageQueueProcessorMiddleware
            // since its queueId is now in shownMessageQueueIds
            if state.shouldUseSse {
                logger.logWithModuleTag("SSE enabled - Processing message queue after dismissal to show next message", level: .debug)
                dispatch(.processMessageQueue(messages: Array(state.messagesInQueue)))
            }
            return

        default:
            break
        }

        return next(action)
    }
}

/// The messages a queue action asks to process, or nil when there is nothing to process.
/// `reprocessMessageQueue` reads the queue as it is in this store turn, never an older snapshot.
private func queueToProcess(_ action: InAppMessageAction, state: InAppMessageState) -> (messages: [Message], streamKey: QueueFetchKey?)? {
    switch action {
    // Skipped when it has no messages or is a previous identity's (the reducer drops it)
    case .processMessageQueue(let messages, let streamKey) where !messages.isEmpty && !action.isFromPreviousIdentity(state):
        return (messages, streamKey)
    case .reprocessMessageQueue where !state.messagesInQueue.isEmpty:
        return (Array(state.messagesInQueue), nil)
    default:
        return nil
    }
}

func messageQueueProcessorMiddleware(logger: Logger) -> InAppMessageMiddleware {
    middleware { dispatch, getState, next, action in
        let state = getState()
        guard let queue = queueToProcess(action, state: state) else {
            return next(action)
        }
        let (messages, streamKey) = (queue.messages, queue.streamKey)

        // Filter out messages with valid queueId that have not been shown yet and sort by priority
        let notShownMessages = messages
            .filter { message in
                guard let queueId = message.queueId else { return false }

                // Filter out messages that have been shown already
                return !state.shownMessageQueueIds.contains(queueId)
            }
            .reduce(into: [Message]()) { result, message in
                if !result.contains(where: { $0.queueId == message.queueId }) {
                    // The retry of a cancelled load is an instance of its own, so late results of the old one can't count for it.
                    let isCancelled = state.cancelledLoadIds.contains(message.instanceId)
                    result.append(isCancelled ? Message(messageId: message.messageId, queueId: message.queueId, priority: message.priority, properties: message.properties) : message)
                }
            }
            .sorted { ($0.priority ?? Int.max) < ($1.priority ?? Int.max) }

        // Split into modal and embedded messages. A push primer the notification permission makes useless is held
        // back here; it stays queued (dispatched below), so it is checked again when the permission changes.
        let displayableMessages = notShownMessages.filter { PushPrimerSkipRule.shouldDisplay($0, logger: logger) }
        let modalMessages = displayableMessages.filter { !$0.isEmbedded }
        let embeddedMessages = displayableMessages.filter(\.isEmbedded)

        let isCurrentMessageLoading = state.modalMessageState.isLoading
        let isCurrentMessageDisplaying = state.modalMessageState.isDisplayed
        // Dispatch next action to process remaining messages
        next(.processMessageQueue(messages: notShownMessages, streamKey: streamKey))

        // Handle embedded messages
        let embedMessagesToBeShown = embeddedMessages
            .filter { $0.messageMatchesRoute(state.currentRoute) }
            .filter { message in
                // Ensure no duplicate embedded messages for the same elementId in the `.embedded` state
                guard let elementId = message.elementId else { return true }
                if let existingState = state.embeddedMessagesState.getMessage(forElementId: elementId),
                   case .embedded = existingState {
                    return false // Exclude if the existing state is `.embedded`
                }
                return true // Include if no `.embedded` message exists for this elementId
            }
            .firstPerElement() // Messages are sorted by priority, so each element gets its most important one

        if !embedMessagesToBeShown.isEmpty {
            dispatch(.embedMessages(messages: embedMessagesToBeShown))
        }

        // Find the first message that matches the current route or has no page rule
        // Since messages are sorted by priority, the first message will be the one with the highest priority
        let modelMessageToBeShown = modalMessages.first { message in
            message.messageMatchesRoute(state.currentRoute)
        }

        // If there is a message currently displayed or loading, do not show another message
        guard let message = modelMessageToBeShown,
              !isCurrentMessageLoading,
              !isCurrentMessageDisplaying
        else {
            // Log if no message matched the criteria to be shown
            // This can happen if there is a message currently displayed or loading
            // or if there are no messages in the queue that match the current route
            logger.logWithModuleTag("No message matched the criteria to be shown", level: .debug)
            // We don't need to dispatch next action to process remaining messages since processMessageQueue was already dispatched above
            return
        }

        // Dispatch action to show the message
        dispatch(.loadMessage(message: message))
    }
}

private func deduplicateAndSortInboxMessages(_ messages: [InboxMessage]) -> [InboxMessage] {
    // Deduplicate by queueId - keep first occurrence of each unique queueId
    let uniqueMessages = messages.reduce(into: [InboxMessage]()) { result, message in
        if !result.contains(where: { $0.queueId == message.queueId }) {
            result.append(message)
        }
    }
    // Sort by sentAt in descending order (latest first)
    return uniqueMessages.sorted { $0.sentAt > $1.sentAt }
}

// swiftlint:disable function_parameter_count
private func handleUpdateOpened(
    message: InboxMessage,
    opened: Bool,
    state: InAppMessageState,
    logger: Logger,
    logManager: LogManager,
    eventBusHandler: EventBusHandler
) {
    // Only proceed if state is actually changing
    guard message.opened != opened else {
        logger.logWithModuleTag("Skipping inbox message update for \(message.describeForLogs) - already in desired state (opened=\(opened))", level: .debug)
        return
    }

    // Call API to update opened status on server
    logManager.updateInboxMessageOpened(state: state, queueId: message.queueId, opened: opened) { response in
        if case .failure(let error) = response {
            logger.logWithModuleTag("Failed to update inbox message \(message.describeForLogs) opened status: \(error)", level: .error)
        }
    }

    // Track metric when transitioning from unopened to opened
    if opened {
        logger.logWithModuleTag("Inbox message opened: \(message.describeForLogs)", level: .debug)
        if let deliveryId = message.deliveryId {
            // Report the opened metric via the generic `Report Delivery Event` (metric: opened) —
            // this matches web, where the CDP backend renders it as "Opened Inbox Message" for an
            // inbox delivery. The server open-state PATCH above is separate and still fires.
            eventBusHandler.postEvent(TrackInAppMetricEvent(deliveryID: deliveryId, event: InAppMetric.opened.rawValue))
        }
    }
}

// swiftlint:enable function_parameter_count

private func sendInboxDelete(_ message: InboxMessage, state: InAppMessageState, logger: Logger, logManager: LogManager, onSuccess: (() -> Void)? = nil, onFailure: @escaping () -> Void) {
    logger.logWithModuleTag("Deleting inbox message: \(message.describeForLogs)", level: .debug)
    logManager.markInboxMessageDeleted(state: state, queueId: message.queueId) { response in
        switch response {
        case .success:
            onSuccess?()
        case .failure(let error):
            logger.logWithModuleTag("Failed to delete inbox message \(message.describeForLogs): \(error)", level: .error)
            onFailure()
        }
    }
}

private func handleDeleteMessage(message: InboxMessage, state: InAppMessageState, logger: Logger, logManager: LogManager, dispatchAsync: @escaping DispatchFunction) {
    sendInboxDelete(message, state: state, logger: logger, logManager: logManager) {
        dispatchAsync(.recordFailedInboxDelete(failedDelete: FailedInboxDelete(message: message, retries: 0)))
    }
}

private func retryInboxDelete(_ failedDelete: FailedInboxDelete, state: InAppMessageState, logger: Logger, logManager: LogManager, dispatchAsync: @escaping DispatchFunction) {
    sendInboxDelete(failedDelete.message, state: state, logger: logger, logManager: logManager, onSuccess: {
        dispatchAsync(.inboxDeleteRetrySucceeded(queueId: failedDelete.message.queueId))
    }) {
        let retries = failedDelete.retries + 1
        if retries < FailedInboxDelete.maxRetries {
            dispatchAsync(.recordFailedInboxDelete(failedDelete: FailedInboxDelete(message: failedDelete.message, retries: retries)))
        } else {
            dispatchAsync(.restoreInboxMessage(message: failedDelete.message))
        }
    }
}

private func handleTrackClicked(message: InboxMessage, actionName: String?, actionValue: String?, logger: Logger, eventBusHandler: EventBusHandler) {
    logger.logWithModuleTag("Inbox message clicked: \(message.describeForLogs)", level: .debug)
    if let deliveryId = message.deliveryId {
        // Report the clicked metric via the generic `Report Delivery Event` (metric: clicked),
        // carrying the action name AND value — matching web (the CDP backend renders it as
        // "Clicked Inbox Message" for an inbox delivery) and mobile in-app clicks.
        // Omit empty name/value so a value-less action doesn't emit `actionValue: ""` — web omits
        // the field entirely when there is no value.
        var params: [String: String] = [:]
        if let actionName = actionName, !actionName.isEmpty { params["actionName"] = actionName }
        if let actionValue = actionValue, !actionValue.isEmpty { params["actionValue"] = actionValue }
        eventBusHandler.postEvent(TrackInAppMetricEvent(deliveryID: deliveryId, event: InAppMetric.clicked.rawValue, params: params))
    }
}

private func handleMarkInboxMessagesOpened(messages: [InboxMessage], fetchKey: QueueFetchKey, state: InAppMessageState, logger: Logger, dispatch: DispatchFunction) {
    guard QueueFetchKey(state: state) == fetchKey else {
        logger.logWithModuleTag("Skipping mark all inbox messages opened - profile changed", level: .debug)
        return
    }
    // Expiry is checked again here, on the store's current copy, so a message that
    // expired after mark all picked it is left alone, as web does.
    let current = Dictionary(state.inboxMessages.map { ($0.queueId, $0) }, uniquingKeysWith: { first, _ in first })
    for message in messages where !VisualInboxSelector.isExpired(current[message.queueId] ?? message, now: Date()) {
        dispatch(.inboxAction(action: .updateOpened(message: message, opened: true)))
    }
}

func inboxMessageMiddleware(logger: Logger, logManager: LogManager, eventBusHandler: EventBusHandler, dispatchAsync: @escaping DispatchFunction) -> InAppMessageMiddleware {
    middleware { dispatch, getState, next, action in
        let state = getState()

        if case .markInboxMessagesOpened(let messages, let fetchKey) = action {
            handleMarkInboxMessagesOpened(messages: messages, fetchKey: fetchKey, state: state, logger: logger, dispatch: dispatch)
            return next(action)
        }

        if case .processInboxMessages(let messages, let streamKey, let expectedSseRevision, let fromCache) = action {
            guard !messages.isEmpty else { return next(action) }
            let sortedMessages = deduplicateAndSortInboxMessages(messages)
            return next(.processInboxMessages(messages: sortedMessages, streamKey: streamKey, expectedSseRevision: expectedSseRevision, fromCache: fromCache))
        }

        if case .retryFailedInboxDeletes = action {
            // Taken inside one dispatch, so a retry still in flight is never sent twice
            let failedDeletes = state.failedInboxDeletes.values.filter { !$0.inFlight }
            next(action)
            failedDeletes.forEach { retryInboxDelete($0, state: state, logger: logger, logManager: logManager, dispatchAsync: dispatchAsync) }
            return
        }

        if case .inboxAction(let inboxAction) = action {
            // Find current message in state (shared for all inbox actions)
            let currentMessage = state.inboxMessages.first { $0.queueId == inboxAction.message.queueId }

            // Only proceed if message exists in state
            if let currentMessage = currentMessage {
                switch inboxAction {
                case .updateOpened(_, let opened):
                    handleUpdateOpened(
                        message: currentMessage,
                        opened: opened,
                        state: state,
                        logger: logger,
                        logManager: logManager,
                        eventBusHandler: eventBusHandler
                    )
                case .deleteMessage:
                    handleDeleteMessage(message: currentMessage, state: state, logger: logger, logManager: logManager, dispatchAsync: dispatchAsync)
                case .trackClicked(_, let actionName, let actionValue):
                    handleTrackClicked(message: currentMessage, actionName: actionName, actionValue: actionValue, logger: logger, eventBusHandler: eventBusHandler)
                }
            } else {
                logger.logWithModuleTag("Skipping inbox action for \(inboxAction.message.describeForLogs) - message not found in state", level: .debug)
            }
            return next(action)
        }

        return next(action)
    }
}

func messageEventCallbacksMiddleware(delegate: GistDelegate) -> InAppMessageMiddleware {
    middleware { _, _, next, action in
        // Forward message events to delegate when message is displayed, dismissed or embedded,
        // or when an engine action is received
        switch action {
        case .displayMessage(let message):
            delegate.messageShown(message: message)

        case .dismissMessage(let message, _, _):
            delegate.messageDismissed(message: message)

        case .engineAction(let engineAction):
            switch engineAction {
            case .tap(let message, let route, let name, let action):
                delegate.action(message: message, currentRoute: route, action: action, name: name)

            case .messageLoadingFailed(let message, let error):
                delegate.messageError(message: message, error: error)
            }

        default:
            break
        }
        next(action)
    }
}

func errorReportingMiddleware(logger: Logger) -> InAppMessageMiddleware {
    middleware { _, _, next, action in
        // Log error messages for reportError actions only
        if case .reportError(let message) = action {
            logger.logWithModuleTag("Error received: \(message)", level: .error)
        }

        return next(action)
    }
}
