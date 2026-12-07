@_spi(Internal) import CioInternalCommon
import Foundation

/// The data-pipelines scenarios: one copy for both platforms, in the private
/// `mobile-replay-harness` repo (`scenarios/datapipelines`), never in this one.
/// `CIO_DATAPIPELINES_SCENARIOS` points the suite at that folder; under `xcodebuild` it must be
/// prefixed `TEST_RUNNER_`, or it is ignored without a word. There is no fallback: without it the
/// suite discovers nothing (so a full local test run never replays by accident), and the
/// self-tests still run.
enum ScenarioFiles {
    static let module = "datapipelines"
    static let suffix = ".scenario.ndjson"
    static let platform = "ios"

    /// Nil when the variable is unset or names no directory.
    static var root: URL? {
        guard let path = environment("CIO_DATAPIPELINES_SCENARIOS"), !path.isEmpty else { return nil }
        let url = URL(fileURLWithPath: path)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// This suite's files in `dir`: module `datapipelines`, platform `ios` or `any`. A file whose
    /// header can't be read is kept, so the run fails on it by name instead of dropping it.
    static func discover(in dir: URL?) -> [URL] {
        guard let dir else { return [] }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        return names.filter { $0.hasSuffix(suffix) }.sorted().map { dir.appendingPathComponent($0) }.filter { file in
            guard let header = header(file) else { return true }
            return header["module"] as? String == module && [platform, "any"].contains(header["platform"] as? String ?? "")
        }
    }

    static func name(of file: URL) -> String {
        String(file.lastPathComponent.dropLast(suffix.count))
    }

    /// The header line, or nil when there is none to read.
    private static func header(_ file: URL) -> [String: Any]? {
        guard let text = try? String(contentsOf: file, encoding: .utf8),
              let line = text.split(separator: "\n").first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }),
              let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
              object["k"] as? String == "scenario"
        else { return nil }
        return object
    }

    static func load(_ file: URL) throws -> FileScenario {
        try FileScenario(ScenarioFileLoader.load(path: file.path))
    }

    static func environment(_ name: String) -> String? {
        ProcessInfo.processInfo.environment[name]
    }
}

/// A `when` record, and how the runner feeds it.
struct FileInput {
    let ev: String
    let fields: [String: String]
    /// Nil when this suite has no way in for it: the run goes on without it.
    let feed: Input?
}

/// A `then` record: one output the file expects.
struct ExpectedHandOff {
    let ev: String
    let fields: [String: String]
    /// Its place in the file's record order (I3); nil for a delivery metric, which is unordered.
    let rank: Int?
    /// How details name it: its group, the call and its event (`at=2.0 segment.track e1`), with an
    /// ordinal when the group expects the same one more than once.
    let label: String
    /// Its line in the file, 1-based
    var line: Int = 0
    /// The delegated fields it must carry anyway (`"carried"`)
    var carried: Set<String> = []

    /// The call and the event it names, as the file spells them: `segment.track e1`.
    var call: String { Self.call(ev, fields) }

    /// A delivery metric: unordered, made at least once, and told apart by `identityFields`.
    var isMetric: Bool { Self.isMetric(fields) }

    static func call(_ ev: String, _ fields: [String: String]) -> String {
        [ev, fields["event"]].compactMap { $0 }.joined(separator: " ")
    }

    static func isMetric(_ fields: [String: String]) -> Bool {
        fields["event"] == FileScenario.deliveryMetric
    }

    /// What tells one delivery metric from another: its delivery and its metric.
    static let identityFields = ["p.deliveryId", "p.metric"]

    /// The call, and for a delivery metric the identity it states: `segment.track Report Delivery
    /// Event p.deliveryId=d1 p.metric=opened`.
    static func name(_ ev: String, _ fields: [String: String]) -> String {
        let identity = isMetric(fields) ? identityFields.compactMap { key in fields[key].map { "\(key)=\($0)" } } : []
        return ([call(ev, fields)] + identity).joined(separator: " ")
    }
}

/// The inputs that share one `at`, fed back to back, and the hand-offs they own.
struct InputGroup {
    let at: TimeInterval
    let inputs: [FileInput]
    let expected: [ExpectedHandOff]

    var label: String { Self.label(at) }

    /// `at=2.0`, as the file writes it.
    static func label(_ at: TimeInterval) -> String {
        "at=\(at == at.rounded() && abs(at) < 1e15 ? String(format: "%.1f", at) : String(at))"
    }
}

/// A file as the runner and grader need it: its groups of inputs in time order, each with the
/// hand-offs the file expects from it.
struct FileScenario {
    let name: String
    let groups: [InputGroup]
    let sdkConfig: SdkConfig

    /// Each input this suite can't feed, once, in file order.
    var unsupported: [String] {
        groups.flatMap(\.inputs).filter { $0.feed == nil }.map(\.ev).reduce(into: []) { seen, ev in
            if !seen.contains(ev) { seen.append(ev) }
        }
    }

    /// The note a run carries for an input it couldn't feed.
    static func unsupportedNote(_ ev: String) -> String {
        "unsupported input: \(ev)"
    }

    /// The delivery metric's event: the backend keeps the first copy of each, in any order, so it
    /// only has to be made once and is left out of the order check.
    static let deliveryMetric = "Report Delivery Event"

    init(_ file: ScenarioFile) throws {
        var groups: [(at: TimeInterval, inputs: [FileInput])] = []
        // `then` records in file order, each with its rank: the order the file expects them in
        var thens: [(record: ScenarioFileRecord, rank: Int?)] = []
        var session = 0
        for record in file.records {
            switch record.kind {
            case .when:
                if let last = groups.last?.at, record.at < last {
                    throw Self.error(file, "\(record.ev) at \(record.at) comes before the input at \(last)")
                }
                session = try Self.session(after: session, record, previousAt: groups.last?.at, file)
                let input = try FileInput(ev: record.ev, fields: record.fields, feed: Self.feed(record, file))
                if groups.last?.at == record.at {
                    groups[groups.count - 1].inputs.append(input)
                } else {
                    groups.append((record.at, [input]))
                }
            case .then:
                let ordered = !ExpectedHandOff.isMetric(record.fields)
                thens.append((record, ordered ? thens.filter { $0.rank != nil }.count : nil))
            case .note:
                continue
            }
        }
        let times = Set(groups.map(\.at))
        if let orphan = thens.first(where: { !times.contains($0.record.at) }) {
            throw Self.error(file, "then \(orphan.record.ev) at \(orphan.record.at) has no input at that time")
        }
        self.name = file.name
        self.sdkConfig = file.sdkConfig
        self.groups = groups.map { at, inputs in
            let own = thens.filter { $0.record.at == at }
            let calls = own.map { ExpectedHandOff.name($0.record.ev, $0.record.fields) }
            var seen: [String: Int] = [:]
            let expected = own.map { record, rank -> ExpectedHandOff in
                let call = ExpectedHandOff.name(record.ev, record.fields)
                seen[call, default: 0] += 1
                let ordinal = calls.filter { $0 == call }.count > 1 ? " #\(seen[call] ?? 0)" : ""
                return ExpectedHandOff(
                    ev: record.ev, fields: record.fields, rank: rank, label: "\(InputGroup.label(at)) \(call)\(ordinal)",
                    line: record.line, carried: record.carried
                )
            }
            return InputGroup(at: at, inputs: inputs, expected: expected)
        }
    }

    /// The session once `record` is fed: a `process.start` starts the next one, in a step of its own
    /// when it is a relaunch (earlier inputs of that step would still be running in the old process);
    /// any other input needs a started one.
    private static func session(after session: Int, _ record: ScenarioFileRecord, previousAt: TimeInterval?, _ file: ScenarioFile) throws -> Int {
        guard record.ev == "process.start" else {
            if session == 0 { throw error(file, "\(record.ev) at \(record.at) comes before the first process.start") }
            return session
        }
        guard Int(record.fields["session"] ?? "") == session + 1 else {
            throw error(file, "process.start at \(record.at) is session \(record.fields["session"] ?? "nil"), expected \(session + 1)")
        }
        if session > 0, previousAt == record.at {
            throw error(file, "process.start at \(record.at) (session \(session + 1)) shares its step with earlier inputs")
        }
        return session + 1
    }

    private static func error(_ file: ScenarioFile, _ why: String) -> Error {
        ScenarioFileLoader.LoadError.invalid("\(file.name): \(why)")
    }

    // The way in for each input, one case per input; nil for one this suite can't feed.
    // swiftlint:disable:next cyclomatic_complexity
    private static func feed(_ record: ScenarioFileRecord, _ file: ScenarioFile) throws -> Input? {
        // The vocabulary check made every field an input takes present
        let fields = record.fields
        func count(_ key: String) throws -> Int {
            guard let value = fields[key].flatMap(Int.init), value >= 0 else {
                throw error(file, "\(record.ev) at \(record.at): \(key) '\(fields[key] ?? "")' is not a count")
            }
            return value
        }
        switch record.ev {
        case "process.start": return .processStart(session: Int(fields["session"] ?? "") ?? 0)
        case "api.initialize": return .initialize
        case "api.identify": return .identify(userId: fields["user"] ?? "")
        case "api.track": return .track(name: fields["event"] ?? "")
        case "api.screen": return .screen(title: fields["event"] ?? "")
        case "api.profile_attributes": return try .setProfileAttributes(count: count("attrs"))
        case "api.device_attributes": return try .setDeviceAttributes(count: count("attrs"))
        case "api.clear_identify": return .clearIdentify
        case "api.register_token": return .registerDeviceToken(fields["token"] ?? "")
        case "api.delete_token": return .deleteDeviceToken
        case "api.read_identity": return .readIdentity
        case "api.track_metric":
            // A metric iOS has no case for can't be fed through the public call
            guard let metric = Metric.getEvent(from: fields["metric"] ?? "") else { return nil }
            return .trackMetric(deliveryId: fields["delivery"] ?? "", metric: metric, token: fields["token"] ?? "")
        case "os.push_permission":
            guard let granted = ["true": true, "false": false][fields["granted"] ?? ""] else {
                throw error(file, "os.push_permission at \(record.at): granted '\(fields["granted"] ?? "")' is not a boolean")
            }
            return .pushPermission(granted: granted)
        case "os.push_token":
            // An APNs token is bytes; files write them in hex so both platforms feed the same value
            guard let token = hexData(fields["token"] ?? "") else {
                throw error(file, "os.push_token at \(record.at): token '\(fields["token"] ?? "")' is not hex")
            }
            return .pushToken(token)
        case "os.push_delivered": return .pushDelivered(deliveryId: fields["delivery"] ?? "", token: fields["token"] ?? "")
        case "os.silent_push": return .silentPush(deliveryId: fields["delivery"] ?? "", token: fields["token"] ?? "")
        case "os.push_opened": return .pushOpened(deliveryId: fields["delivery"] ?? "", token: fields["token"] ?? "")
        case "os.app_backgrounded": return .appBackgrounded
        case "os.app_foregrounded": return .appForegrounded
        default: return nil
        }
    }

    /// Bytes from an even-length hex string, or nil.
    static func hexData(_ hex: String) -> Data? {
        guard !hex.isEmpty, hex.count.isMultiple(of: 2) else { return nil }
        var bytes: [UInt8] = []
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index ..< next], radix: 16) else { return nil }
            bytes.append(byte)
            index = next
        }
        return Data(bytes)
    }
}
