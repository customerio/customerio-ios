import CioInternalCommon
import Foundation

/// The push primer role of a message.
enum PushPrimerRole: Equatable {
    /// Asks for notification permission: holds a `customerio://request-push-permission` button.
    case primer
    /// Sends the user to notification settings: holds a `customerio://open-notification-settings` button and no
    /// request-permission button.
    case winBack
}

/// Holds back a push primer that can't help with the current notification permission.
enum PushPrimerSkipRule {
    /// The reserved URLs, as a marketer writes them in a message.
    private static let requestPermissionUrl = "\(ReservedAction.scheme)://\(ReservedActionPerformer.requestPushPermissionHost)"
    private static let openSettingsUrl = "\(ReservedAction.scheme)://\(ReservedActionPerformer.openNotificationSettingsHost)"

    /// The one place that says whether `message` is a push primer, and which kind. Nil for every other message.
    ///
    /// Reads the message HTML the queue delivers (`properties.gist.encodedMessageHtml`, the HTML the renderer shows)
    /// and looks for a reserved URL. Kept on its own so a backend flag can replace the scan here alone.
    static func isPrimer(_ message: Message) -> PushPrimerRole? {
        guard let gist = message.properties["gist"] as? [String: Any],
              let encodedHtml = gist["encodedMessageHtml"] as? String,
              let html = EncodedMessageHtml.decode(encodedHtml)
        else { return nil }
        return role(html: html)
    }

    static func role(html: String) -> PushPrimerRole? {
        let html = html.lowercased()
        if html.contains(requestPermissionUrl) {
            return .primer
        }
        if html.contains(openSettingsUrl) {
            return .winBack
        }
        return nil
    }

    /// A primer shows only while iOS can still show the system prompt, so never once permission is granted.
    /// A win-back shows only once the user has declined, so never before the app has asked.
    /// While the permission is not read yet, both wait; the queue is checked again once it is read.
    static func shouldDisplay(role: PushPrimerRole?, permission: PushPermissionState?) -> Bool {
        guard let role else { return true }
        guard let permission else { return false }
        switch role {
        case .primer:
            return permission.canShowSystemPrompt
        case .winBack:
            return permission == .denied
        }
    }

    /// The check run on each candidate message, when the queue is processed and again right before it shows.
    /// Applies to modal messages only: embedded (inline) messages are never skipped.
    static func shouldDisplay(_ message: Message, logger: Logger) -> Bool {
        guard !message.isEmbedded, let role = isPrimer(message) else { return true }

        let permission = PushPermissionCache.current
        let display = shouldDisplay(role: role, permission: permission)
        if !display {
            logger.logWithModuleTag(
                "Skipping push \(role) message \(message.describeForLogs): notification permission is \(permission.map { "\($0)" } ?? "being read")",
                level: .info
            )
        }
        return display
    }
}

/// The last notification permission read, for the queue processor, which can't wait for an async read.
/// Refreshed by `PushPermissionMonitor`.
enum PushPermissionCache {
    /// The permission the last accepted read returned.
    @Atomic static var lastKnown: PushPermissionState?
    /// True while a read has started and not come back. The user may have just changed the permission in Settings.
    @Atomic static var isReading = false

    /// The permission the skip rule decides with: nil, so primers and win-backs wait, until the first read and
    /// while a newer read is in flight.
    static var current: PushPermissionState? {
        isReading ? nil : lastKnown
    }
}

/// Decodes `encodedMessageHtml`: base64 of zlib- or gzip-wrapped DEFLATE, which the renderer inflates with pako.
enum EncodedMessageHtml {
    static func decode(_ encodedHtml: String) -> String? {
        guard let data = Data(base64Encoded: encodedHtml, options: .ignoreUnknownCharacters),
              let deflate = rawDeflate(from: [UInt8](data)),
              let inflated = try? (deflate as NSData).decompressed(using: .zlib) as Data
        else { return nil }
        return String(data: inflated, encoding: .utf8)
    }

    /// Apple's `.zlib` algorithm reads raw DEFLATE, so the zlib or gzip wrapper is stripped first.
    static func rawDeflate(from bytes: [UInt8]) -> Data? {
        let isZlib = bytes.count > 6 && bytes[0] & 0x0F == 8 && (UInt16(bytes[0]) << 8 | UInt16(bytes[1])) % 31 == 0
        if isZlib {
            // 2-byte header, 4-byte Adler-32 trailer
            return Data(bytes[2 ..< bytes.count - 4])
        }
        let isGzip = bytes.count > 18 && bytes[0] == 0x1F && bytes[1] == 0x8B
        if isGzip {
            return gzipBody(bytes)
        }
        return nil
    }

    /// RFC 1952: 10-byte header, optional fields by flag, 8-byte CRC32 and size trailer.
    private static func gzipBody(_ bytes: [UInt8]) -> Data? {
        let flags = bytes[3]
        var index = 10
        if flags & 0x04 != 0, index + 1 < bytes.count { // FEXTRA
            index += 2 + (Int(bytes[index]) | Int(bytes[index + 1]) << 8)
        }
        for flag: UInt8 in [0x08, 0x10] where flags & flag != 0 { // FNAME, FCOMMENT: zero-terminated
            while index < bytes.count, bytes[index] != 0 {
                index += 1
            }
            index += 1
        }
        if flags & 0x02 != 0 { // FHCRC
            index += 2
        }
        guard index < bytes.count - 8 else { return nil }
        return Data(bytes[index ..< bytes.count - 8])
    }
}
