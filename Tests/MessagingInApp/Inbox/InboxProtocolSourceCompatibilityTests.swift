@testable import CioMessagingInApp
import Foundation
import XCTest

/// Locks the source compatibility of the public inbox protocols.
///
/// Adding the Visual Notification Inbox introduced new members on two PUBLIC protocols:
/// `NotificationInbox` gained `setInboxEventListener` / `notifyMessageActionTaken` /
/// `notifyMessageShown`, and `MessagingInAppInstance` gained `setInboxEventListener`. Those are
/// SDK-internal plumbing, but the protocols are public — so as bare requirements they would break
/// every existing external conformer and test double, turning an additive release into a breaking
/// one. They ship with defaults instead.
///
/// The conformers below implement ONLY the members that existed BEFORE the inbox feature. They carry
/// no assertions and are not meant to: this file is a COMPILE-TIME test. If a future change removes
/// a default or adds a bare requirement to either protocol, this file stops compiling, which is the
/// signal. Verified to fail that way by deleting the defaults. The inbox badge API (counts, count
/// stream, mark all as opened) follows the same rule.
class InboxProtocolSourceCompatibilityTests: XCTestCase {
    /// Stands in for a host's own `NotificationInbox` conformer written against the pre-inbox SDK.
    private final class LegacyInboxConformer: NotificationInbox {
        func getMessages(topic: String?) async -> [InboxMessage] {
            []
        }

        func addChangeListener(_ listener: NotificationInboxChangeListener, topic: String?) {
            _ = (listener, topic)
        }

        func removeChangeListener(_ listener: NotificationInboxChangeListener) {
            _ = listener
        }

        func markMessageOpened(message: InboxMessage) {
            _ = message
        }

        func markMessageUnopened(message: InboxMessage) {
            _ = message
        }

        func markMessageDeleted(message: InboxMessage) {
            _ = message
        }

        func trackMessageClicked(message: InboxMessage, actionName: String?) {
            _ = (message, actionName)
        }

        func messages(topic: String?) -> AsyncStream<[InboxMessage]> {
            AsyncStream { $0.finish() }
        }
    }

    /// A legacy conformer whose every mark moves its clock forward, so a message can expire while
    /// mark all runs.
    private final class ClockAdvancingConformer: NotificationInbox, @unchecked Sendable {
        let stored: [InboxMessage]
        let markDuration: TimeInterval
        private(set) var now: Date
        private(set) var marked: [String] = []

        init(stored: [InboxMessage], now: Date, markDuration: TimeInterval) {
            self.stored = stored
            self.now = now
            self.markDuration = markDuration
        }

        func getMessages(topic: String?) async -> [InboxMessage] {
            stored
        }

        func addChangeListener(_ listener: NotificationInboxChangeListener, topic: String?) {}
        func removeChangeListener(_ listener: NotificationInboxChangeListener) {}

        func markMessageOpened(message: InboxMessage) {
            marked.append(message.queueId)
            now = now.addingTimeInterval(markDuration)
        }

        func markMessageUnopened(message: InboxMessage) {}
        func markMessageDeleted(message: InboxMessage) {}
        func trackMessageClicked(message: InboxMessage, actionName: String?) {}
        func messages(topic: String?) -> AsyncStream<[InboxMessage]> {
            AsyncStream { $0.finish() }
        }
    }

    /// Stands in for a host's own `MessagingInAppInstance` conformer written against the pre-inbox SDK.
    /// `inbox` predates the inbox UI work, so it is a real requirement rather than a defaulted one.
    private final class LegacyInAppConformer: MessagingInAppInstance {
        var inbox: NotificationInbox { LegacyInboxConformer() }
        func setEventListener(_ eventListener: InAppEventListener?) {
            _ = eventListener
        }

        func dismissMessage() {}
        func setColorScheme(_ colorScheme: ColorScheme) {
            _ = colorScheme
        }
    }

    /// Both conformers compile, and the defaulted members are reachable on them.
    func test_legacyConformers_whenInboxMembersNotImplemented_expectDefaultsUsed() {
        let inbox = LegacyInboxConformer()
        let message = InboxMessage(
            queueId: "q-1",
            deliveryId: "d-1",
            expiry: nil,
            sentAt: Date(),
            topics: [],
            type: "",
            opened: false,
            priority: nil,
            properties: [:]
        )

        // Defaulted plumbing: no listener support, so an action is never reported as handled.
        XCTAssertFalse(
            inbox.notifyMessageActionTaken(message: message, actionValue: "v", actionName: "a"),
            "the default must not intercept, so the SDK's own navigation still runs"
        )

        // Remaining defaults are no-ops; calling them proves they resolve on a bare conformer.
        inbox.setInboxEventListener(nil)
        inbox.notifyMessageShown(message: message)
        LegacyInAppConformer().setInboxEventListener(nil)
    }

    /// The badge API (counts, count stream, mark all as opened) was added later with defaults built on
    /// the pre-existing members, so a legacy conformer gets working counts without implementing them.
    func test_legacyConformer_whenCountMembersNotImplemented_expectDefaultsBuiltOnGetMessages() async {
        let inbox = LegacyInboxConformer()

        let total = await inbox.getTotalCount()
        let unopened = await inbox.getUnopenedCount(topic: "promo")
        await inbox.markAllMessagesOpened()
        var emitted: [Int] = []
        for await count in inbox.unopenedCount() {
            emitted.append(count)
        }

        XCTAssertEqual(total, 0)
        XCTAssertEqual(unopened, 0)
        XCTAssertEqual(emitted, [], "the legacy stream finishes without emitting, so the count stream does too")
    }

    /// The default mark all checks expiry right before each message, so one that expires while an
    /// earlier mark runs is left unopened.
    func test_legacyConformer_whenMessageExpiresDuringMarkAll_expectItLeftUnmarked() async {
        func message(_ queueId: String, expiry: Date?) -> InboxMessage {
            InboxMessage(
                queueId: queueId,
                deliveryId: "d-\(queueId)",
                expiry: expiry,
                sentAt: Date(),
                topics: [],
                type: "",
                opened: false,
                priority: nil,
                properties: [:]
            )
        }
        let start = Date(timeIntervalSince1970: 1000)
        let stored = [message("live", expiry: nil), message("expiring", expiry: start.addingTimeInterval(0.2))]
        let inbox = ClockAdvancingConformer(stored: stored, now: start, markDuration: 0.5)
        // Same messages with a clock that never moves: both stay live, so mark all reads the clock
        // it is given rather than the real time.
        let stationary = ClockAdvancingConformer(stored: stored, now: start, markDuration: 0)

        await inbox.markAllMessagesOpened(topic: nil, now: { inbox.now })
        await stationary.markAllMessagesOpened(topic: nil, now: { stationary.now })

        XCTAssertEqual(inbox.marked, ["live"])
        XCTAssertEqual(stationary.marked, ["live", "expiring"])
    }
}
