import CioInternalCommon
import Foundation
import UIKit

// Event listener for interactions and state changes to an inline inapp message that's rendered.
protocol GistInlineMessageUIViewDelegate: AnyObject {
    // After a message is finished rendering and the size may have changed.
    func onMessageRendered(width: CGFloat, height: CGFloat)
    // If there is no longer any messages to be shown.
    func onNoMessageToDisplay()
    // A custom action button is pressed.
    // @return if you handled the action yourself.
    func onInlineButtonAction(message: Message, currentRoute: String, action: String, name: String) -> Bool
    // If the inline View is going to show a different message. Example: When a user clicks "show another message" action buttons.
    func willChangeMessage(newTemplateId: String, onComplete: @escaping () -> Void)
}

/**
 UIView that can render and display an web in-app message.

 Responsibilities:
 * Given an elementId, it will get a message to display for that elementId.
 * Dynamically change the height and width of the UIView to match aspect ratio of the in-app message
 * Communicate events to a delegate. This allows you to customize the look of an inline message in your app!

 This UIView is designed to not be opinionated on how an inline in-app message is displayed in an app. Anyone (including customers) can create a wrapper around this UIView in their UIKit or SwiftUI app and modify how in-app messages are shown.
 */
class GistInlineMessageUIView: UIView {
    private var inAppMessageManager: InAppMessageManager {
        DIGraphShared.shared.inAppMessageManager
    }

    private var logger: Logger {
        DIGraphShared.shared.logger
    }

    var inAppMessageView: GistView? {
        subviews.first(where: { $0 is GistView }) as? GistView
    }

    // Can set in the constructor or can set later (like if you use Storyboards)
    public var elementId: String? {
        didSet {
            refreshView()
        }
    }

    private var contentSize: CGSize = .zero {
        didSet {
            // Notify the system that the intrinsic content size has changed
            invalidateIntrinsicContentSize()
        }
    }

    // How the View communicates the size of the in-app message that's rendered.
    // UIKit and SwiftUI frameworks use the intrinsicContentSize to adjust auto layout constraints automaticaly to display the View correctly.
    // Note: If you want to animate when the content size changes, create a wrapper around this View and listen to delegate events. The intrinsicContentSize instantly changes the size.
    override public var intrinsicContentSize: CGSize {
        contentSize
    }

    func updateContentSize(newHeight: CGFloat, newWidth: CGFloat) {
        contentSize = .init(width: newWidth, height: newHeight)
    }

    weak var delegate: GistInlineMessageUIViewDelegate?

    // When a fetch request is performed, it's an async operation to have the inline View notified about this fetch and the inline View processing the fetch.
    // There is currently no easy way to know when the inline View has finished processing the fetch.
    // This listener is a hack for our automated tests to know when the inline View has finished processing the fetch.
    //
    // See linear ticket MBL-427 to learn more about this limitation in our tests.
    var refreshViewListener: (() -> Void)?

    var inlineMessageManager: InlineMessageManager?

    // Determines if the View is already trying to show a message or not.
    private var isRenderingOrDisplayingAMessage: Bool {
        inlineMessageManager != nil
    }

    // Subscriber to listen to changes in InAppMessageState.
    private var inAppMessageStoreSubscriber: InAppMessageStoreSubscriber?

    public init(elementId: String) {
        super.init(frame: .zero)
        self.elementId = elementId

        // Setup the View and display a message, if one available. Since an elementId has been set.
        setupView()
        refreshView()
    }

    // This is called when the View is created from a Storyboard.
    required init?(coder: NSCoder) {
        super.init(coder: coder)

        setupView()
        // An element id will not be set yet. No need to check for messages to display.
    }

    deinit {
        dismissCurrentMessage()
    }

    private func setupView() {
        // Subscribe to changes in InAppMessageState to listen for new messages to display.
        inAppMessageStoreSubscriber = {
            let subscriber = InAppMessageStoreSubscriber { [weak self] state in
                // InAppMessageManager callback function might not be on UI thread.
                // Switch to UI thread to update UI.
                Task { @MainActor [weak self] in
                    self?.refreshView(state: state)
                }
            }
            // Subscribe to changes in `currentMessageState` property of `InAppMessageState`
            inAppMessageManager.subscribe(comparator: { oldState, newState in
                guard let elementId = self.elementId else { return true }

                return oldState.embeddedMessagesState.getMessage(forElementId: elementId) == newState.embeddedMessagesState.getMessage(forElementId: elementId)

            }, subscriber: subscriber)
            return subscriber
        }()
    }

    func teardownView() {
        guard let subscriber = inAppMessageStoreSubscriber else { return }

        logger.logWithModuleTag("Unsubscribing GistInlineMessageUIView from InAppMessageState", level: .debug)
        if let manager = inlineMessageManager {
            let message = manager.currentMessage
            inAppMessageManager.dispatch(action: .dismissMessage(message: message, shouldLog: false, viaCloseAction: false))
            // Clean up now instead of waiting for the store's `.dismissed` callback: the view can be
            // released before that callback runs, and `deinit` would then dismiss the message again.
            // Teardown runs on whichever thread released the view, and the web view is removed on main.
            let dismissed: InlineMessageState = .dismissed(message: message)
            if Thread.isMainThread {
                stopShowingMessageAndCleanup(messageState: dismissed)
            } else {
                // The view can be gone before this runs (its last release was the one that called teardown),
                // so the task owns the manager and doesn't rely on `self`.
                Task { @MainActor [weak self] in
                    Self.cleanUp(manager: manager, messageState: dismissed)
                    if let self, inlineMessageManager === manager { inlineMessageManager = nil }
                }
            }
        }
        inAppMessageManager.unsubscribe(subscriber: subscriber)
        inAppMessageStoreSubscriber = nil
    }

    private func dismissCurrentMessage() {
        // Teardown already dismissed the message and cleared the subscriber.
        guard inAppMessageStoreSubscriber != nil else { return }
        if let message = inlineMessageManager?.currentMessage {
            logger.logWithModuleTag("Dismissing current inline message: \(message.messageId)", level: .debug)
            inAppMessageManager.dispatch(action: .dismissMessage(message: message, shouldLog: false, viaCloseAction: false))
        }
    }

    private func refreshView(forceShowNextMessage: Bool = false) {
        inAppMessageManager.fetchState { [weak self] state in
            Task { @MainActor [weak self] in
                self?.refreshView(state: state, forceShowNextMessage: forceShowNextMessage)
            }
        }
    }

    // Updates the state of the View, if needed. Call as often as you need if an event happens that may cause the View to need to update.
    private func refreshView(state: InAppMessageState, forceShowNextMessage: Bool = false) {
        defer {
            // Always call the refreshViewListener at the end of the function to know processing is done.
            refreshViewListener?()
        }

        // we cannot check if a message is available until element id set on View.
        guard let elementId = elementId,
              let embeddedMessageState = state.embeddedMessagesState.getMessage(forElementId: elementId)
        else { return }

        switch embeddedMessageState {
        case .dismissed:
            stopShowingMessageAndCleanup(messageState: embeddedMessageState)
            delegate?.onNoMessageToDisplay()
        case .readyToEmbed:
            // Teardown clears the subscriber. A callback queued before it, holding an older state, must not
            // render into a view that is already torn down: the new manager would dismiss the message again.
            guard inAppMessageStoreSubscriber != nil else { break }
            displayInAppMessage(state: state, messageState: embeddedMessageState)
        case .embedded:
            // We are already displaying or rendering a messsage. Do not show another message until the current message is closed.
            // The main reason for this is when a message is tracked as "opened", the Gist backend will not return this message on the next fetch call.
            // We want to continue showing a message even if the fetch no longer returns the message and the message is currently visible.
            break
        }
    }

    private func displayInAppMessage(state: InAppMessageState, messageState: InlineMessageState) {
        guard let message = messageState.message else { return }

        // If a different message is currently being shown, we want to replace the currently shown message with new message.
        if isRenderingOrDisplayingAMessage {
            delegate?.willChangeMessage(newTemplateId: message.messageId) { [weak self] in
                // The host calls this when its transition ends, which can be after the view was torn down.
                // Teardown has already cleaned up and dismissed the old message, so don't start the new one.
                guard let self, inAppMessageStoreSubscriber != nil else { return }
                // After the delegate is done, cleanup resources since we no longer need to show the previous message.
                stopShowingMessageAndCleanup(messageState: messageState)
                beginShowing(state: state, message: message)
            }
        } else {
            beginShowing(state: state, message: message)
        }
    }

    // Call when you want to begin the process of showing a new message.
    private func beginShowing(state: InAppMessageState, message: Message) {
        // Create a new manager for this new message to display and then display the manager's WebView.
        let newInlineMessageManager = InlineMessageManager(state: state, message: message)
        newInlineMessageManager.inlineMessageDelegate = self

        let inlineView = newInlineMessageManager.inlineMessageView

        addSubview(inlineView)

        // Setup the WebView to be the same size as this View. When this View changes size, the WebView will change, too.
        inlineView.translatesAutoresizingMaskIntoConstraints = false // Required in order for this inline View to have full control over the AutoLayout constraints for the WebView.
        NSLayoutConstraint.activate([
            inlineView.topAnchor.constraint(equalTo: topAnchor),
            inlineView.leadingAnchor.constraint(equalTo: leadingAnchor),
            inlineView.trailingAnchor.constraint(equalTo: trailingAnchor),
            inlineView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        inlineMessageManager = newInlineMessageManager
    }

    private func stopShowingMessageAndCleanup(messageState: InlineMessageState) {
        // If a message is currently being shown, cleanup and remove the webview so we can begin showing a new message.
        // Cleanup needs to involve removing the WebView from it's superview and cleaning up the WebView's resources.
        if let manager = inlineMessageManager {
            Self.cleanUp(manager: manager, messageState: messageState)
        }
        inlineMessageManager = nil
    }

    private static func cleanUp(manager: InlineMessageManager, messageState: InlineMessageState) {
        manager.onMessageDismissed(messageState: messageState)
        manager.inlineMessageView.removeFromSuperview()
    }
}

extension GistInlineMessageUIView: InlineMessageManagerDelegate {
    // This function is called by WebView when the content's size changes.
    public func sizeChanged(width: CGFloat, height: CGFloat) {
        Task { @MainActor in // only update UI on main thread. This delegate function may not get called from UI thread.
            // We keep the width the same to what the customer set it as.
            // Update the height to match the aspect ratio of the web content.

            self.updateContentSize(newHeight: height, newWidth: width)
            self.delegate?.onMessageRendered(width: width, height: height)
        }
    }

    func onCloseAction() {
        Task { @MainActor in
            self.refreshView(forceShowNextMessage: true)
        }
    }

    // Called when "show another message" action button is clicked.
    func willChangeMessage(newTemplateId: String) {
        Task { @MainActor in
            self.delegate?.willChangeMessage(newTemplateId: newTemplateId, onComplete: {
                // Nothing to do when the animation is complete.
                // the sizeChanged function will be called when the next message is rendered. sizeChanged will animate in the message for us.
            })
        }
    }

    // This method is called by InlineMessageManager when custom action button is tapped
    // on an inline in-app message.
    func onInlineButtonAction(message: Message, currentRoute: String, action: String, name: String) -> Bool {
        guard let delegate = delegate else {
            return false
        }

        return delegate.onInlineButtonAction(message: message, currentRoute: currentRoute, action: action, name: name)
    }
}
