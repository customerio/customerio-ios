import CryptoKit
import Foundation
import Testing

/// One run of one scenario file.
struct ReplayCase: Sendable, CustomTestStringConvertible {
    let name: String
    let rep: Int
    let path: String

    var testDescription: String { "\(name) rep \(rep)" }
}

/// Replays the data-pipelines scenario files (`ScenarioFiles`) against the SDK as an app with the APN
/// push module links it, writes one result row per run (its notes and record-stream hash) and dumps
/// the run's record stream beside it. A case fails only when the
/// harness can't do its job (a file or a hand-off line it can't read, or the hang limit); an input it can't feed is a
/// note on the row, and the run goes on without it. `mobile-replay-harness`'s
/// `tools/datapipelines_gate.py` grades each dump against the file's `then` lines and decides, against
/// the platform's known-failure list, whether a violation or a note is a known failure.
///
/// Env (prefix `TEST_RUNNER_` under `xcodebuild`, `SIMCTL_CHILD_` under `simctl spawn`):
/// CIO_DATAPIPELINES_SCENARIOS (see `ScenarioFiles`), CIO_DATAPIPELINES_RESULTS (the directory rows go
/// to), CIO_DATAPIPELINES_REPS (default 5), CIO_DATAPIPELINES_ONLY (comma-separated names, default
/// all), CIO_DATAPIPELINES_REP (one rep number, default every rep: `run.sh` gives each scenario run its
/// own test process with ONLY and REP), CIO_DATAPIPELINES_MUTATION (a `StreamMutation` raw value).
/// `run.sh` writes the run's
/// `manifest.json` itself, before any run starts.
@Suite("Replay files", .serialized)
@MainActor
struct ReplayFileTests {
    /// A hang fails its own case at the limit instead of stopping the whole run. A case takes well
    /// under a second.
    @available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
    @Test(.timeLimit(.minutes(1)), arguments: ReplayFileTests.cases)
    func replay(_ replayCase: ReplayCase) async throws {
        let scenario = try ScenarioFiles.load(URL(fileURLWithPath: replayCase.path))
        let runner = ReplayRunner(writeKey: "replay-\(replayCase.name)-\(replayCase.rep)")
        let run = await runner.run(scenario)
        let mutation = ScenarioFiles.environment("CIO_DATAPIPELINES_MUTATION").flatMap(StreamMutation.init(rawValue:))
        let result = RunResult(emitted: mutation?.apply(run.emitted) ?? run.emitted, notes: run.notes, harnessErrors: run.harnessErrors)

        ResultsLog.append(replayCase, result: result)
        ResultsLog.storage(scenario: replayCase.name, rep: replayCase.rep, files: run.storage)
        ResultsLog.dump(scenario: replayCase.name, rep: replayCase.rep, emitted: result.emitted)
        for error in result.harnessErrors {
            Issue.record("hand-off line the harness can't read: \(error)")
        }
    }

    static let cases: [ReplayCase] = {
        let reps = ScenarioFiles.environment("CIO_DATAPIPELINES_REPS").flatMap(Int.init) ?? 5
        let onlyRep = ScenarioFiles.environment("CIO_DATAPIPELINES_REP").flatMap(Int.init)
        let selected = ScenarioFiles.environment("CIO_DATAPIPELINES_ONLY").map { Set($0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }) }
        let files = ScenarioFiles.discover(in: ScenarioFiles.root).filter { selected?.contains(ScenarioFiles.name(of: $0)) ?? true }
        return files.flatMap { file in
            (onlyRep.map { [$0] } ?? Array(1 ... max(1, reps))).map { ReplayCase(name: ScenarioFiles.name(of: file), rep: $0, path: file.path) }
        }
    }()

    /// The run's records with anonymous ids and SDK instance numbers replaced by first-appearance
    /// aliases, hashed: every rep of a scenario should give the same hash.
    nonisolated static func streamHash(_ emitted: [Emitted]) -> String {
        var aliases: [String: [String: Int]] = [:]
        let text = emitted.map { record in
            let fields = record.fields.sorted { $0.key < $1.key }.map { key, value -> String in
                guard key == "anon" || key == "sdk" else { return "\(key)=\(value)" }
                if aliases[key, default: [:]][value] == nil { aliases[key, default: [:]][value] = aliases[key, default: [:]].count }
                return "\(key)=\(key)#\(aliases[key]![value]!)"
            }
            return "\(record.ev)|\(record.io)|\(fields.joined(separator: " "))"
        }.joined(separator: "\n")
        return SHA256.hash(data: Data(text.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}

/// One row per run in `CIO_DATAPIPELINES_RESULTS/results-<uuid>.ndjson`, read by the harness gate.
enum ResultsLog {
    private static let directory: URL? = ScenarioFiles.environment("CIO_DATAPIPELINES_RESULTS").map(URL.init(fileURLWithPath:))

    private static let file: URL? = directory?.appendingPathComponent("results-\(UUID().uuidString).ndjson")

    private static let lock = NSLock()

    /// Raw records, in emission order, what the harness grades: `dump/<scenario>-<rep>.txt`.
    static func dump(scenario: String, rep: Int, emitted: [Emitted]) {
        guard let directory else { return }
        let dir = directory.appendingPathComponent("dump")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let text = emitted.map { record in
            let fields = record.fields.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
            return "\(record.index) \(record.io) \(record.ev) \(fields)"
        }.joined(separator: "\n")
        try? (text + "\n").write(to: dir.appendingPathComponent("\(scenario)-\(rep).txt"), atomically: true, encoding: .utf8)
    }

    /// What the app's storage held after the run (normalized), for comparing builds:
    /// `storage/<scenario>-rep<rep>.json`.
    static func storage(scenario: String, rep: Int, files: [String: String]) {
        guard let directory,
              let data = try? JSONSerialization.data(withJSONObject: files, options: [.sortedKeys])
        else { return }
        let dir = directory.appendingPathComponent("storage")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? (data + Data("\n".utf8)).write(to: dir.appendingPathComponent("\(scenario)-rep\(rep).json"), options: .atomic)
    }

    static func append(_ replayCase: ReplayCase, result: RunResult) {
        guard let file else { return }
        let row: [String: Any] = [
            "platform": ScenarioFiles.platform,
            "scenario": replayCase.name,
            "rep": replayCase.rep,
            "mode": "deterministic",
            "notes": result.notes,
            "hash": ReplayFileTests.streamHash(result.emitted)
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]) else { return }
        lock.withLock {
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: file.path) {
                FileManager.default.createFile(atPath: file.path, contents: nil)
            }
            guard let handle = try? FileHandle(forWritingTo: file) else { return }
            handle.seekToEndOfFile()
            handle.write(data + Data("\n".utf8))
            handle.closeFile()
        }
    }
}
