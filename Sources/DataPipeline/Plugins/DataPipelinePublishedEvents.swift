import CioAnalytics
import CioInternalCommon
import Foundation

/// This class serves as a centralized hub for dispatching events generated from DataPipeline module.
/// It is designed to reduce redundancy and enhance maintainability by funneling these operations through a single plugin.
/// This plugin allows for decoupled modules to subscribe and react to these events.
class DataPipelinePublishedEvents: EventPlugin {
    var type: CioAnalytics.PluginType = .before

    var analytics: CioAnalytics.Analytics?
    var eventBusHandler: EventBusHandler

    /// Message IDs of identify events that only set an attribute on a profile (an in-app button's action). They
    /// don't change who is identified, so other modules aren't told a profile was identified.
    private let attributeOnlyIdentifyIds = Synchronized<Set<String>>([])

    public required init(diGraph: DIGraphShared) {
        self.eventBusHandler = diGraph.eventBusHandler
    }

    /// Marks the identify event with `messageId` as attribute-only: it reaches the server, but no
    /// `ProfileIdentifiedEvent` is posted for it. Call before the event is processed.
    func markAttributeOnly(identifyMessageId messageId: String) {
        attributeOnlyIdentifyIds.mutating { _ = $0.insert(messageId) }
    }

    func identify(event: IdentifyEvent) -> IdentifyEvent? {
        if let messageId = event.messageId, attributeOnlyIdentifyIds.mutating({ $0.remove(messageId) }) != nil {
            return event
        }
        if let userId = event.userId {
            eventBusHandler.postEvent(ProfileIdentifiedEvent(identifier: userId))
        } else if let anonymousId = event.anonymousId {
            eventBusHandler.postEvent(AnonymousProfileIdentifiedEvent(identifier: anonymousId))
        }
        return event
    }

    func screen(event: ScreenEvent) -> ScreenEvent? {
        if let name = event.name {
            eventBusHandler.postEvent(ScreenViewedEvent(name: name))
        }
        return event
    }

    func reset() {
        eventBusHandler.postEvent(ResetEvent())
    }
}
