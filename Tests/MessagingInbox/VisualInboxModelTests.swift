@_spi(VisualInbox) import CioMessagingInApp
@testable import CioMessagingInbox
import Foundation
import Jist
import XCTest

/// Coverage for the Visual Inbox overlay state holder.
///
/// `NotificationInboxOverlay` itself holds only SwiftUI `@State`/`@StateObject`; its rendering and
/// lifecycle (`onAppear`, transitions) are not unit-testable here. The testable behavior lives in
/// ``VisualInboxModel``: the read-only message/unopened-count API (item 9), the load → refresh
/// publish cycle (item 11), and the auto-mark-opened dedupe guard (item 8). These tests drive the
/// model against a hand-written fake provider.
@MainActor
final class VisualInboxModelTests: XCTestCase {
    // MARK: - refresh / read-only API (items 9, 11)

    func test_refresh_whenProviderVisible_thenPublishesMessagesAndUnopenedCount() async {
        let provider = FakeVisualInboxProvider()
        provider.stubState = .visible(messageCount: 3)
        provider.stubMessages = [
            makeSnapshot(id: "a", opened: false),
            makeSnapshot(id: "b", opened: true),
            makeSnapshot(id: "c", opened: false)
        ]
        let model = VisualInboxModel(provider: provider)

        await model.refresh()

        XCTAssertEqual(model.messages.count, 3)
        XCTAssertEqual(model.unopenedCount, 2)
        XCTAssertEqual(model.state, .visible(messageCount: 3))
    }

    func test_accessibilityLabels_readsProviderAtAccessTime_notAtInit() {
        let provider = FakeVisualInboxProvider()
        let model = VisualInboxModel(provider: provider)

        // Nothing configured when the model was constructed: the inbox stays unlabeled.
        XCTAssertNil(model.accessibilityLabels.bell)

        // Host initializes the SDK after the view was built — the labels must still be picked up.
        provider.stubAccessibilityLabels = NotificationInboxAccessibilityLabels(
            bell: "Aviseringar",
            emptyState: "Inga aviseringar"
        )

        XCTAssertEqual(model.accessibilityLabels.bell, "Aviseringar")
        XCTAssertEqual(model.accessibilityLabels.emptyState, "Inga aviseringar")
        XCTAssertNil(model.accessibilityLabels.loadingIndicator)
        XCTAssertNil(model.accessibilityLabels.bellWithUnreadCount)
    }

    func test_refresh_whenProviderHidden_thenStateIsHidden() async {
        let provider = FakeVisualInboxProvider()
        provider.stubState = .hidden(reason: "no selected messages")
        let model = VisualInboxModel(provider: provider)

        await model.refresh()

        XCTAssertFalse(model.state.isVisible)
        if case .hidden = model.state {} else {
            XCTFail("expected hidden state")
        }
    }

    // MARK: - auto mark-opened dedupe (item 8)

    func test_shouldAutoMarkVisibleMessagesOpened_requiresPresentedOnScreenAndActive() {
        XCTAssertTrue(
            VisualInboxModel.shouldAutoMarkVisibleMessagesOpened(
                isPresented: true,
                isOnScreen: true,
                isApplicationActive: true
            )
        )

        XCTAssertFalse(
            VisualInboxModel.shouldAutoMarkVisibleMessagesOpened(
                isPresented: false,
                isOnScreen: true,
                isApplicationActive: true
            )
        )
        XCTAssertFalse(
            VisualInboxModel.shouldAutoMarkVisibleMessagesOpened(
                isPresented: true,
                isOnScreen: false,
                isApplicationActive: true
            )
        )
        XCTAssertFalse(
            VisualInboxModel.shouldAutoMarkVisibleMessagesOpened(
                isPresented: true,
                isOnScreen: true,
                isApplicationActive: false
            )
        )
    }

    func test_markVisibleMessagesOpened_whenCalledTwice_thenEachMessageMarkedOnce() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [
            makeSnapshot(id: "a", opened: false),
            makeSnapshot(id: "b", opened: false),
            makeSnapshot(id: "c", opened: true) // already opened — never marked
        ]
        // Messages must be renderable (have a template) to be marked opened.
        provider.stubTemplates = ["test": [["version": "1", "root": ["type": "placeholder"]]]]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()

        model.markVisibleMessagesOpened()
        await provider.waitForMarks(expected: 2)
        // Second call must be a no-op for already-reserved ids.
        model.markVisibleMessagesOpened()
        await provider.waitForMarks(expected: 2)

        XCTAssertEqual(provider.markedOpenedIds.sorted(), ["a", "b"])
    }

    /// Fix E: a mark that NO-OPs (message no longer in the store → `markOpened` returns false) must
    /// NOT permanently dedupe the id. A later call with the same message still present must retry it.
    func test_markVisibleMessagesOpened_whenMarkNoOps_thenIdStaysRetryable() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [makeSnapshot(id: "a", opened: false)]
        provider.stubTemplates = ["test": [["version": "1", "root": ["type": "placeholder"]]]]
        // First round: "a" is gone from the store, so the mark no-ops.
        provider.missingMessageIds = ["a"]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()

        model.markVisibleMessagesOpened()
        await provider.waitForAttempts(expected: 1)
        // The mark was attempted but did not apply, so nothing recorded and the id is NOT deduped.
        XCTAssertTrue(provider.markedOpenedIds.isEmpty)

        // Second round: "a" is back in the store; the mark must be RE-ISSUED (not permanently deduped).
        provider.missingMessageIds = []
        model.markVisibleMessagesOpened()
        await provider.waitForMarks(expected: 1)

        XCTAssertEqual(provider.markedOpenedIds, ["a"])
        XCTAssertEqual(provider.markAttempts.count, 2) // attempted twice: failed once, then succeeded.
    }

    func test_markVisibleMessagesOpened_whenAllOpened_thenNothingMarked() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [makeSnapshot(id: "a", opened: true)]
        provider.stubTemplates = ["test": [["version": "1", "root": ["type": "placeholder"]]]]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()

        model.markVisibleMessagesOpened()
        // Nothing should be marked; give any (incorrect) async mark a chance to land before asserting.
        try? await Task.sleep(nanoseconds: 20000000) // 20ms

        XCTAssertTrue(provider.markedOpenedIds.isEmpty)
    }

    func test_autoMarkVisibleMessagesOpened_whenMessageLoadsAfterPresentation_thenMarksMessage() async {
        let provider = FakeVisualInboxProvider()
        let model = VisualInboxModel(provider: provider)

        // The standalone view commonly appears before its first server-backed snapshot arrives.
        model.setAutoMarkVisibleMessagesOpened(true)
        provider.stubState = .visible(messageCount: 1)
        provider.stubMessages = [makeSnapshot(id: "late", opened: false)]
        provider.stubTemplates = ["test": [["version": "1", "root": ["type": "placeholder"]]]]

        await model.refresh()
        await provider.waitForMarks(expected: 1)

        XCTAssertEqual(provider.markedOpenedIds, ["late"])
    }

    func test_autoMarkVisibleMessagesOpened_whenPresentationEndsBeforeMessageLoads_thenDoesNotMarkMessage() async {
        let provider = FakeVisualInboxProvider()
        let model = VisualInboxModel(provider: provider)

        model.setAutoMarkVisibleMessagesOpened(true)
        model.setAutoMarkVisibleMessagesOpened(false)
        provider.stubState = .visible(messageCount: 1)
        provider.stubMessages = [makeSnapshot(id: "late", opened: false)]
        provider.stubTemplates = ["test": [["version": "1", "root": ["type": "placeholder"]]]]

        await model.refresh()
        // Exercise the same 200 ms async budget as the positive companion test;
        // a fixed 20 ms sleep could miss a regression on a loaded CI runner.
        await provider.waitForAttempts(expected: 1)

        XCTAssertEqual(model.messages.map(\.id), ["late"])
        XCTAssertTrue(provider.markedOpenedIds.isEmpty)
    }

    func test_autoMarkVisibleMessagesOpened_whenModelStopsBeforeMessageLoads_thenDoesNotMarkMessage() async {
        let provider = FakeVisualInboxProvider()
        let model = VisualInboxModel(provider: provider)

        model.setAutoMarkVisibleMessagesOpened(true)
        model.stop()
        provider.stubState = .visible(messageCount: 1)
        provider.stubMessages = [makeSnapshot(id: "late", opened: false)]
        provider.stubTemplates = ["test": [["version": "1", "root": ["type": "placeholder"]]]]

        await model.refresh()
        await provider.waitForAttempts(expected: 1)

        XCTAssertEqual(model.messages.map(\.id), ["late"])
        XCTAssertTrue(provider.markedOpenedIds.isEmpty)
    }

    // MARK: - dismiss (web parity: tap → dismiss)

    func test_dismiss_whenCalled_thenProviderDismissesMessage() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [makeSnapshot(id: "a", opened: false)]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()

        model.dismiss(messageId: "a")
        await provider.waitForDismisses(expected: 1)

        XCTAssertEqual(provider.dismissedIds, ["a"])
    }

    func test_dismiss_whenCalledTwiceWhileInFlight_thenDismissedOnce() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [makeSnapshot(id: "a", opened: false)]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()

        // Two synchronous calls before the first dismiss Task finishes: the in-flight guard dedupes.
        model.dismiss(messageId: "a")
        model.dismiss(messageId: "a")
        await provider.waitForDismisses(expected: 1)
        try? await Task.sleep(nanoseconds: 20000000) // 20ms — give any (incorrect) second dismiss a chance.

        XCTAssertEqual(provider.dismissedIds, ["a"])
    }

    /// A dismiss that NO-OPs (message already gone → `dismiss` returns false) must NOT permanently
    /// dedupe the id; a later dismiss with the message present must re-issue.
    func test_dismiss_whenDismissNoOps_thenIdStaysRetryable() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [makeSnapshot(id: "a", opened: false)]
        provider.missingMessageIds = ["a"]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()

        model.dismiss(messageId: "a")
        await provider.waitForDismisses(expected: 1)

        provider.missingMessageIds = []
        model.dismiss(messageId: "a")
        await provider.waitForDismisses(expected: 2)

        XCTAssertEqual(provider.dismissedIds, ["a", "a"])
    }

    /// A message that comes back after a dismiss (its server delete failed) must be dismissable again.
    func test_dismiss_whenMessageComesBackAfterDismiss_thenDismissesAgain() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [makeSnapshot(id: "a", opened: false)]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()
        let snapshotsBefore = provider.snapshotCount

        model.dismiss(messageId: "a")
        await provider.waitForDismisses(expected: 1)
        // The dismiss Task refreshes after releasing the id
        await provider.waitForSnapshots(expected: snapshotsBefore + 1)

        model.dismiss(messageId: "a")
        await provider.waitForDismisses(expected: 2)

        XCTAssertEqual(provider.dismissedIds, ["a", "a"])
    }

    // MARK: - non-dismiss action mapping (items 12, 13)

    func test_isDismiss_whenBehaviorDismiss_thenTrue() {
        let event = makeActionEvent(name: "messageAction", fields: ["behavior": "dismiss"])
        XCTAssertTrue(VisualInboxMessageRow.isDismiss(event))
    }

    func test_isDismiss_whenNameDismissOrSentinel_thenTrue() {
        XCTAssertTrue(VisualInboxMessageRow.isDismiss(makeActionEvent(name: "dismiss", fields: [:])))
        XCTAssertTrue(VisualInboxMessageRow.isDismiss(makeActionEvent(name: "messageAction", fields: ["action": "#dismiss"])))
        // Legacy `url` sentinel still accepted.
        XCTAssertTrue(VisualInboxMessageRow.isDismiss(makeActionEvent(name: "messageAction", fields: ["url": "#dismiss"])))
    }

    func test_isDismiss_whenRealAction_thenFalse() {
        let event = makeActionEvent(name: "messageAction", fields: ["action": "https://customer.io", "behavior": "openUrl"])
        XCTAssertFalse(VisualInboxMessageRow.isDismiss(event))
    }

    func test_resolve_whenOpenUrlBehavior_thenMapsActionAndBehavior() {
        let event = makeActionEvent(name: "messageAction", fields: ["action": "https://customer.io", "behavior": "openUrl"])
        let resolution = VisualInboxMessageRow.resolve(event)
        XCTAssertEqual(resolution, InboxActionResolution(actionName: "messageAction", actionValue: "https://customer.io", behavior: .openUrl, dismiss: false))
    }

    func test_resolve_whenNewTabFlagOnOpenUrl_thenOpenUrlFlagIgnored() {
        // Web emits `newTab` as a BOOLEAN flag alongside `behavior: "openUrl"`, not a behavior. The
        // flag is ignored on mobile (no "new tab"); the action still resolves to openUrl.
        let event = makeActionEvent(name: "messageAction", fields: ["action": "https://customer.io", "behavior": "openUrl", "newTab": "true"])
        let resolution = VisualInboxMessageRow.resolve(event)
        XCTAssertEqual(resolution.behavior, .openUrl)
        XCTAssertEqual(resolution.actionValue, "https://customer.io")
    }

    func test_resolve_whenNewTabUsedAsBehavior_thenUnknown() {
        // `behavior: "newTab"` is not a real web behavior, so it must not resolve to a navigation.
        let event = makeActionEvent(name: "messageAction", fields: ["action": "https://customer.io", "behavior": "newTab"])
        XCTAssertEqual(VisualInboxMessageRow.resolve(event).behavior, .unknown)
    }

    func test_resolve_whenOpenDeeplinkBehavior_thenMapsActionBehaviorAndName() {
        let event = makeActionEvent(name: "messageAction", fields: ["action": "https://www.google.com/", "behavior": "openDeeplink", "name": "test-track-name"])
        let resolution = VisualInboxMessageRow.resolve(event)
        XCTAssertEqual(resolution.behavior, .openDeeplink)
        XCTAssertEqual(resolution.actionValue, "https://www.google.com/")
        // The `name` field becomes the action name handed to the host listener, not the Jist node name.
        XCTAssertEqual(resolution.actionName, "test-track-name")
    }

    func test_resolve_whenPerformAction_thenMapsPerformActionValueAndDismiss() {
        let event = makeActionEvent(name: "messageAction", fields: ["action": "custom-action", "name": "custom-name", "behavior": "performAction", "dismiss": "true"])
        let resolution = VisualInboxMessageRow.resolve(event)
        XCTAssertEqual(resolution.behavior, .performAction)
        XCTAssertEqual(resolution.actionValue, "custom-action")
        XCTAssertEqual(resolution.actionName, "custom-name")
        XCTAssertTrue(resolution.dismiss)
    }

    func test_resolve_whenDismissFlagTrue_thenResolutionDismisses() {
        let event = makeActionEvent(name: "messageAction", fields: ["behavior": "performAction", "dismiss": "true"])
        XCTAssertTrue(VisualInboxMessageRow.resolve(event).dismiss)
    }

    func test_resolve_whenNoDismissFlag_thenResolutionDoesNotDismiss() {
        let event = makeActionEvent(name: "messageAction", fields: ["action": "https://customer.io", "behavior": "openUrl"])
        XCTAssertFalse(VisualInboxMessageRow.resolve(event).dismiss)
    }

    func test_resolve_whenLegacyUrlKey_thenFallsBackToUrl() {
        // Older payloads carried the destination under `url`; resolve falls back to it.
        let event = makeActionEvent(name: "messageAction", fields: ["url": "https://customer.io", "behavior": "openUrl"])
        XCTAssertEqual(VisualInboxMessageRow.resolve(event).actionValue, "https://customer.io")
    }

    func test_resolve_whenUnknownBehavior_thenBehaviorUnknownValuePreserved() {
        let event = makeActionEvent(name: "messageAction", fields: ["action": "https://customer.io"])
        let resolution = VisualInboxMessageRow.resolve(event)
        XCTAssertEqual(resolution.behavior, .unknown)
        XCTAssertEqual(resolution.actionValue, "https://customer.io")
    }

    func test_resolve_whenNoData_thenNilValueUnknownBehavior() {
        let event = JistActionEvent(component: "c", name: "messageAction", data: nil, meta: nil)
        let resolution = VisualInboxMessageRow.resolve(event)
        XCTAssertNil(resolution.actionValue)
        XCTAssertEqual(resolution.behavior, .unknown)
        XCTAssertEqual(resolution.actionName, "messageAction")
    }

    func test_handleAction_whenHostHandles_thenReturnsHandledAndForwardsValue() async {
        let provider = FakeVisualInboxProvider()
        provider.stubHostHandled = true
        let model = VisualInboxModel(provider: provider)

        let outcome = await model.handleAction(messageId: "a", actionName: "messageAction", actionValue: "https://customer.io")

        XCTAssertEqual(outcome, .handledByHost)
        XCTAssertEqual(provider.handledActions.count, 1)
        XCTAssertEqual(provider.handledActions.first?.messageId, "a")
        XCTAssertEqual(provider.handledActions.first?.actionValue, "https://customer.io")
    }

    func test_handleAction_whenHostDefers_thenReturnsNotHandled() async {
        let provider = FakeVisualInboxProvider()
        provider.stubHostHandled = false
        let model = VisualInboxModel(provider: provider)

        let outcome = await model.handleAction(messageId: "a", actionName: "messageAction", actionValue: "")

        XCTAssertEqual(outcome, .notHandled)
        XCTAssertEqual(provider.handledActions.count, 1)
    }

    func test_handleAction_whenMessageMissing_thenReturnsMessageMissing() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessageMissing = true
        let model = VisualInboxModel(provider: provider)

        let outcome = await model.handleAction(messageId: "gone", actionName: "messageAction", actionValue: "https://customer.io")

        XCTAssertEqual(outcome, .messageMissing)
    }

    // MARK: - shown (observe-only host callback)

    func test_markShown_whenCalledTwiceForSameId_thenForwardedOnce() async {
        let provider = FakeVisualInboxProvider()
        let model = VisualInboxModel(provider: provider)

        model.markShown(messageId: "a")
        model.markShown(messageId: "a")
        await provider.waitForShown(expected: 1)

        XCTAssertEqual(provider.shownIds, ["a"])
    }

    func test_markShown_whenDifferentIds_thenEachForwardedOnce() async {
        let provider = FakeVisualInboxProvider()
        let model = VisualInboxModel(provider: provider)

        model.markShown(messageId: "a")
        model.markShown(messageId: "b")
        await provider.waitForShown(expected: 2)

        XCTAssertEqual(Set(provider.shownIds), ["a", "b"])
    }

    /// Builds a `JistActionEvent` whose `data` is an object of string fields, matching the live inbox
    /// templates (the action's url/behavior live in `properties[name]`).
    private func makeActionEvent(name: String, fields: [String: String]) -> JistActionEvent {
        let object = fields.mapValues { JistValue.string($0) }
        return JistActionEvent(component: "messageAction", name: name, data: .object(object), meta: nil)
    }

    // MARK: - relative dates (item 3)

    func test_relativeDate_whenValid_thenLocalizedRelativeString() {
        // Uses the OS's RelativeDateTimeFormatter (localized), so we don't assert exact wording —
        // just that a past timestamp yields a non-empty string distinct from the raw ISO input.
        let now = Date(timeIntervalSince1970: 1000000)
        let iso = ISO8601DateFormatter().string(from: now.addingTimeInterval(-7200))
        let result = VisualInboxMessageRow.relativeDate(from: iso, now: now)
        XCTAssertFalse(result.isEmpty)
        XCTAssertNotEqual(result, iso)
    }

    func test_relativeDate_whenUnparseable_thenReturnsRawString() {
        XCTAssertEqual(VisualInboxMessageRow.relativeDate(from: "not-a-date"), "not-a-date")
    }

    // MARK: - no-template skip (item 4)

    func test_renderableMessages_whenTypeHasNoTemplate_thenSkipped() async {
        let provider = FakeVisualInboxProvider()
        provider.stubMessages = [
            VisualInboxMessageSnapshot(id: "a", type: "known", properties: [:], opened: false, sentAt: Date()),
            VisualInboxMessageSnapshot(id: "b", type: "unknown", properties: [:], opened: false, sentAt: Date())
        ]
        // Only "known" has a decoded template version in the registry. The root node uses an
        // unrecognized type so it decodes to JistNode.unknown (a valid, minimal template).
        provider.stubTemplates = ["known": [["version": "1", "root": ["type": "placeholder"]]]]
        let model = VisualInboxModel(provider: provider)
        await model.refresh()

        // Jist renders at the SDK's iOS 15 floor, so the no-template skip applies on every version:
        // "b" has no matching template and is filtered out.
        XCTAssertEqual(model.renderableMessages.map(\.id), ["a"])
    }

    // MARK: - reactive observe() subscription (the bug fix)

    /// The bug: at launch the data layer is `.hidden` (enablement header not yet returned). When
    /// enablement flips true ~3s later, the overlay must transition hidden→visible automatically.
    /// Here we start the model (hidden), then push a `.visible` snapshot through `observe()` and
    /// assert the published state flips without any second `load()`/recompose.
    func test_observe_whenEnablementFlipsVisibleAfterStart_thenStatePublishesVisible() async {
        let provider = FakeVisualInboxProvider()
        // Initial: hidden (enablement not yet known at launch).
        provider.initialSnapshot = VisualInboxSnapshot(
            state: .hidden(reason: "inbox disabled"),
            messages: [],
            unopenedCount: 0,
            templatesJSON: nil,
            themeJSON: nil
        )
        let model = VisualInboxModel(provider: provider)
        model.start()

        // First emission (initial) should publish hidden.
        await provider.waitForObserverReady()
        await waitUntil { !model.state.isVisible }
        XCTAssertFalse(model.state.isVisible)

        // Enablement flips true: data layer becomes visible with a message.
        provider.emit(VisualInboxSnapshot(
            state: .visible(messageCount: 1),
            messages: [makeSnapshot(id: "a", opened: false)],
            unopenedCount: 1,
            templatesJSON: ["card": [["body": "hi"]]],
            themeJSON: ["bg": "white"]
        ))

        await waitUntil { model.state.isVisible }
        XCTAssertEqual(model.state, .visible(messageCount: 1))
        XCTAssertEqual(model.messages.count, 1)
        XCTAssertEqual(model.unopenedCount, 1)
        // C2: each message's properties are decoded once into Jist data, keyed by id, when messages
        // refresh — so the row body reads a prepared value rather than re-decoding per render.
        XCTAssertNotNil(model.decodedData["a"])

        model.stop()
    }

    /// When opened-state changes (e.g. mark-opened lands), the unread count must update reactively.
    func test_observe_whenOpenedStateChanges_thenUnopenedCountUpdates() async {
        let provider = FakeVisualInboxProvider()
        provider.initialSnapshot = VisualInboxSnapshot(
            state: .visible(messageCount: 2),
            messages: [makeSnapshot(id: "a", opened: false), makeSnapshot(id: "b", opened: false)],
            unopenedCount: 2,
            templatesJSON: ["card": [["body": "hi"]]],
            themeJSON: ["bg": "white"]
        )
        let model = VisualInboxModel(provider: provider)
        model.start()

        await provider.waitForObserverReady()
        await waitUntil { model.unopenedCount == 2 }
        XCTAssertEqual(model.unopenedCount, 2)

        // One message becomes opened — count drops to 1.
        provider.emit(VisualInboxSnapshot(
            state: .visible(messageCount: 2),
            messages: [makeSnapshot(id: "a", opened: true), makeSnapshot(id: "b", opened: false)],
            unopenedCount: 1,
            templatesJSON: ["card": [["body": "hi"]]],
            themeJSON: ["bg": "white"]
        ))

        await waitUntil { model.unopenedCount == 1 }
        XCTAssertEqual(model.unopenedCount, 1)

        model.stop()
    }

    /// Spins until `condition` is true or a generous budget elapses (~2s), yielding the main actor
    /// each iteration so the model can process queued emissions (and any prior test's in-flight
    /// async work can drain) without flaking under load.
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0 ..< 400 {
            if condition() { return }
            await Task.yield()
            try? await Task.sleep(nanoseconds: 5000000) // 5ms
        }
    }

    private func makeSnapshot(id: String, opened: Bool) -> VisualInboxMessageSnapshot {
        VisualInboxMessageSnapshot(id: id, type: "test", properties: [:], opened: opened, sentAt: Date())
    }
}

/// Hand-written fake of the `@_spi(VisualInbox)` `VisualInboxProvider`. Avoids the auto-generated
/// mock pipeline so this test target needs no sourcery config.
private final class FakeVisualInboxProvider: VisualInboxProvider, @unchecked Sendable {
    var stubState: VisualInboxState = .idle
    var stubMessages: [VisualInboxMessageSnapshot] = []
    var stubTemplates: [String: Any]?
    var stubTheme: [String: Any]?

    private(set) var markedOpenedIds: [String] = []
    private let lock = NSLock()

    /// Ids that `markOpened` / `dismiss` should report as a NO-OP (message no longer in the store →
    /// returns false). Empty by default, so every mark "applies". Used by the failed-mark-retry test.
    var missingMessageIds: Set<String> = []

    /// Ids passed to `dismiss`, in order, for the dismiss/onAction tests.
    private(set) var dismissedIds: [String] = []

    /// Number of `snapshot()` reads, so a test can wait for the model's post-dismiss refresh.
    private(set) var snapshotCount = 0

    /// Ids passed to `notifyMessageShown`, in order, for the shown-callback tests.
    private(set) var shownIds: [String] = []

    /// Snapshot emitted to `observe()` subscribers on subscribe.
    var initialSnapshot: VisualInboxSnapshot?
    private var observeContinuation: AsyncStream<VisualInboxSnapshot>.Continuation?
    private let observeLock = NSLock()

    /// Labels the fake reports as module config; all-nil by default like production without host config.
    var stubAccessibilityLabels = NotificationInboxAccessibilityLabels()

    func accessibilityLabels() -> NotificationInboxAccessibilityLabels {
        stubAccessibilityLabels
    }

    func load() async {}

    /// Built from the same stub fields the stream writes through `applyToStubs`, so a one-shot read
    /// and the stream never disagree — mirroring the production single source of truth.
    func snapshot() async -> VisualInboxSnapshot {
        lock.lock()
        defer { lock.unlock() }
        snapshotCount += 1
        return VisualInboxSnapshot(
            state: stubState,
            messages: stubMessages,
            unopenedCount: stubMessages.filter { !$0.opened }.count,
            templatesJSON: stubTemplates,
            themeJSON: stubTheme
        )
    }

    func observe() -> AsyncStream<VisualInboxSnapshot> {
        AsyncStream { continuation in
            observeLock.lock()
            observeContinuation = continuation
            let initial = initialSnapshot
            observeLock.unlock()
            if let initial = initial {
                // Keep the one-shot accessors consistent with what `observe()` emits, mirroring
                // production where `refresh()` and `observe()` read the same data layer. Otherwise the
                // model's start-time `load()`→`refresh()` would race and overwrite the snapshot with
                // stale default stubs.
                applyToStubs(initial)
                continuation.yield(initial)
            }
        }
    }

    /// Pushes a snapshot to the active `observe()` subscriber, simulating a data-layer change.
    func emit(_ snapshot: VisualInboxSnapshot) {
        observeLock.lock()
        let continuation = observeContinuation
        observeLock.unlock()
        applyToStubs(snapshot)
        continuation?.yield(snapshot)
    }

    /// Mirrors a snapshot into the one-shot stub fields so `state()/messages()/...` agree with the
    /// stream, matching the production data layer's single source of truth.
    private func applyToStubs(_ snapshot: VisualInboxSnapshot) {
        stubState = snapshot.state
        stubMessages = snapshot.messages
        stubTemplates = snapshot.templatesJSON
        stubTheme = snapshot.themeJSON
    }

    /// Waits until an `observe()` subscriber has wired up its continuation.
    func waitForObserverReady() async {
        for _ in 0 ..< 200 {
            observeLock.lock()
            let ready = observeContinuation != nil
            observeLock.unlock()
            if ready { return }
            try? await Task.sleep(nanoseconds: 1000000) // 1ms
        }
    }

    func state() async -> VisualInboxState {
        stubState
    }

    func messages() async -> [VisualInboxMessageSnapshot] {
        stubMessages
    }

    func unopenedCount() async -> Int {
        stubMessages.filter { !$0.opened }.count
    }

    func templatesJSON() async -> [String: Any]? {
        stubTemplates
    }

    func themeJSON() async -> [String: Any]? {
        stubTheme
    }

    var stubChrome: VisualInboxChrome?

    func brandingChrome() async -> VisualInboxChrome? {
        stubChrome
    }

    /// Total number of `markOpened` attempts (including no-ops), for the retry test.
    private(set) var markAttempts: [String] = []

    @discardableResult
    func markOpened(messageId: String) async -> Bool {
        lock.lock()
        markAttempts.append(messageId)
        let didMark = !missingMessageIds.contains(messageId)
        if didMark {
            markedOpenedIds.append(messageId)
        }
        lock.unlock()
        return didMark
    }

    @discardableResult
    func dismiss(messageId: String) async -> Bool {
        lock.lock()
        dismissedIds.append(messageId)
        let didDismiss = !missingMessageIds.contains(messageId)
        lock.unlock()
        return didDismiss
    }

    /// One recorded non-dismiss action routed through `handleMessageAction`.
    struct HandledAction: Equatable {
        let messageId: String
        let actionName: String
        let actionValue: String
    }

    /// Recorded non-dismiss actions routed through `handleMessageAction`, in order.
    private(set) var handledActions: [HandledAction] = []
    /// What `handleMessageAction` should report the host did (true = host handled → suppress nav).
    var stubHostHandled = false
    /// When true, `handleMessageAction` reports the message was missing from the store.
    var stubMessageMissing = false

    func handleMessageAction(messageId: String, actionName: String, actionValue: String) async -> VisualInboxActionOutcome {
        lock.lock()
        handledActions.append(HandledAction(messageId: messageId, actionName: actionName, actionValue: actionValue))
        let missing = stubMessageMissing
        let handled = stubHostHandled
        lock.unlock()
        if missing { return .messageMissing }
        return handled ? .handledByHost : .notHandled
    }

    /// When true, `notifyMessageShown` reports the message was missing (no-op) so the model releases
    /// its reservation.
    var stubShownMissing = false

    func notifyMessageShown(messageId: String) async -> Bool {
        lock.lock()
        shownIds.append(messageId)
        let missing = stubShownMissing
        lock.unlock()
        return !missing
    }

    /// Waits until the model's detached dismiss Task records at least `expected` dismisses.
    func waitForDismisses(expected: Int) async {
        for _ in 0 ..< 200 {
            lock.lock()
            let count = dismissedIds.count
            lock.unlock()
            if count >= expected { return }
            try? await Task.sleep(nanoseconds: 1000000) // 1ms
        }
    }

    func waitForSnapshots(expected: Int) async {
        for _ in 0 ..< 200 {
            lock.lock()
            let count = snapshotCount
            lock.unlock()
            if count >= expected { return }
            try? await Task.sleep(nanoseconds: 1000000) // 1ms
        }
    }

    /// Waits until the model's detached mark Task reaches the expected number of marks (or a budget
    /// elapses), so assertions are deterministic without relying on a fixed number of yields.
    func waitForMarks(expected: Int) async {
        for _ in 0 ..< 200 {
            lock.lock()
            let count = markedOpenedIds.count
            lock.unlock()
            if count >= expected { return }
            try? await Task.sleep(nanoseconds: 1000000) // 1ms
        }
    }

    /// Waits until the model's detached shown Task records at least `expected` shown reports.
    func waitForShown(expected: Int) async {
        for _ in 0 ..< 200 {
            lock.lock()
            let count = shownIds.count
            lock.unlock()
            if count >= expected { return }
            try? await Task.sleep(nanoseconds: 1000000) // 1ms
        }
    }

    /// Waits until the model's mark Task has ATTEMPTED at least `expected` marks (including no-ops).
    func waitForAttempts(expected: Int) async {
        for _ in 0 ..< 200 {
            lock.lock()
            let count = markAttempts.count
            lock.unlock()
            if count >= expected { return }
            try? await Task.sleep(nanoseconds: 1000000) // 1ms
        }
    }
}
