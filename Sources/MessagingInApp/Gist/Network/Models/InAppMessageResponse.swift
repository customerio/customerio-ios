import CioInternalCommon
import Foundation

/// Internal model representing the API response for in-app messages.
///
/// This model handles required fields from the API and maps to the domain model (Message).
struct InAppMessageResponse {
    let queueId: String
    let priority: Int
    let messageId: String
    let queuedAt: Date?
    let properties: [String: Any]?

    init(queueId: String, priority: Int, messageId: String, queuedAt: Date? = nil, properties: [String: Any]?) {
        self.queueId = queueId
        self.priority = priority
        self.messageId = messageId
        self.queuedAt = queuedAt
        self.properties = properties
    }

    init?(dictionary: [String: Any]) {
        guard let queueId = dictionary["queueId"] as? String,
              let priority = dictionary["priority"] as? Int,
              let messageId = dictionary["messageId"] as? String
        else {
            return nil
        }
        self.init(
            queueId: queueId,
            priority: priority,
            messageId: messageId,
            // Outside the guard: a message without a readable queued time is still a message.
            queuedAt: (dictionary["queuedAt"] as? String).flatMap(Date.fromIso8601WithMilliseconds),
            properties: dictionary["properties"] as? [String: Any]
        )
    }

    func toMessage() -> Message {
        Message(
            messageId: messageId,
            queueId: queueId,
            priority: priority,
            queuedAt: queuedAt,
            properties: properties
        )
    }
}
