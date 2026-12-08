import CioDataPipelines
import Foundation
import ObjectiveC

/// Parity mode (`REPLAY_NETWORK=parity`, spike): Segment's requests are answered inside the run's
/// process instead of failing at a closed port, and each one is recorded, so a run says what the SDK
/// and Segment put on the wire. Two builds' records of the same scenario are compared by the harness
/// repo's `tools/parity_diff.py`; nothing here grades them.
///
/// Segment makes its own session from `URLSessionConfiguration.ephemeral`, so the interceptor adds
/// itself to every ephemeral configuration made after [install] (the OHHTTPStubs approach). No request
/// reaches the network: no server, no certificate. Android answers the same requests with a
/// `RequestFactory` given to Segment through the SDK's test seam (`ParityNetwork.kt`): same records,
/// same flow.
final class ParityInterceptor: URLProtocol {
    static let host = "parity.invalid"

    /// `host/path` without a scheme, as the config builder takes both hosts.
    static let apiHost = "\(host)/v1"

    struct Request {
        let index: Int
        let step: Int
        let method: String
        /// The host the request was meant for: `host` is a parity fact too.
        let host: String
        let path: String
        let body: Data?
        /// Where the body came from: `httpBody`, `stream`, `file`, or `none`.
        let bodySource: String
    }

    private static let lock = NSLock()
    private static var received: [Request] = []
    private static var step = 0

    static var isOn: Bool { ScenarioFiles.environment("REPLAY_NETWORK") == "parity" }

    static func requests() -> [Request] {
        locked { received }
    }

    static func nextStep() {
        locked { step += 1 }
    }

    /// Events received so far, over every batch.
    static func eventCount() -> Int {
        requests().reduce(0) { count, request in
            let batch = request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }?["batch"] as? [Any]
            return count + (batch?.count ?? 0)
        }
    }

    private static func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    // MARK: URLProtocol

    // In parity mode every request of an ephemeral session is answered here, whatever its host:
    // nothing a run sends may reach the network. (Segment uploads to its own default host when it
    // has no settings, not to the configured one.)
    // swiftlint:disable:next static_over_final_class
    override class func canInit(with request: URLRequest) -> Bool {
        isOn
    }

    // swiftlint:disable:next static_over_final_class
    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let (body, source) = Self.body(of: request)
        let path = request.url?.path ?? ""
        let host = request.url?.host ?? ""
        // Uploads succeed and are recorded; the settings fetch fails, so Segment keeps the SDK's
        // default settings, as when the CDN can't be reached, and isn't recorded (Segment skips it
        // under tests anyway; Android records none either)
        let isSettings = path.hasSuffix("/settings")
        if !isSettings {
            Self.locked {
                Self.received.append(Request(index: Self.received.count, step: Self.step, method: request.httpMethod ?? "GET", host: host, path: path, body: body, bodySource: source))
            }
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: isSettings ? 404 : 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data((isSettings ? "" : "{}").utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func body(of request: URLRequest) -> (Data?, String) {
        if let body = request.httpBody { return (body, "httpBody") }
        if let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var data = Data()
            var buffer = [UInt8](repeating: 0, count: 64 * 1024)
            while stream.hasBytesAvailable {
                let read = stream.read(&buffer, maxLength: buffer.count)
                if read <= 0 { break }
                data.append(buffer, count: read)
            }
            return (data, "stream")
        }
        return (nil, "none")
    }

    // MARK: Installing

    /// Once per process, before the SDK builds Segment: every ephemeral configuration made from now on
    /// starts with this interceptor.
    static func install() {
        _ = swizzled
    }

    private static let swizzled: Void = {
        let selector = NSSelectorFromString("ephemeralSessionConfiguration")
        guard let method = class_getClassMethod(URLSessionConfiguration.self, selector) else { return }
        typealias Original = @convention(c) (AnyClass, Selector) -> URLSessionConfiguration
        let original = unsafeBitCast(method_getImplementation(method), to: Original.self)
        let replacement: @convention(block) (AnyClass) -> URLSessionConfiguration = { type in
            let configuration = original(type, selector)
            configuration.protocolClasses = [ParityInterceptor.self] + (configuration.protocolClasses ?? [])
            return configuration
        }
        method_setImplementation(method, imp_implementationWithBlock(replacement))
    }()
}

/// A parity run's record: `network/<scenario>-rep<rep>.ndjson` under the results directory, in the
/// same shape as Android's, so `parity_diff.py` reads both.
enum ParityRecords {
    static func write(writeKey: String, requests: [ParityInterceptor.Request], emitted: [Emitted]) {
        guard let results = ScenarioFiles.environment("CIO_DATAPIPELINES_RESULTS") else { return }
        let directory = URL(fileURLWithPath: results).appendingPathComponent("network")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // writeKey is "replay-<scenario>-<rep>"
        let name = writeKey.dropFirst("replay-".count)
        guard let dash = name.lastIndex(of: "-") else { return }
        let file = directory.appendingPathComponent("\(name[..<dash])-rep\(name[name.index(after: dash)...]).ndjson")

        var lines: [String] = []
        for request in requests {
            let base: [String: Any] = ["source": "segment", "request": request.index, "step": request.step, "method": request.method, "host": request.host, "path": request.path, "body_source": request.bodySource]
            let parsed = request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            if let parsed, let batch = parsed["batch"] as? [Any] {
                let envelope = parsed.filter { $0.key != "batch" }
                for (position, event) in batch.enumerated() {
                    var line = base
                    line["position"] = position
                    line["envelope"] = envelope
                    line["event"] = event
                    lines.append(json(line))
                }
            } else {
                var line = base
                line["body"] = request.body.flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
                lines.append(json(line))
            }
        }
        for record in emitted where record.isHandOff && record.ev.hasPrefix("http.") {
            lines.append(json(["source": "sdk", "ev": record.ev, "fields": record.fields]))
        }
        try? (lines.joined(separator: "\n") + "\n").write(to: file, atomically: true, encoding: .utf8)
    }

    private static func json(_ object: [String: Any]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else { return "{}" }
        return String(bytes: data, encoding: .utf8) ?? "{}"
    }
}

/// Resumes a continuation once, whichever of two callbacks comes first.
final class OnceFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var claimed = false

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if claimed { return false }
        claimed = true
        return true
    }
}
