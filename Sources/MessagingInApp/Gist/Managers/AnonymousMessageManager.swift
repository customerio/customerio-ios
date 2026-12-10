import CioInternalCommon
import Foundation

/// Manages local storage and eligibility of anonymous (broadcast) in-app messages.
/// Anonymous messages are cached locally with a 60-minute expiry and filtered based on
/// frequency limits, delay periods, and dismiss status.
///
/// Storage keys use "broadcast_" prefix for backward compatibility with existing user data.
protocol AnonymousMessageManager: AutoMockable {
    /// Updates the local store of messages with a 60-minute expiry
    func updateMessagesLocalStore(messages: [Message])

    /// Returns all eligible messages based on frequency, delay, and dismiss rules
    func getEligibleMessages() -> [Message]

    /// Marks a message as seen (increments view counter)
    func markMessageAsSeen(messageId: String)

    /// Marks a message as dismissed
    func markMessageAsDismissed(messageId: String)
}

// sourcery: InjectRegisterShared = "AnonymousMessageManager"
// sourcery: InjectSingleton
class AnonymousMessageManagerImpl: AnonymousMessageManager {
    private let keyValueStorage: SharedKeyValueStorage
    private let dateUtil: DateUtil
    private let logger: Logger

    // Cache expiry duration: 60 minutes in milliseconds
    private let cacheExpiryDurationMillis: Double = 60 * 60 * 1000

    init(
        keyValueStorage: SharedKeyValueStorage,
        dateUtil: DateUtil,
        logger: Logger
    ) {
        self.keyValueStorage = keyValueStorage
        self.dateUtil = dateUtil
        self.logger = logger
    }

    // MARK: - Public Methods

    func updateMessagesLocalStore(messages: [Message]) {
        let anonymousMessages = messages.filter(\.isAnonymousMessage)

        // Get previous messages for cleanup comparison
        let previousMessages = (try? getStoredMessages()) ?? []

        if anonymousMessages.isEmpty {
            logger.logWithModuleTag("No anonymous messages in server response - clearing local storage as anonymous messages have expired", level: .debug)
            clearAllAnonymousData(previousMessages: previousMessages)
            return
        }

        // Store messages as JSON
        do {
            let messagesData = try serializeMessages(anonymousMessages)
            keyValueStorage.setString(messagesData, forKey: .broadcastMessages)

            // Set expiry timestamp (current time + 60 minutes)
            let expiryTime = dateUtil.now.millisecondsSince1970 + cacheExpiryDurationMillis
            keyValueStorage.setDouble(expiryTime, forKey: .broadcastMessagesExpiry)

            logger.logWithModuleTag("Saved \(anonymousMessages.count) anonymous messages to local store", level: .debug)

            // Clean up tracking data for messages no longer in the response
            cleanupExpiredAnonymousTracking(currentMessages: anonymousMessages, previousMessages: previousMessages)
        } catch {
            logger.logWithModuleTag("Failed to serialize anonymous messages: \(error)", level: .error)
        }
    }

    func getEligibleMessages() -> [Message] {
        // Check if cache has expired
        if isAnonymousMessagesExpired() {
            let previousMessages = (try? getStoredMessages()) ?? []
            logger.logWithModuleTag("Anonymous messages cache expired", level: .debug)
            clearAllAnonymousData(previousMessages: previousMessages)
            return []
        }

        // Retrieve stored messages
        guard let storedMessages = try? getStoredMessages() else {
            logger.logWithModuleTag("No anonymous messages in local store", level: .debug)
            return []
        }

        logger.logWithModuleTag("Retrieved \(storedMessages.count) anonymous messages from local store", level: .debug)

        // Filter based on eligibility rules
        let eligibleMessages = storedMessages.filter { message in
            isMessageEligible(message)
        }

        logger.logWithModuleTag("\(eligibleMessages.count) anonymous messages are eligible to display", level: .debug)
        return eligibleMessages
    }

    func markMessageAsSeen(messageId: String) {
        logger.logWithModuleTag("Marking anonymous message \(messageId) as seen", level: .debug)

        // Get frequency details from stored message JSON
        guard let frequency = getAnonymousFrequency(messageId: messageId) else {
            logger.logWithModuleTag("Could not find anonymous message details for \(messageId)", level: .debug)
            return
        }

        // Increment times shown counter
        var numberOfTimesShown = 0
        updateTracking(for: messageId) { tracking in
            tracking.timesShown += 1
            numberOfTimesShown = tracking.timesShown
        }

        // Apply frequency rules
        if frequency.count == 1 {
            // Mark as permanently dismissed for count=1
            updateTracking(for: messageId) { tracking in
                tracking.dismissed = true
            }
            logger.logWithModuleTag("Marked anonymous message \(messageId) as permanently dismissed (count=1)", level: .debug)
        } else if frequency.delay > 0 {
            // Set next show time based on delay
            let delayMilliseconds = Double(frequency.delay * 1000)
            let nextShowTimeMillis = dateUtil.now.millisecondsSince1970 + delayMilliseconds
            updateTracking(for: messageId) { tracking in
                tracking.nextShowTime = nextShowTimeMillis
            }

            let nextShowDate = Date.fromMillisecondsSince1970(nextShowTimeMillis)
            logger.logWithModuleTag("Marked anonymous message \(messageId) as seen, shown \(numberOfTimesShown) times, next show time: \(nextShowDate)", level: .debug)
        } else {
            logger.logWithModuleTag("Marked anonymous message \(messageId) as seen, shown \(numberOfTimesShown) times, no delay restriction", level: .debug)
        }
    }

    func markMessageAsDismissed(messageId: String) {
        logger.logWithModuleTag("Marking anonymous message \(messageId) as dismissed", level: .debug)

        // Get frequency details from stored message JSON
        guard let frequency = getAnonymousFrequency(messageId: messageId) else {
            logger.logWithModuleTag("Could not find anonymous message details for \(messageId)", level: .debug)
            return
        }

        // Check ignoreDismiss flag from message
        if frequency.ignoreDismiss {
            logger.logWithModuleTag("Anonymous message \(messageId) is set to ignore dismiss", level: .debug)
            return
        }

        // Mark as dismissed
        var trackingData = getTrackingData()
        var messageTracking = trackingData.tracking[messageId] ?? MessageTracking()
        messageTracking.dismissed = true
        trackingData.tracking[messageId] = messageTracking
        setTrackingData(trackingData)
        logger.logWithModuleTag("Marked anonymous message \(messageId) as dismissed and will not show again", level: .debug)
    }

    private func clearAllAnonymousData(previousMessages: [Message]) {
        // Clear message storage
        keyValueStorage.setString(nil, forKey: .broadcastMessages)
        keyValueStorage.setDouble(nil, forKey: .broadcastMessagesExpiry)

        // Clean up tracking data for all previous anonymous messages
        let messageIds = Set(previousMessages.map(\.messageId))
        messageIds.forEach { messageId in
            clearAnonymousTracking(messageId: messageId)
            logger.logWithModuleTag("Cleaned up tracking data for expired anonymous message: \(messageId)", level: .debug)
        }

        logger.logWithModuleTag("Cleared all anonymous message storage and tracking data", level: .debug)
    }

    // MARK: - Private Helper Methods

    private func isAnonymousMessagesExpired() -> Bool {
        guard let expiryTime = keyValueStorage.double(.broadcastMessagesExpiry) else {
            return true // If no expiry time is set, consider it expired
        }

        let currentTime = dateUtil.now.millisecondsSince1970
        return currentTime >= expiryTime
    }

    private func isMessageEligible(_ message: Message) -> Bool {
        guard let broadcast = message.gistProperties.broadcast else {
            return false // Not an anonymous message
        }

        let messageId = message.messageId
        let frequency = broadcast.frequency

        // Check dismiss status (matches Android order)
        if isAnonymousDismissed(messageId: messageId), !frequency.ignoreDismiss {
            logger.logWithModuleTag("Anonymous message \(messageId) dismissed and ignoreDismiss=false", level: .debug)
            return false
        }

        // Check if message is in delay period
        if isAnonymousInDelayPeriod(messageId: messageId) {
            logger.logWithModuleTag("Anonymous message \(messageId) in delay period", level: .debug)
            return false
        }

        // Check frequency limit
        let timesShown = getAnonymousTimesShown(messageId: messageId)
        if !frequency.isUnlimited, timesShown >= frequency.count {
            logger.logWithModuleTag("Anonymous message \(messageId) reached frequency limit (\(frequency.count))", level: .debug)
            return false
        }

        return true
    }

    // MARK: - Storage Access Helpers

    private func getTrackingData() -> MessagesTrackingData {
        guard let jsonString = keyValueStorage.string(.broadcastMessagesTracking),
              let jsonData = jsonString.data(using: .utf8),
              let trackingData = try? JSONDecoder().decode(MessagesTrackingData.self, from: jsonData)
        else {
            return MessagesTrackingData()
        }
        return trackingData
    }

    private func setTrackingData(_ data: MessagesTrackingData) {
        guard let jsonData = try? JSONEncoder().encode(data),
              let jsonString = String(data: jsonData, encoding: .utf8)
        else {
            logger.logWithModuleTag("Failed to encode tracking data", level: .error)
            return
        }
        keyValueStorage.setString(jsonString, forKey: .broadcastMessagesTracking)
    }

    private func updateTracking(for messageId: String, update: (inout MessageTracking) -> Void) {
        var trackingData = getTrackingData()
        var messageTracking = trackingData.tracking[messageId] ?? MessageTracking()
        update(&messageTracking)
        trackingData.tracking[messageId] = messageTracking
        setTrackingData(trackingData)
    }

    private func getAnonymousTimesShown(messageId: String) -> Int {
        getTrackingData().tracking[messageId]?.timesShown ?? 0
    }

    private func isAnonymousDismissed(messageId: String) -> Bool {
        getTrackingData().tracking[messageId]?.dismissed ?? false
    }

    private func isAnonymousInDelayPeriod(messageId: String) -> Bool {
        guard let nextShowTime = getTrackingData().tracking[messageId]?.nextShowTime else {
            return false
        }
        let currentTime = dateUtil.now.millisecondsSince1970
        return currentTime < nextShowTime
    }

    private func getAnonymousFrequency(messageId: String) -> BroadcastFrequency? {
        guard let storedMessages = try? getStoredMessages() else {
            return nil
        }
        let message = storedMessages.first { $0.messageId == messageId }
        return message?.gistProperties.broadcast?.frequency
    }

    private func getStoredMessages() throws -> [Message] {
        guard let jsonString = keyValueStorage.string(.broadcastMessages) else {
            return []
        }
        return try deserializeMessages(jsonString)
    }

    private func clearAnonymousTracking(messageId: String) {
        var trackingData = getTrackingData()
        trackingData.tracking.removeValue(forKey: messageId)
        setTrackingData(trackingData)
    }

    private func cleanupExpiredAnonymousTracking(currentMessages: [Message], previousMessages: [Message]) {
        let currentMessageIds = Set(currentMessages.map(\.messageId))
        let previousMessageIds = Set(previousMessages.map(\.messageId))
        let expiredMessageIds = previousMessageIds.subtracting(currentMessageIds)

        guard !expiredMessageIds.isEmpty else { return }

        expiredMessageIds.forEach { expiredId in
            clearAnonymousTracking(messageId: expiredId)
            logger.logWithModuleTag("Cleaned up tracking data for expired anonymous message: \(expiredId)", level: .debug)
        }

        logger.logWithModuleTag("Cleaned up tracking for \(expiredMessageIds.count) expired messages", level: .debug)
    }

    // MARK: - Serialization

    private func serializeMessages(_ messages: [Message]) throws -> String {
        // Convert messages to dictionary format for JSON serialization
        let messagesData = messages.map { message -> [String: Any] in
            [
                "messageId": message.messageId,
                "queueId": message.queueId as Any,
                "priority": message.priority as Any,
                // In the response's own format, which reads back as the same date.
                "queuedAt": message.queuedAt?.string(format: .iso8601WithMilliseconds) as Any,
                "properties": message.properties
            ]
        }

        let jsonData = try JSONSerialization.data(withJSONObject: messagesData, options: [])
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw NSError(domain: "AnonymousMessageManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to convert JSON data to string"])
        }

        return jsonString
    }

    private func deserializeMessages(_ jsonString: String) throws -> [Message] {
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw NSError(domain: "AnonymousMessageManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to convert string to JSON data"])
        }

        guard let messagesArray = try JSONSerialization.jsonObject(with: jsonData, options: []) as? [[String: Any]] else {
            throw NSError(domain: "AnonymousMessageManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid JSON format"])
        }

        return messagesArray.compactMap { dict -> Message? in
            guard let messageId = dict["messageId"] as? String else {
                return nil
            }

            let queueId = dict["queueId"] as? String
            let priority = dict["priority"] as? Int
            let queuedAt = (dict["queuedAt"] as? String).flatMap(Date.fromIso8601WithMilliseconds)
            let properties = dict["properties"] as? [String: Any]

            return Message(
                messageId: messageId,
                queueId: queueId,
                priority: priority,
                queuedAt: queuedAt,
                properties: properties
            )
        }
    }
}
