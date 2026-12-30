import CioInternalCommon
import Foundation

/// Product defaults for reserved actions, each decided here only.
enum ReservedActionPolicy {
    /// The message closes once a reserved action has run.
    static let dismissesMessageAfterAction = true

    /// How the message closes after a reserved action: like its close button, so a persistent message is recorded
    /// as shown and an anonymous broadcast as dismissed, and neither comes back.
    static func dismissal(of message: Message) -> InAppMessageAction {
        .dismissMessage(message: message, shouldLog: true, viaCloseAction: true)
    }
}

/// Knows the reserved actions this SDK version can run.
protocol ReservedActionPerforming {
    /// Reads what `action`, tapped in `message`, needs from the moment of the tap (such as the identified profile and
    /// the time), and returns the work that runs it. Returns nil when it doesn't know the action.
    ///
    /// Everything with an effect, logging included, belongs in the returned work: the work of a repeat tap is dropped.
    func prepare(_ action: ReservedAction, message: Message) -> (() -> Void)?
}

/// Runs each reserved action with its handler.
struct ReservedActionPerformer: ReservedActionPerforming {
    /// `customerio://track-event?name=<event>&properties=<url-encoded JSON object, optional>`
    static let trackEventHost = "track-event"
    /// `customerio://set-profile-attribute?name=<attribute>&value=<url-encoded JSON literal>`
    static let setProfileAttributeHost = "set-profile-attribute"

    let tapActions: TapActions

    func prepare(_ action: ReservedAction, message: Message) -> (() -> Void)? {
        switch action.host {
        case Self.trackEventHost:
            return tapActions.prepareTrackEvent(action)
        case Self.setProfileAttributeHost:
            return tapActions.prepareSetProfileAttribute(action)
        default:
            return nil
        }
    }
}

/// Takes the reserved `customerio://` actions out of the in-app tap path and runs them in the SDK.
///
/// One router serves one message display (it lives as long as its message manager), so it runs the first reserved
/// tap of that display and ignores the rest, which can arrive before the message has closed.
final class ReservedActionRouter {
    private let performer: ReservedActionPerforming
    private let logger: Logger
    private let dismiss: (Message) -> Void
    private let hasHandledReservedAction = Synchronized(false)

    init(performer: ReservedActionPerforming, logger: Logger, dismiss: @escaping (Message) -> Void) {
        self.performer = performer
        self.logger = logger
        self.dismiss = dismiss
    }

    /// Handles `action` when it is a reserved action the SDK knows and returns true; the caller then stops. Returns
    /// false for every other action, which the caller handles as before.
    ///
    /// `recordTap` records the tap the same way a normal button tap is recorded (click metric, listener callback).
    /// It runs for the first reserved tap only, so a repeat tap records nothing.
    func route(action: String, message: Message, recordTap: () -> Void) -> Bool {
        // Prepared before the tap is recorded: recording calls the app's listener, which could identify another profile.
        guard let reservedAction = ReservedAction(action: action),
              let runAction = performer.prepare(reservedAction, message: message)
        else { return false }

        let isFirstTap = !hasHandledReservedAction.atomicSetAndFetch(true)
        guard isFirstTap else {
            logger.logWithModuleTag(
                "Reserved action \(reservedAction.describeForLogs) ignored: a reserved action already ran for message \(message.describeForLogs)",
                level: .info
            )
            return true
        }

        logger.logWithModuleTag("Reserved action \(reservedAction.describeForLogs) tapped in message \(message.describeForLogs)", level: .info)
        recordTap()
        runAction()
        if ReservedActionPolicy.dismissesMessageAfterAction {
            dismiss(message)
        }
        return true
    }
}
