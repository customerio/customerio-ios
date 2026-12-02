import Foundation

/**
 The keys for `KeyValueStorage`. Less error-prone then hard-coded strings.
 */
public enum KeyValueStorageKey: String {
    case identifiedProfileId
    case pushDeviceToken
    case pushDeviceTokenType
    case inAppUserQueueFetchCachedResponse
    // The identity the cached queue response was fetched for; a 304 for anyone else must not reuse it.
    case inAppUserQueueFetchCachedResponseOwner = "in_app_user_queue_fetch_cached_response_owner"
    case broadcastMessages = "broadcast_messages"
    case broadcastMessagesExpiry = "broadcast_messages_expiry"
    case broadcastMessagesTracking = "broadcast_messages_tracking"
    case inboxMessagesOpenedStatus = "inbox_messages_opened_status"
    // The workspace's priority waits, the device's clocks and the started showings. Kept through
    // reset, so nothing clears it by name.
    case inAppPriorityWaitState = "in_app_priority_wait_state"
    // Visual-inbox render assets, persisted (workspace-scoped) using the same key-value mechanism the
    // headless inbox uses for its queue response body. These hold the last-known payloads (no
    // wall-clock expiry); freshness is decided by once-per-session server revalidation, not a TTL.
    case inboxTemplatesCache = "inbox_templates_cache"
    case inboxBrandingCache = "inbox_branding_cache"
    case inboxEnabledFlag = "inbox_enabled_flag"
    case liveActivityRegistrations = "live_activity_registrations"
    case liveActivityDeliveries = "live_activity_deliveries"
}
