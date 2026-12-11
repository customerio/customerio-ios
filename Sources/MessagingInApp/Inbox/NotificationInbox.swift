import CioInternalCommon
import Foundation

/// Manages inbox messages for the current user.
///
/// Inbox messages are persistent messages that users can view, mark as read/unread, and delete.
/// Messages are automatically fetched and kept in sync for identified users.
public protocol NotificationInbox: Sendable {
    /// Retrieves the current list of inbox messages.
    ///
    /// - Parameter topic: Optional topic filter. If provided, only messages with this topic in their topics list are returned. If nil, all messages are returned.
    /// - Returns: List of inbox messages for the current user, sorted by sentAt (newest first)
    func getMessages(topic: String?) async -> [InboxMessage]

    /// Registers a listener for inbox changes.
    ///
    /// The listener is immediately notified with current state, then receives all future updates.
    /// Callbacks are executed on the main thread.
    ///
    /// **Important:** Must be called from the main thread. Call `removeChangeListener(_:)` when done
    /// (typically in `viewDidDisappear` or `deinit`) to stop receiving updates and avoid unnecessary work.
    ///
    /// - Parameters:
    ///   - listener: The listener to receive inbox updates
    ///   - topic: Optional topic filter. If provided, only messages with this topic are sent to the listener.
    ///            If nil, all messages are sent. Topic matching is case-insensitive.
    @MainActor
    func addChangeListener(_ listener: NotificationInboxChangeListener, topic: String?)

    /// Unregisters a listener for inbox changes.
    ///
    /// Removes all registrations of the listener, regardless of topic filters.
    /// Can be called from any thread, including from `deinit`.
    ///
    /// **Note:** Removal is scheduled asynchronously on the main thread and may not complete immediately.
    /// The listener may still receive callbacks until removal completes if the listener object remains alive.
    ///
    /// - Parameter listener: The listener to remove
    func removeChangeListener(_ listener: NotificationInboxChangeListener)

    /// Marks an inbox message as opened/read.
    /// Updates local state immediately and syncs with the server.
    ///
    /// - Parameter message: The inbox message to mark as opened
    func markMessageOpened(message: InboxMessage)

    /// Marks an inbox message as unopened/unread.
    /// Updates local state immediately and syncs with the server.
    ///
    /// - Parameter message: The inbox message to mark as unopened
    func markMessageUnopened(message: InboxMessage)

    /// Marks an inbox message as deleted.
    /// Removes the message from local state and syncs with the server.
    ///
    /// - Parameter message: The inbox message to mark as deleted
    func markMessageDeleted(message: InboxMessage)

    /// Tracks a click event for an inbox message.
    /// Sends metric event to data pipelines to track message interaction.
    ///
    /// - Parameters:
    ///   - message: The inbox message that was clicked
    ///   - actionName: Optional name of the action clicked (e.g., "view_details", "dismiss")
    func trackMessageClicked(message: InboxMessage, actionName: String?)

    /// Tracks a click event for an inbox message, carrying the action's value in addition to its name.
    /// Both are included in the `Report Delivery Event` (metric: clicked) so they reach CDP, matching
    /// web (which sends `actionName` + `actionValue`) — MBL-2125.
    ///
    /// A default implementation forwards to ``trackMessageClicked(message:actionName:)`` (dropping the
    /// value), so existing conformers need not implement it.
    ///
    /// - Parameters:
    ///   - message: The inbox message that was clicked
    ///   - actionName: Optional name of the action clicked (e.g., "view_details", "dismiss")
    ///   - actionValue: Optional value of the action clicked (e.g., the deep link / URL)
    func trackMessageClicked(message: InboxMessage, actionName: String?, actionValue: String?)

    /// Registers (or clears, with `nil`) the host listener notified of inbox message actions.
    /// Used by `MessagingInApp.setInboxEventListener(_:)`; not intended for direct host use.
    func setInboxEventListener(_ listener: InboxEventListener?)

    /// Forwards a non-dismiss inbox action to the registered ``InboxEventListener``, if any.
    ///
    /// - Returns: `true` if a listener is set AND it reported it handled the action (so the SDK
    ///   should suppress its default navigation); `false` otherwise (no listener, or the listener
    ///   deferred to the SDK default).
    func notifyMessageActionTaken(message: InboxMessage, actionValue: String, actionName: String) -> Bool

    /// Notifies the registered ``InboxEventListener`` that a message was first shown (rendered in the
    /// visible inbox). Deduped by the SDK so it fires at most once per message per app session — safe
    /// to call on every render. No-op if no listener is set.
    func notifyMessageShown(message: InboxMessage)

    /// Modern Swift Concurrency API for observing inbox changes.
    ///
    /// Returns an async stream that emits inbox messages whenever they change.
    /// Preferred over `addChangeListener` for new code as it eliminates listener lifecycle management.
    ///
    /// The stream automatically starts when iterated and cleans up when the iteration ends or task is cancelled.
    /// Messages are filtered by topic if specified and sorted by sentAt (newest first).
    ///
    /// - Parameter topic: Optional topic filter. If provided, only messages with this topic are emitted.
    ///                    If nil, all messages are emitted. Topic matching is case-insensitive.
    /// - Returns: AsyncStream of inbox messages that emits current state immediately, then on each change
    func messages(topic: String?) -> AsyncStream<[InboxMessage]>

    /// Returns how many inbox messages the current user has.
    ///
    /// Counts the messages ``getMessages(topic:)`` returns for the same topic, leaving out any whose
    /// `expiry` has passed. Reads local state only; it never calls the network.
    ///
    /// - Parameter topic: Optional topic filter, matched the same way as ``getMessages(topic:)``
    ///                    (case-insensitive). If nil, all messages are counted.
    /// - Returns: The number of inbox messages, or 0 when there is no profile.
    func getTotalCount(topic: String?) async -> Int

    /// Returns how many inbox messages the current user has not opened yet, for an app-icon or tab badge.
    ///
    /// Counts the messages ``getMessages(topic:)`` returns for the same topic whose `opened` is `false`,
    /// leaving out any whose `expiry` has passed. Reads local state only; it never calls the network.
    ///
    /// - Parameter topic: Optional topic filter, matched the same way as ``getMessages(topic:)``
    ///                    (case-insensitive). If nil, all messages are counted.
    /// - Returns: The number of unopened inbox messages, or 0 when there is no profile.
    func getUnopenedCount(topic: String?) async -> Int

    /// Observes the unopened count, for keeping an app-icon or tab badge current.
    ///
    /// Emits the current count as soon as it is iterated, then again only when the count changes.
    /// Counts the same messages as ``getUnopenedCount(topic:)``, so expired messages are left out.
    /// A message expiring is not an inbox change on its own: the count catches up at the next change,
    /// so call ``unopenedCount(topic:)`` again (for example when the app comes to the foreground) and
    /// iterate the new stream for a fresh value.
    /// Drops to 0 when the user logs out or the profile is reset. Stops when the iterating task is
    /// cancelled or the loop ends.
    ///
    /// - Parameter topic: Optional topic filter, matched the same way as ``getMessages(topic:)``
    ///                    (case-insensitive). If nil, all messages are counted.
    /// - Returns: AsyncStream of the unopened count, emitted on subscribe and on every change.
    func unopenedCount(topic: String?) -> AsyncStream<Int>

    /// Marks every message that is unopened right now as opened, for a "mark all as read" action.
    ///
    /// Acts on the current user's unopened messages at the moment of the call, the same ones
    /// ``getUnopenedCount(topic:)`` counts, so expired messages are left as they are; messages that arrive
    /// while it runs are left unopened. Each message goes through ``markMessageOpened(message:)``'s
    /// path, so each one syncs with the server and reports its opened metric as usual. Returns once
    /// local state shows them opened, so a count read right after reflects the change. The SDK's
    /// inbox marks nothing if the user changes or logs out before the marks are applied.
    ///
    /// - Parameter topic: Optional topic filter, matched the same way as ``getMessages(topic:)``
    ///                    (case-insensitive). If nil, all messages are marked.
    func markAllMessagesOpened(topic: String?) async
}

// MARK: - Protocol Extension for Default Parameters

public extension NotificationInbox {
    // MARK: - Listener plumbing defaults (source compatibility)

    // The three members below are SDK-internal plumbing: hosts register listeners through
    // `MessagingInApp.setInboxEventListener(_:)`, and the SDK's own `DefaultNotificationInbox`
    // implements all of them. They are declared on the protocol so mocks and the SDK can call them,
    // but they ship with defaults: without these, adding them would make every existing external
    // conformer and test double fail to compile, turning an additive feature into a breaking change.

    /// Default no-op. See the note above — the SDK's own inbox overrides this.
    func setInboxEventListener(_: InboxEventListener?) {}

    /// Default no-op that never intercepts, so the SDK's own navigation always runs for conformers
    /// that do not implement listener forwarding.
    ///
    /// - Returns: `false`, meaning "not handled by a host listener".
    func notifyMessageActionTaken(message _: InboxMessage, actionValue _: String, actionName _: String) -> Bool {
        false
    }

    /// Default no-op. See the note above — the SDK's own inbox overrides this.
    func notifyMessageShown(message _: InboxMessage) {}

    /// Retrieves all inbox messages without topic filter.
    ///
    /// - Returns: List of all inbox messages for the current user, sorted by sentAt (newest first)
    func getMessages() async -> [InboxMessage] {
        await getMessages(topic: nil)
    }

    /// Registers a listener for all inbox changes without topic filter.
    ///
    /// The listener is immediately notified with current state, then receives all future updates.
    /// Callbacks are executed on the main thread.
    ///
    /// **Important:** Must be called from the main thread. Call `removeChangeListener(_:)` when done
    /// (typically in `viewDidDisappear` or `deinit`) to stop receiving updates and avoid unnecessary work.
    ///
    /// - Parameter listener: The listener to receive inbox updates
    @MainActor
    func addChangeListener(_ listener: NotificationInboxChangeListener) {
        addChangeListener(listener, topic: nil)
    }

    /// Tracks a click event for an inbox message without an action name.
    /// Sends metric event to data pipelines to track message interaction.
    ///
    /// - Parameter message: The inbox message that was clicked
    func trackMessageClicked(message: InboxMessage) {
        trackMessageClicked(message: message, actionName: nil)
    }

    /// Default implementation: forwards to ``trackMessageClicked(message:actionName:)``, dropping the
    /// action value. Concrete conformers (e.g. the SDK's inbox) override to carry the value through.
    func trackMessageClicked(message: InboxMessage, actionName: String?, actionValue: String?) {
        trackMessageClicked(message: message, actionName: actionName)
    }

    /// Observes all inbox changes without topic filter.
    ///
    /// Returns an async stream that emits all inbox messages whenever they change.
    ///
    /// - Returns: AsyncStream of all inbox messages, sorted by sentAt (newest first)
    func messages() -> AsyncStream<[InboxMessage]> {
        messages(topic: nil)
    }

    // MARK: - Counts (defaults keep existing external conformers compiling)

    /// Default implementation: counts what ``getMessages(topic:)`` returns, without expired messages.
    func getTotalCount(topic: String?) async -> Int {
        await getMessages(topic: topic).notExpired().count
    }

    /// Default implementation: counts the unopened messages ``getMessages(topic:)`` returns, without expired ones.
    func getUnopenedCount(topic: String?) async -> Int {
        await getMessages(topic: topic).notExpired().unopenedCount
    }

    /// Default implementation: derives the count from ``messages(topic:)``, emitting only when it changes.
    func unopenedCount(topic: String?) -> AsyncStream<Int> {
        let source = messages(topic: topic)
        return AsyncStream { continuation in
            let task = Task {
                var lastCount: Int?
                for await messages in source {
                    let count = messages.notExpired().unopenedCount
                    guard count != lastCount else { continue }
                    lastCount = count
                    continuation.yield(count)
                }
                continuation.finish()
            }
            continuation.onTermination = { @Sendable _ in task.cancel() }
        }
    }

    /// Default implementation: marks each currently unopened message with ``markMessageOpened(message:)``,
    /// checking expiry again right before each one. Unlike the SDK's own inbox, it cannot wait for local
    /// state to apply the marks, and it does not stop when the user changes.
    func markAllMessagesOpened(topic: String?) async {
        await markAllMessagesOpened(topic: topic, now: { Date() })
    }

    /// Returns how many inbox messages the current user has, across all topics.
    func getTotalCount() async -> Int {
        await getTotalCount(topic: nil)
    }

    /// Returns how many inbox messages the current user has not opened yet, across all topics.
    func getUnopenedCount() async -> Int {
        await getUnopenedCount(topic: nil)
    }

    /// Observes the unopened count across all topics. See ``unopenedCount(topic:)``.
    func unopenedCount() -> AsyncStream<Int> {
        unopenedCount(topic: nil)
    }

    /// Marks every message that is unopened right now as opened, across all topics.
    /// See ``markAllMessagesOpened(topic:)``.
    func markAllMessagesOpened() async {
        await markAllMessagesOpened(topic: nil)
    }
}

extension Array where Element == InboxMessage {
    /// The messages whose `expiry` has not passed at `now`: the ones the counts and mark all act on.
    func notExpired(at now: Date = Date()) -> [InboxMessage] {
        filter { !VisualInboxSelector.isExpired($0, now: now) }
    }

    /// Number of messages not opened yet.
    var unopenedCount: Int {
        lazy.filter { !$0.opened }.count
    }
}

/// Listener dispatch that belongs to the visual inbox alone, kept off ``NotificationInbox`` so it is
/// neither part of the public surface nor a requirement host conformers have to satisfy.
///
/// Open and dismiss are visual-inbox events: they report what the rendered inbox did, unlike
/// ``NotificationInbox/markMessageOpened(message:)`` and
/// ``NotificationInbox/markMessageDeleted(message:)``, which every headless caller also reaches. The
/// visual-inbox SPI dispatches through a conditional cast, so a conformer without this (the no-op
/// inbox) simply does not fire callbacks.
protocol VisualInboxEventDispatching: Sendable {
    /// Marks the message opened, waits for the store to apply it, then notifies the registered
    /// `InboxEventListener`. Deduped by the SDK so the callback fires at most once per message per
    /// app session.
    ///
    /// The wait is the point: the mark is dispatched asynchronously, so notifying straight after it
    /// would let a host that reads the inbox inside the callback still see the message unopened.
    func markOpenedAndNotify(message: InboxMessage) async

    /// Marks the message deleted, waits for the store to apply it, then notifies the registered
    /// `InboxEventListener`. Ordered for the same reason as ``markOpenedAndNotify(message:)``.
    func markDismissedAndNotify(message: InboxMessage) async
}

extension NotificationInbox {
    /// The default mark all, with the clock passed in so tests can expire a message without waiting.
    func markAllMessagesOpened(topic: String?, now: () -> Date) async {
        for message in await getMessages(topic: topic)
            where !message.opened && !VisualInboxSelector.isExpired(message, now: now()) {
            markMessageOpened(message: message)
        }
    }
}
