import Foundation
import UserNotifications

/// What the OS hands the app for a Customer.io push: the notification request APNs delivered, with the
/// payload a Customer.io push carries, and the response the OS builds when the user taps it.
enum ReplayNotifications {
    static func request(deliveryId: String, token: String) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Replay"
        content.body = "Replay push \(deliveryId)"
        content.userInfo = [
            "aps": ["alert": ["title": "Replay", "body": "Replay push \(deliveryId)"], "mutable-content": 1],
            "CIO": ["push": ["body": "Replay push \(deliveryId)"]],
            "CIO-Delivery-ID": deliveryId,
            "CIO-Delivery-Token": token
        ]
        return UNNotificationRequest(identifier: "replay-\(deliveryId)", content: content, trigger: nil)
    }

    /// What APNs hands the app for a Customer.io silent push: no alert, background keys for the delivery.
    static func silentPushUserInfo(deliveryId: String, token: String) -> [AnyHashable: Any] {
        [
            "aps": ["content-available": 1],
            "CIO-Background-Delivery-ID": deliveryId,
            "CIO-Background-Delivery-Token": token
        ]
    }

    /// The default tap on `request`. The OS has no public way to build one, so it is decoded from the
    /// fields it archives (`ArchivedFields`), as tests build one elsewhere.
    static func tap(_ request: UNNotificationRequest) -> UNNotificationResponse? {
        guard let notification = UNNotification(coder: ArchivedFields.make(["request": request, "date": Date(timeIntervalSince1970: 0)])) else {
            return nil
        }
        return UNNotificationResponse(coder: ArchivedFields.make([
            "notification": notification,
            "actionIdentifier": UNNotificationDefaultActionIdentifier
        ]))
    }
}

/// A coder that answers each key from a dictionary, to decode the OS's notification objects.
private final class ArchivedFields: NSKeyedArchiver {
    private var values: [String: Any] = [:]

    static func make(_ values: [String: Any]) -> ArchivedFields {
        let coder = ArchivedFields(requiringSecureCoding: false)
        coder.values = values
        return coder
    }

    override func decodeObject(forKey key: String) -> Any? {
        values[key]
    }

    override func containsValue(forKey key: String) -> Bool {
        values[key] != nil
    }

    override func decodeInt64(forKey _: String) -> Int64 {
        0
    }

    override func decodeBool(forKey _: String) -> Bool {
        false
    }
}
