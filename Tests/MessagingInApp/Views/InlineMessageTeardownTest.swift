@testable import CioInternalCommon
@testable import CioMessagingInApp
@testable import CioMessagingInAppMocks
import SharedTests
import UIKit
import XCTest

/// Forwards everything to the real store manager, records dispatched actions, and owns each
/// subscription's comparator. `GistInlineMessageUIView` hands the store a comparator that holds the
/// view strongly, so whoever owns the comparator decides when the view is released. Owning it here
/// lets a test pick which side of the teardown race happens first.
private final class ComparatorOwningInAppMessageManager: InAppMessageManager {
    enum UnsubscribeTiming {
        /// The store drops the subscription before the dismissed state reaches the view.
        case releaseImmediately
        /// The store delivers the dismissed state first; the test releases the subscription later.
        case holdUntilReleased
    }

    private final class ComparatorBox {
        let compare: (InAppMessageState, InAppMessageState) -> Bool
        init(_ compare: @escaping (InAppMessageState, InAppMessageState) -> Bool) {
            self.compare = compare
        }
    }

    private let real: InAppMessageManager
    private let lock = NSLock()
    private var comparators: [ObjectIdentifier: ComparatorBox] = [:]
    private var heldUnsubscribes: [InAppMessageStoreSubscriber] = []
    private var actions: [InAppMessageAction] = []

    var unsubscribeTiming: UnsubscribeTiming = .releaseImmediately

    init(real: InAppMessageManager) {
        self.real = real
    }

    var dispatchedActions: [InAppMessageAction] {
        lock.lock()
        defer { lock.unlock() }
        return actions
    }

    var state: InAppMessageState {
        get async { await real.state }
    }

    var holdFetchCompletions = false
    private var heldFetches: [(completion: (InAppMessageState) -> Void, state: InAppMessageState)] = []

    func fetchState(_ completion: @escaping (InAppMessageState) -> Void) -> Task<InAppMessageState, Never> {
        guard holdFetchCompletions else { return real.fetchState(completion) }
        return real.fetchState { [weak self] state in
            self?.lock.lock()
            self?.heldFetches.append((completion, state))
            self?.lock.unlock()
        }
    }

    /// Delivers the states fetched earlier, as a callback that was queued before teardown would.
    func deliverHeldFetches() {
        lock.lock()
        let held = heldFetches
        heldFetches = []
        lock.unlock()
        held.forEach { $0.completion($0.state) }
    }

    func dispatch(action: InAppMessageAction, completion: (() -> Void)?) -> Task<Void, Never> {
        lock.lock()
        actions.append(action)
        lock.unlock()
        return real.dispatch(action: action, completion: completion)
    }

    func subscribe(
        comparator: @escaping (InAppMessageState, InAppMessageState) -> Bool,
        subscriber: InAppMessageStoreSubscriber
    ) -> Task<Void, Never> {
        let box = ComparatorBox(comparator)
        lock.lock()
        comparators[ObjectIdentifier(subscriber)] = box
        lock.unlock()
        return real.subscribe(comparator: { [weak box] oldState, newState in
            box?.compare(oldState, newState) ?? true
        }, subscriber: subscriber)
    }

    func unsubscribe(subscriber: InAppMessageStoreSubscriber) -> Task<Void, Never> {
        switch unsubscribeTiming {
        case .releaseImmediately:
            lock.lock()
            let released = comparators.removeValue(forKey: ObjectIdentifier(subscriber))
            lock.unlock()
            // Dropped outside the lock: releasing a comparator can deinit a view that calls back in here.
            _ = released
            return real.unsubscribe(subscriber: subscriber)
        case .holdUntilReleased:
            lock.lock()
            heldUnsubscribes.append(subscriber)
            lock.unlock()
            return Task {}
        }
    }

    /// Finishes held unsubscribes and drops every comparator, which releases the views they hold.
    func releaseHeldSubscriptions() {
        lock.lock()
        let subscribers = heldUnsubscribes
        var released = comparators
        heldUnsubscribes = []
        comparators = [:]
        lock.unlock()
        subscribers.forEach { real.unsubscribe(subscriber: $0) }
        released.removeAll()
    }
}

/// Whether a view has finished refreshing its state. Only used on the main actor.
private final class RefreshSignal {
    var fired = false
}

/// Records what a view tells its host.
private final class ViewDelegateSpy: GistInlineMessageUIViewDelegate {
    private let lock = NSLock()
    private var _noMessageToDisplayCount = 0
    var noMessageToDisplayCount: Int { lock.withLock { _noMessageToDisplayCount } }

    func onMessageRendered(width: CGFloat, height: CGFloat) {}
    func onNoMessageToDisplay() {
        lock.withLock { _noMessageToDisplayCount += 1 }
    }

    func onInlineButtonAction(message: Message, currentRoute: String, action: String, name: String) -> Bool {
        false
    }

    /// When set, `willChangeMessage` keeps its completion until the test calls `finishMessageChange()`,
    /// like a host whose cross-fade is still running.
    var holdMessageChange = false
    private var _heldCompletions: [() -> Void] = []
    var heldMessageChangeCount: Int { lock.withLock { _heldCompletions.count } }

    func willChangeMessage(newTemplateId: String, onComplete: @escaping () -> Void) {
        guard holdMessageChange else { return onComplete() }
        lock.withLock { _heldCompletions.append(onComplete) }
    }

    func finishMessageChange() {
        let held = lock.withLock { () -> [() -> Void] in
            defer { _heldCompletions = [] }
            return _heldCompletions
        }
        held.forEach { $0() }
    }
}

/// Records which thread each call ran on.
private final class ThreadRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var _onMain: [Bool] = []
    var onMain: [Bool] { lock.withLock { _onMain } }
    func record() {
        lock.withLock { _onMain.append(Thread.isMainThread) }
    }
}

/// Gives each manager its own engine mock, as production gives each its own `EngineWeb`.
private final class FreshEngineWebProvider: EngineWebProvider {
    private let lock = NSLock()
    // Weak, so the provider doesn't keep a released manager alive through its engine's delegate.
    private weak var _lastEngine: EngineWebInstanceMock?
    var lastEngine: EngineWebInstanceMock? { lock.withLock { _lastEngine } }

    func getEngineWebInstance(configuration: EngineWebConfiguration, state: InAppMessageState, message: Message) -> any EngineWebInstance {
        let engine = EngineWebInstanceMock()
        engine.underlyingView = UIView()
        lock.withLock { _lastEngine = engine }
        return engine
    }
}

/// MBL-2993: a released inline view must dismiss its message once, and run the cleanup that
/// follows a dismissal, whichever order its teardown and the store's callback run in.
class InlineMessageTeardownTest: IntegrationTest {
    private let engineWebProvider = FreshEngineWebProvider()
    private let gistProviderMock = GistProviderMock()
    private let globalEventListener = InAppEventListenerMock()
    private var inAppMessageManager: ComparatorOwningInAppMessageManager!

    private let message = Message(elementId: "banner", queueId: "inline-1")

    override func setUp() {
        super.setUp()
        // The engine mocks keep their delegate strongly, so they are left out of `mockCollection`: resetting one
        // there would release an `InlineMessageManager` from inside the mock's setter.
        MessagingInApp.shared.setEventListener(globalEventListener)
        mockCollection.add(mocks: [globalEventListener, gistProviderMock])

        diGraphShared.override(value: CioThreadUtil(), forType: ThreadUtil.self)
        diGraphShared.override(value: engineWebProvider, forType: EngineWebProvider.self)
        diGraphShared.override(value: gistProviderMock, forType: GistProvider.self)

        let realManager = InAppMessageStoreManager(
            logger: diGraphShared.logger,
            threadUtil: diGraphShared.threadUtil,
            logManager: diGraphShared.logManager,
            gistDelegate: diGraphShared.gistDelegate,
            anonymousMessageManager: diGraphShared.anonymousMessageManager,
            eventBusHandler: diGraphShared.eventBusHandler
        )
        inAppMessageManager = ComparatorOwningInAppMessageManager(real: realManager)
        diGraphShared.override(value: inAppMessageManager, forType: InAppMessageManager.self)
    }

    override func tearDown() {
        inAppMessageManager = nil
        super.tearDown()
    }

    // MARK: - Race order 1: the store drops the subscription before the dismissed state arrives

    @MainActor
    func test_releaseInlineView_whenSubscriptionDroppedBeforeDismissedStateArrives_thenDismissesOnceAndCleansUp() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        await showMessage()
        var wrapper: InlineMessageUIView? = InlineMessageUIView(elementId: "banner")
        await waitUntil { wrapper?.inAppMessageView?.inlineMessageManager != nil }
        weak var innerView = wrapper?.inAppMessageView
        let baseline = await settledBaseline(of: wrapper?.inAppMessageView)

        wrapper = nil // InlineMessageUIView.deinit -> teardownView(); the inner view goes with it.
        XCTAssertNil(innerView, "The inner view is released with its wrapper in this order")

        await assertDismissedOnceAndCleanedUp(since: baseline)
    }

    // MARK: - Race order 2: the dismissed state reaches the view before the store drops it

    @MainActor
    func test_releaseInlineView_whenDismissedStateArrivesBeforeSubscriptionDropped_thenDismissesOnceAndCleansUp() async {
        inAppMessageManager.unsubscribeTiming = .holdUntilReleased
        await showMessage()
        var wrapper: InlineMessageUIView? = InlineMessageUIView(elementId: "banner")
        await waitUntil { wrapper?.inAppMessageView?.inlineMessageManager != nil }
        weak var innerView = wrapper?.inAppMessageView
        let baseline = await settledBaseline(of: wrapper?.inAppMessageView)
        let refreshed = RefreshSignal()
        wrapper?.inAppMessageView?.refreshViewListener = { refreshed.fired = true }

        wrapper = nil
        XCTAssertNotNil(innerView, "The store's subscription keeps the inner view alive in this order")
        // Teardown clears the view's manager right away, so that can't tell when the store's `.dismissed` callback
        // arrived. The view refreshes once it has handled that callback.
        await waitUntil { refreshed.fired }
        inAppMessageManager.releaseHeldSubscriptions()
        XCTAssertNil(innerView)

        await assertDismissedOnceAndCleanedUp(since: baseline)
    }

    // MARK: - SwiftUI and wrapper bridge surfaces (release immediately)

    @MainActor
    func test_detachBridgeView_whenSubscriptionDroppedBeforeDismissedStateArrives_thenDismissesOnceAndCleansUp() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        await showMessage()
        let bridgeView = InlineMessageBridgeView()
        bridgeView.elementId = "banner"
        await waitUntil { bridgeView.inAppMessageView?.inlineMessageManager != nil }
        let baseline = await settledBaseline(of: bridgeView.inAppMessageView)

        bridgeView.onViewDetached() // what React Native's recycle and Flutter's dispose call

        await assertDismissedOnceAndCleanedUp(since: baseline)
    }

    @MainActor
    func test_dismantleSwiftUIView_whenSubscriptionDroppedBeforeDismissedStateArrives_thenDismissesOnceAndCleansUp() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        await showMessage()
        var uiView: GistInlineMessageUIView? = GistInlineMessageUIView(elementId: "banner")
        await waitUntil { uiView?.inlineMessageManager != nil }
        let baseline = await settledBaseline(of: uiView)

        // What `InlineMessageUIViewRepresentable.dismantleUIView` calls, then SwiftUI lets go of the view.
        uiView?.teardownView()
        uiView = nil

        await assertDismissedOnceAndCleanedUp(since: baseline)
    }

    // MARK: - Reviewer scenario: a stale ready callback lands after teardown

    @MainActor
    func test_teardown_whenStaleReadyStateArrivesAfterTeardown_thenDoesNotRecreateMessage() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        inAppMessageManager.holdFetchCompletions = true
        await showMessage()
        var uiView: GistInlineMessageUIView? = GistInlineMessageUIView(elementId: "banner")
        await waitUntil { uiView?.inlineMessageManager != nil } // the store callback rendered the message
        try? await Task.sleep(nanoseconds: 300000000) // the init-time fetch is now held with a .readyToEmbed state

        uiView?.teardownView()
        XCTAssertNil(uiView?.inlineMessageManager)

        inAppMessageManager.deliverHeldFetches() // the stale .readyToEmbed snapshot lands after teardown
        try? await Task.sleep(nanoseconds: 300000000)

        XCTAssertNil(uiView?.inlineMessageManager, "teardown must not be undone by a stale ready callback")
        let before = dismissCount
        uiView = nil
        try? await Task.sleep(nanoseconds: 300000000)
        XCTAssertEqual(dismissCount, before, "releasing the view dispatched another dismissal")
    }

    // MARK: - Reviewer scenario: the host's message-change transition ends after teardown

    @MainActor
    func test_teardown_whenMessageChangeCompletesAfterTeardown_thenDoesNotStartTheNewMessage() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        await showMessage()
        let delegate = ViewDelegateSpy()
        delegate.holdMessageChange = true
        var uiView: GistInlineMessageUIView? = GistInlineMessageUIView(elementId: "banner")
        uiView?.delegate = delegate
        await waitUntil { uiView?.inlineMessageManager != nil }
        _ = await settledBaseline()

        // A different message arrives for the element while the first is on screen: the host starts its transition.
        await inAppMessageManager.dispatch(action: .embedMessages(messages: [Message(elementId: "banner", queueId: "inline-2")])).value
        await waitUntil { delegate.heldMessageChangeCount > 0 }

        uiView?.teardownView()
        XCTAssertNil(uiView?.inlineMessageManager)

        delegate.finishMessageChange() // the transition ends after teardown
        try? await Task.sleep(nanoseconds: 300000000)

        XCTAssertNil(uiView?.inlineMessageManager, "a transition that ends after teardown must not start the new message")
        uiView = nil
    }

    @MainActor
    func test_messageChange_whenTransitionCompletesWhileViewIsLive_thenStartsTheNewMessage() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        await showMessage()
        let delegate = ViewDelegateSpy()
        delegate.holdMessageChange = true
        let uiView = GistInlineMessageUIView(elementId: "banner")
        uiView.delegate = delegate
        await waitUntil { uiView.inlineMessageManager != nil }
        _ = await settledBaseline()

        await inAppMessageManager.dispatch(action: .embedMessages(messages: [Message(elementId: "banner", queueId: "inline-2")])).value
        await waitUntil { delegate.heldMessageChangeCount > 0 }
        let first = uiView.inlineMessageManager?.currentMessage.queueId

        delegate.finishMessageChange()
        await waitUntil { uiView.inlineMessageManager?.currentMessage.queueId == "inline-2" }

        XCTAssertEqual(first, "inline-1")
        XCTAssertEqual(uiView.inlineMessageManager?.currentMessage.queueId, "inline-2")
        uiView.teardownView()
    }

    // MARK: - The host is still told there is no message, and cleanup runs on the main thread

    @MainActor
    func test_teardown_whenDismissedStateArrivesAfterTeardown_thenHostIsToldNoMessageToDisplay() async {
        inAppMessageManager.unsubscribeTiming = .holdUntilReleased
        await showMessage()
        let delegate = ViewDelegateSpy()
        var uiView: GistInlineMessageUIView? = GistInlineMessageUIView(elementId: "banner")
        uiView?.delegate = delegate
        await waitUntil { uiView?.inlineMessageManager != nil }
        _ = await settledBaseline()

        uiView?.teardownView()
        // The store's `.dismissed` callback still reaches the view: bridge hosts collapse their slot on it.
        await waitUntil { delegate.noMessageToDisplayCount > 0 }
        inAppMessageManager.releaseHeldSubscriptions()
        uiView = nil

        XCTAssertEqual(delegate.noMessageToDisplayCount, 1)
    }

    @MainActor
    func test_teardown_whenCalledOffMain_thenCleansUpOnMainAndDismissesOnce() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        await showMessage()
        var uiView: GistInlineMessageUIView? = GistInlineMessageUIView(elementId: "banner")
        await waitUntil { uiView?.inlineMessageManager != nil }
        let engine = await settledBaseline(of: uiView).engine
        let cleanupThreads = ThreadRecorder()
        engine?.cleanEngineWebClosure = { cleanupThreads.record() }

        do {
            let view = uiView
            await withCheckedContinuation { continuation in
                DispatchQueue.global().async {
                    view?.teardownView() // the view was released on a background thread
                    continuation.resume()
                }
            }
        }
        await waitUntil { uiView?.inlineMessageManager == nil }
        uiView = nil
        try? await Task.sleep(nanoseconds: 300000000)

        XCTAssertEqual(cleanupThreads.onMain, [true], "engine cleanup ran once, on the main thread")
        XCTAssertEqual(dismissCount, 1)
    }

    @MainActor
    func test_teardown_whenLastReferenceIsReleasedOffMain_thenStillCleansUpOnMain() async {
        inAppMessageManager.unsubscribeTiming = .releaseImmediately
        await showMessage()
        var uiView: GistInlineMessageUIView? = GistInlineMessageUIView(elementId: "banner")
        await waitUntil { uiView?.inlineMessageManager != nil }
        let baseline = await settledBaseline(of: uiView)
        let cleanupThreads = ThreadRecorder()
        baseline.engine?.cleanEngineWebClosure = { cleanupThreads.record() }

        // The only reference moves to a background thread, which tears the view down and lets it go before
        // the main-thread cleanup has run, like a wrapper whose deinit runs off main.
        final class LastReference: @unchecked Sendable {
            var view: GistInlineMessageUIView?
            init(_ view: GistInlineMessageUIView?) {
                self.view = view
            }
        }
        let last = LastReference(uiView)
        uiView = nil
        weak var released = last.view
        await withCheckedContinuation { continuation in
            DispatchQueue.global().async {
                last.view?.teardownView()
                last.view = nil
                continuation.resume()
            }
        }
        XCTAssertNil(released, "the view is gone before the main-thread cleanup runs")

        await assertDismissedOnceAndCleanedUp(since: baseline)
        XCTAssertEqual(cleanupThreads.onMain, [true], "engine cleanup ran once, on the main thread")
    }

    // MARK: - Helpers

    private func showMessage() async {
        await inAppMessageManager.dispatch(action: .setUserIdentifier(user: .random)).value
        await inAppMessageManager.dispatch(action: .processMessageQueue(messages: [message])).value
    }

    private var dismissCount: Int {
        inAppMessageManager.dispatchedActions.filter {
            if case .dismissMessage(let dismissed, _, _) = $0 { return dismissed.queueId == message.queueId }
            return false
        }.count
    }

    private struct Counts {
        /// The engine of the manager on screen once the view settled: the one teardown cleans.
        let engine: EngineWebInstanceMock?
        let cleanEngineWeb: Int
        let refetch: Int
    }

    /// A new inline view can render its message twice while it starts (its first store callback and its
    /// own state fetch), replacing the first manager and cleaning its engine. Let that settle, then
    /// count only what the teardown does. Each manager has its own engine, so a replaced manager
    /// released late can't clean the engine teardown is expected to clean.
    @MainActor
    private func settledBaseline(of view: GistInlineMessageUIView? = nil) async -> Counts {
        try? await Task.sleep(nanoseconds: 500000000)
        XCTAssertEqual(dismissCount, 0)
        let engine = view?.inlineMessageManager?.engine as? EngineWebInstanceMock
        if view != nil, engine == nil {
            XCTFail("The view on screen has no engine mock, so its cleanup can't be counted")
        }
        return Counts(
            engine: engine,
            cleanEngineWeb: engine?.cleanEngineWebCallsCount ?? 0,
            refetch: gistProviderMock.fetchUserMessagesFromRemoteQueueCallsCount
        )
    }

    @MainActor
    private func assertDismissedOnceAndCleanedUp(since baseline: Counts, file: StaticString = #file, line: UInt = #line) async {
        await waitUntil(file: file, line: line) { [message] in
            await self.inAppMessageManager.state.embeddedMessagesState.getMessage(forElementId: "banner") == .dismissed(message: message)
        }
        // A second dismissal, if any, is dispatched as the view is released; give it time to land.
        try? await Task.sleep(nanoseconds: 300000000)

        XCTAssertEqual(dismissCount, 1, "dismissMessage dispatched for the inline message", file: file, line: line)
        XCTAssertEqual(globalEventListener.messageDismissedCallsCount, 1, "messageDismissed listener calls", file: file, line: line)
        if let engine = baseline.engine {
            // A manager created after the baseline would make the counted engine a replaced one, whose cleanup isn't teardown's.
            XCTAssertTrue(engineWebProvider.lastEngine === engine, "the baseline engine is the last one created", file: file, line: line)
        }
        XCTAssertEqual((baseline.engine?.cleanEngineWebCallsCount ?? 0) - baseline.cleanEngineWeb, 1, "engine cleanup after the dismissal", file: file, line: line)
        XCTAssertEqual(gistProviderMock.fetchUserMessagesFromRemoteQueueCallsCount - baseline.refetch, 1, "queue refetch after the dismissal", file: file, line: line)
    }

    @MainActor
    private func waitUntil(
        timeout: TimeInterval = 3.0,
        file: StaticString = #file,
        line: UInt = #line,
        _ condition: @MainActor () async -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if await condition() { return }
            try? await Task.sleep(nanoseconds: 20000000)
        } while Date() < deadline
        XCTFail("Condition not met within \(timeout) seconds.", file: file, line: line)
    }
}
