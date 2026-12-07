import Foundation

/// One `.scenario.ndjson` file of the data-pipelines suite: a header line, then `when` records (an
/// input), `then` records (an output the inputs cause: a hand-off to Segment or an HTTP request) and
/// `note` records. Only the
/// suite's vocabulary (`DataPipelinesVocabulary`) is read: an unknown record kind, input, output or
/// field is rejected by line, so a typo can't silently drop an input or a check.
///
/// Values stay `String`, as the hand-off log prints them.
struct ScenarioFile {
    let name: String
    let records: [ScenarioFileRecord]
    /// The header's `sdk_config`: the builder options this scenario sets on top of the suite's config.
    var sdkConfig = SdkConfig()
}

/// Builder options a scenario may set (`sdk_config` in its header); anything else is rejected.
struct SdkConfig {
    var trackApplicationLifecycleEvents = false

    private static let keys: Set<String> = ["track_application_lifecycle_events"]

    init() {}

    init(_ value: Any?, line: Int) throws {
        guard let value else { return }
        guard let options = value as? [String: Any] else {
            throw ScenarioFileLoader.LoadError.malformedLine(line, "sdk_config is not an object")
        }
        let unknown = Set(options.keys).subtracting(Self.keys)
        guard unknown.isEmpty else {
            throw ScenarioFileLoader.LoadError.malformedLine(line, "unknown sdk_config key(s) \(unknown.sorted())")
        }
        if let lifecycle = options["track_application_lifecycle_events"] {
            // JSON booleans arrive as NSNumber, which a number would pass for too
            guard let flag = lifecycle as? NSNumber, CFGetTypeID(flag) == CFBooleanGetTypeID() else {
                throw ScenarioFileLoader.LoadError.malformedLine(line, "track_application_lifecycle_events is not true or false")
            }
            self.trackApplicationLifecycleEvents = flag.boolValue
        }
    }
}

struct ScenarioFileRecord {
    enum Kind: String {
        case when
        case then
        /// Neither an input nor an assertion.
        case note
    }

    let kind: Kind
    /// Seconds since the header's `t0`; records with the same `at` form one group of inputs.
    let at: TimeInterval
    let ev: String
    let fields: [String: String]
    /// Its line in the file, 1-based, blank lines counted
    var line: Int = 0
    /// A `then`'s delegated fields (`DataPipelinesVocabulary.delegatedFields`) the output must carry
    /// anyway (`"carried"`); each is one the line states.
    var carried: Set<String> = []
}

/// What a data-pipelines scenario can say. The same files run on Android, so this is the harness's
/// contract (`mobile-replay-harness`, README "Data-pipelines scenarios"), not this SDK's.
enum DataPipelinesVocabulary {
    /// Each input, with the fields it takes; every one is required.
    static let inputs: [String: Set<String>] = [
        "process.start": ["session"],
        "api.initialize": [],
        "api.identify": ["user"],
        "api.track": ["event"],
        "api.screen": ["event"],
        "api.profile_attributes": ["attrs"],
        "api.device_attributes": ["attrs"],
        "api.clear_identify": [],
        "api.register_token": ["token"],
        "api.delete_token": [],
        "api.track_metric": ["delivery", "metric", "token"],
        "os.push_permission": ["granted"],
        "os.push_token": ["token"],
        "os.push_delivered": ["delivery", "token"],
        "os.silent_push": ["delivery", "token"],
        "os.push_opened": ["delivery", "token"],
        "os.app_backgrounded": [],
        "os.app_foregrounded": [],
        "api.read_identity": []
    ]

    /// The calls the SDK makes into Segment.
    static let segmentOutputs: Set<String> = ["segment.identify", "segment.track", "segment.screen", "segment.reset", "segment.alias"]

    /// The HTTP requests the SDK sends itself: `http.<method>`, lower case.
    static let httpPrefix = "http."

    /// An identity read's record: the getters as the caller read them, a nil one written as empty.
    static let identity = "sdk.identity"

    static func isOutput(_ ev: String) -> Bool {
        segmentOutputs.contains(ev) || isHttp(ev) || ev == identity
    }

    static func isHttp(_ ev: String) -> Bool {
        ev.hasPrefix(httpPrefix) && ev.count > httpPrefix.count && ev.dropFirst(httpPrefix.count).allSatisfy(\.isLowercase)
    }

    /// Outputs that name an event, and so need one.
    static let outputsWithEvent: Set<String> = ["segment.track", "segment.screen"]

    /// What a `then` can grade, besides `p.<key>` (a top-level property, trait or body property).
    /// `path` is an HTTP request's, relative to the API host.
    static let outputFields: Set<String> = ["event", "user", "anon", "token", "path"]

    /// Stamped after the hand-off (`user` and `anon` by Segment, `token` by the SDK's context plugin):
    /// the only fields an output may leave out, unless its line lists them under `"carried"`.
    static let delegatedFields: Set<String> = ["user", "anon", "token"]

    /// A `then` line's list of delegated fields its output must carry anyway.
    static let carriedKey = "carried"

    static let propertyPrefix = "p."

    static func isOutputField(_ key: String) -> Bool {
        outputFields.contains(key) || (key.hasPrefix(propertyPrefix) && key.count > propertyPrefix.count)
    }
}

enum ScenarioFileLoader {
    enum LoadError: Error, CustomStringConvertible {
        case unreadable(String)
        case missingHeader
        case malformedLine(Int, String)
        /// Every line reads, but together they don't make a scenario
        case invalid(String)

        var description: String {
            switch self {
            case .unreadable(let path): "cannot read scenario at \(path)"
            case .missingHeader: "first record is not k=scenario"
            case .malformedLine(let n, let why): "line \(n): \(why)"
            case .invalid(let why): why
            }
        }
    }

    static func load(path: String) throws -> ScenarioFile {
        guard let data = FileManager.default.contents(atPath: path),
              let text = String(data: data, encoding: .utf8)
        else { throw LoadError.unreadable(path) }
        return try parse(text)
    }

    static func parse(_ text: String) throws -> ScenarioFile {
        // Numbered as the file is, blank lines included, so a row can name a line
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
            .map { (number: $0.offset + 1, text: String($0.element)) }
            .filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        guard let first = lines.first,
              let head = try json(first.text, line: first.number) as? [String: Any],
              head["k"] as? String == "scenario"
        else { throw LoadError.missingHeader }

        var records: [ScenarioFileRecord] = []
        for (number, line) in lines.dropFirst() {
            guard let object = try json(line, line: number) as? [String: Any] else {
                throw LoadError.malformedLine(number, "not a JSON object")
            }
            guard let rawKind = object["k"] as? String, let kind = ScenarioFileRecord.Kind(rawValue: rawKind) else {
                throw LoadError.malformedLine(number, "unknown kind '\(object["k"] ?? "nil")'")
            }
            guard let ev = object["ev"] as? String else {
                throw LoadError.malformedLine(number, "no ev")
            }
            // Required: defaulting it to 0 would silently regroup the run
            guard let at = object["at"] as? Double else {
                throw LoadError.malformedLine(number, "no at")
            }
            // Only a `then` lists what it carries; anywhere else `carried` is an unknown field
            let listsCarried = kind == .then && object[DataPipelinesVocabulary.carriedKey] != nil
            var fields: [String: String] = [:]
            for (key, value) in object where !["k", "at", "ev"].contains(key) && !(listsCarried && key == DataPipelinesVocabulary.carriedKey) {
                fields[key] = stringify(value)
            }
            if let why = problem(kind, ev, fields) {
                throw LoadError.malformedLine(number, why)
            }
            let carried = try listsCarried ? Self.carried(object[DataPipelinesVocabulary.carriedKey], ev, fields, line: number) : []
            records.append(.init(kind: kind, at: at, ev: ev, fields: fields, line: number, carried: carried))
        }
        return try ScenarioFile(
            name: head["name"] as? String ?? "unnamed",
            records: records,
            sdkConfig: SdkConfig(head["sdk_config"], line: first.number)
        )
    }

    /// A `then`'s `carried`: distinct names of delegated fields, each one the line states.
    private static func carried(_ value: Any?, _ ev: String, _ fields: [String: String], line: Int) throws -> Set<String> {
        guard let names = value as? [String] else {
            throw LoadError.malformedLine(line, "\(ev): carried is not a list of field names")
        }
        for (index, name) in names.enumerated() {
            guard DataPipelinesVocabulary.delegatedFields.contains(name) else {
                throw LoadError.malformedLine(line, "\(ev): carried lists '\(name)', which is not one of user, anon, token")
            }
            guard fields[name] != nil else { throw LoadError.malformedLine(line, "\(ev): carried lists '\(name)', which the line doesn't state") }
            guard !names[..<index].contains(name) else { throw LoadError.malformedLine(line, "\(ev): carried lists '\(name)' twice") }
        }
        return Set(names)
    }

    /// Why a record is outside the vocabulary, or nil.
    private static func problem(_ kind: ScenarioFileRecord.Kind, _ ev: String, _ fields: [String: String]) -> String? {
        let keys = Set(fields.keys)
        switch kind {
        case .when:
            guard let takes = DataPipelinesVocabulary.inputs[ev] else { return "unknown input '\(ev)'" }
            if let unknown = keys.subtracting(takes).sorted().first { return "\(ev): unknown field '\(unknown)'" }
            if let missing = takes.subtracting(keys).sorted().first { return "\(ev): no \(missing)" }
        case .then:
            return outputProblem(ev, fields)
        case .note:
            break
        }
        return nil
    }

    /// Why a `then` record is outside the vocabulary, or nil.
    private static func outputProblem(_ ev: String, _ fields: [String: String]) -> String? {
        guard DataPipelinesVocabulary.isOutput(ev) else { return "unknown output '\(ev)'" }
        let isHttp = DataPipelinesVocabulary.isHttp(ev)
        // A misspelled field would otherwise drop its check without a word
        if let unknown = fields.keys.sorted().first(where: { !DataPipelinesVocabulary.isOutputField($0) || (!isHttp && $0 == "path") }) {
            return "\(ev): unknown field '\(unknown)'"
        }
        if DataPipelinesVocabulary.outputsWithEvent.contains(ev), fields["event"] == nil { return "\(ev): no event" }
        if isHttp, fields["path"] == nil { return "\(ev): no path" }
        return nil
    }

    /// Rendered as the tail prints it, so a field compares equal to the emitted string.
    private static func stringify(_ value: Any) -> String {
        if let string = value as? String { return string }
        if value is NSNull { return "null" }
        // `String(describing:)` would give a debug description nothing can compare against
        if value is [Any] || value is [String: Any] {
            guard let data = try? JSONSerialization.data(withJSONObject: value),
                  let json = String(data: data, encoding: .utf8)
            else { return String(describing: value) }
            return json
        }
        guard let number = value as? NSNumber else { return String(describing: value) }
        // `as? Bool` matches 1 too; only the CF type id tells a JSON boolean from a number.
        if CFGetTypeID(number) == CFBooleanGetTypeID() { return number.boolValue ? "true" : "false" }
        return number.stringValue
    }

    private static func json(_ line: String, line number: Int) throws -> Any {
        guard let data = line.data(using: .utf8) else {
            throw LoadError.malformedLine(number, "not utf8")
        }
        do {
            return try JSONSerialization.jsonObject(with: data)
        } catch {
            throw LoadError.malformedLine(number, "invalid JSON: \(error.localizedDescription)")
        }
    }
}

/// A record parsed from a log line's machine tail, ` || ev=… io=… key=value…`: each token splits at
/// its first `=`, and key and value are percent-decoded (`%XX` per UTF-8 byte, as `DataPipelineLogTail`
/// encodes them), so a field holds the plain value the SDK had. `key=` is an empty value.
struct LogTailRecord {
    /// A parser splits on the **last** occurrence, and only if the remainder is all `key=value`.
    static let delimiter = " || "

    /// Why a line can't be read: a harness error, never a grade.
    struct Malformed: Error, CustomStringConvertible {
        let description: String
    }

    let ev: String
    let io: String
    let fields: [String: String]

    static func parse(_ message: String) throws -> LogTailRecord {
        var fields = try tokens(message)
        guard let ev = fields.removeValue(forKey: "ev"), let io = fields.removeValue(forKey: "io") else {
            throw Malformed(description: "no ev or io")
        }
        return LogTailRecord(ev: ev, io: io, fields: fields)
    }

    /// Every decoded `key=value` of the tail, `ev` and `io` included.
    static func tokens(_ message: String) throws -> [String: String] {
        guard let range = message.range(of: delimiter, options: .backwards) else { throw Malformed(description: "no \"\(delimiter)\"") }
        var fields: [String: String] = [:]
        for token in message[range.upperBound...].split(separator: " ") {
            guard let equals = token.firstIndex(of: "="), equals != token.startIndex else {
                throw Malformed(description: "'\(token)' is not key=value")
            }
            let key = try decode(token[..<equals])
            guard fields[key] == nil else { throw Malformed(description: "\(key) given twice") }
            fields[key] = try decode(token[token.index(after: equals)...])
        }
        guard !fields.isEmpty else { throw Malformed(description: "empty tail") }
        return fields
    }

    /// The text with each `%XX` turned back into its byte; a `%` without two hex digits, or bytes that
    /// aren't UTF-8, is malformed.
    static func decode(_ text: Substring) throws -> String {
        var bytes: [UInt8] = []
        var index = text.utf8.startIndex
        let utf8 = text.utf8
        while index < utf8.endIndex {
            let byte = utf8[index]
            index = utf8.index(after: index)
            guard byte == UInt8(ascii: "%") else {
                bytes.append(byte)
                continue
            }
            guard let high = utf8[index...].first.flatMap(hexValue), let next = utf8.index(index, offsetBy: 1, limitedBy: utf8.endIndex),
                  let low = utf8[next...].first.flatMap(hexValue)
            else { throw Malformed(description: "bad escape in '\(text)'") }
            bytes.append(high << 4 | low)
            index = utf8.index(after: next)
        }
        guard let decoded = String(bytes: bytes, encoding: .utf8) else { throw Malformed(description: "'\(text)' is not UTF-8") }
        return decoded
    }

    private static func hexValue(_ byte: UInt8) -> UInt8? {
        switch byte {
        case UInt8(ascii: "0") ... UInt8(ascii: "9"): byte - UInt8(ascii: "0")
        case UInt8(ascii: "A") ... UInt8(ascii: "F"): byte - UInt8(ascii: "A") + 10
        case UInt8(ascii: "a") ... UInt8(ascii: "f"): byte - UInt8(ascii: "a") + 10
        default: nil
        }
    }
}
