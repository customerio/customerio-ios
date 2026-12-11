@_spi(Internal) import CioInternalCommon
import Foundation

/// The network, for the requests the SDK sends itself (`HttpClient`, overridden in the graph). Each
/// request is an output, `http.<method>`, with what it carries: its `path` relative to the API host,
/// the body's `event` and `userId` (`user`), and the top-level values of the body's `properties`
/// (`p.<key>`); `host` is kept for reading, never graded. Every request succeeds, and the answer
/// comes when time passes. A file download is a `GET` that gets no file.
final class ReplayNetwork: HttpClient, @unchecked Sendable {
    private let lock = NSLock()
    /// The path of an API host (`/v1` for `cdp.customer.io/v1`), which `path` leaves out
    private let apiPath: String
    private let output: (String, [String: String]) -> Void
    /// Told when a request starts waiting for its answer
    private let onPending: () -> Void
    private var answers: [() -> Void] = []

    init(apiPath: String, onPending: @escaping () -> Void, output: @escaping (String, [String: String]) -> Void) {
        self.apiPath = apiPath
        self.onPending = onPending
        self.output = output
    }

    var hasPendingAnswers: Bool { lock.withLock { !answers.isEmpty } }

    func request(_ params: HttpRequestParams, onComplete: @escaping (Result<Data, HttpRequestError>) -> Void) {
        output("http.\(params.method.lowercased())", fields(params.url, body: params.body))
        lock.withLock { answers.append { onComplete(.success(Data())) } }
        onPending()
    }

    func downloadFile(url: URL, fileType: DownloadFileType, onComplete: @escaping (URL?) -> Void) {
        output("http.get", fields(url, body: nil))
        lock.withLock { answers.append { onComplete(nil) } }
        onPending()
    }

    /// Answers already queued still come when time passes, as a request in flight still completes.
    func cancel(finishTasks: Bool) {}

    /// Answers the requests sent so far in the order they were sent, and any sent while answering.
    /// True when there was one.
    @discardableResult
    func answerPending() -> Bool {
        var answered = false
        while let next = lock.withLock({ answers.isEmpty ? nil : answers.removeFirst() }) {
            next()
            answered = true
        }
        return answered
    }

    /// The process died: its requests never hear back.
    func dropPending() {
        lock.withLock { answers.removeAll() }
    }

    private func fields(_ url: URL, body: Data?) -> [String: String] {
        var fields: [String: String] = ["path": relativePath(url), "host": url.port.map { "\(url.host ?? ""):\($0)" } ?? url.host ?? ""]
        guard let body, let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] else { return fields }
        fields["event"] = json["event"] as? String
        fields["user"] = json["userId"] as? String
        for (key, value) in json["properties"] as? [String: Any] ?? [:] {
            if let value = Self.primitive(value) { fields["\(DataPipelinesVocabulary.propertyPrefix)\(key)"] = value }
        }
        return fields
    }

    private func relativePath(_ url: URL) -> String {
        let path = url.path
        guard !apiPath.isEmpty, path.hasPrefix(apiPath + "/") else { return path }
        return String(path.dropFirst(apiPath.count))
    }

    private static func primitive(_ value: Any) -> String? {
        switch value {
        case let string as String:
            return string
        case let number as NSNumber:
            // A JSON boolean is an NSNumber too; only its CF type tells it from 0 and 1
            if CFGetTypeID(number) == CFBooleanGetTypeID() { return number.boolValue ? "true" : "false" }
            return number.stringValue
        default:
            return nil
        }
    }
}
