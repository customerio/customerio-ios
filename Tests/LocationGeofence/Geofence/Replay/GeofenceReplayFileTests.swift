@testable import CioInternalCommon
@testable import CioLocationGeofence
import CryptoKit
import Foundation
import Testing

/// One run of one geofence scenario file.
struct GeofenceReplayCase: Sendable, CustomTestStringConvertible {
    let name: String
    let rep: Int
    let path: String

    var testDescription: String { "\(name) rep \(rep)" }
}

/// The geofence scenarios on the shared replay runner: `scripts/datapipelines-replay/run.sh --module
/// geofence` starts one test process per run (scenario x rep), and `mobile-replay-harness`'s gate
/// (`tools/datapipelines_gate.py --module geofence`) grades each dump with `tools/grade_geofence.py`
/// (iOS's ReplayMatcher rule) against `known-failures/geofence/ios.json`.
///
/// Each run replays its file with `ReplayRunner` on a `ReplayHarness`, as `ScenarioReplayTests` does,
/// with one difference: the location module's last known location follows the fixes it delivers
/// (`storesLastKnownLocation`), as on Android's runner. What `ScenarioReplayTests` asserts besides the
/// decisions (inputs with no seam, fetches and reads that diverged from the drive, OS callbacks
/// delivered before the SDK listened) becomes the row's notes, which the gate fails on unless a known
/// entry lists them. A case fails only when its file can't be read or its run throws.
///
/// No cases unless `run.sh` names a scenarios directory and a results directory, so this suite does
/// nothing in the package's own test runs. Env (from `run.sh`, through `SIMCTL_CHILD_`):
/// CIO_DATAPIPELINES_SCENARIOS, CIO_DATAPIPELINES_RESULTS, CIO_DATAPIPELINES_ONLY (one name),
/// CIO_DATAPIPELINES_REP and CIO_DATAPIPELINES_REPS.
@Suite("Geofence replay files", .serialized)
@MainActor
struct GeofenceReplayFileTests {
    @available(iOS 17.0, *)
    @Test(.enabled(if: ReplayRuntime.isMonitorAvailable), .timeLimit(.minutes(1)), arguments: GeofenceReplayFileTests.cases)
    func replay(_ replayCase: GeofenceReplayCase) async throws {
        let scenario: Scenario
        do {
            scenario = try ScenarioLoader.load(path: replayCase.path)
        } catch {
            GeofenceResults.append(replayCase, notes: ["unreadable: \(error)"], hash: "none")
            throw error
        }

        // Built inside `withTail`: the monitor's consumer task starts in init and must inherit the tail
        let markers = GeofenceMarkers()
        let (harness, run): (ReplayHarness, Result<ReplayRunner.Result, Error>) = await ReplayHarness.withTail {
            let harness = ReplayHarness()
            harness.storesLastKnownLocation = true
            do {
                return try (harness, .success(await ReplayRunner.run(scenario, on: harness) { markers.mark($0, on: harness) }))
            } catch {
                return (harness, .failure(error))
            }
        }
        defer {
            harness.detachFromBootstrap()
            harness.dwellScheduler.cancelAll()
        }

        let result: ReplayRunner.Result
        switch run {
        case .success(let value):
            result = value
        case .failure(let error):
            GeofenceResults.append(replayCase, notes: ["run threw: \(error)"], hash: "none")
            GeofenceResults.dump(replayCase, emitted: harness.emitted)
            throw error
        }

        let notes = Self.notes(result, harness)
        GeofenceResults.append(replayCase, notes: notes, hash: Self.streamHash(result.emitted))
        GeofenceResults.dump(replayCase, emitted: result.emitted)
    }

    /// What `ScenarioReplayTests.replay_givenRecordedDrive_expectRecordedDecisions` expects besides the
    /// decisions, as row notes.
    @available(iOS 17.0, *)
    private static func notes(_ result: ReplayRunner.Result, _ harness: ReplayHarness) -> [String] {
        var notes = result.unsupported.map { "unsupported input: \($0)" }
        if let fetches = harness.fetchAccounting() { notes.append("fetch accounting: \(fetches)") }
        if let pulls = harness.pullAccounting() { notes.append("pull accounting: \(pulls)") }
        if harness.conditionMonitor.deliveredWithNoSubscriber > 0 {
            notes.append("\(harness.conditionMonitor.deliveredWithNoSubscriber) OS callback(s) delivered before the SDK was listening")
        }
        if harness.visitMonitor.deliveredWithNoSubscriber > 0 {
            notes.append("\(harness.visitMonitor.deliveredWithNoSubscriber) visit(s) delivered before the SDK was listening")
        }
        return notes
    }

    /// The markers and the SDK's `io=out` records, hashed: every rep of a scenario should give the same
    /// one.
    nonisolated static func streamHash(_ emitted: [[String: String]]) -> String {
        let text = emitted.filter { $0["io"] == "marker" || $0["io"] == "out" }.map { record in
            GeofenceResults.line(record)
        }.joined(separator: "\n")
        return SHA256.hash(data: Data(text.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    static let cases: [GeofenceReplayCase] = {
        let environment = ProcessInfo.processInfo.environment
        guard environment["CIO_DATAPIPELINES_RESULTS"] != nil,
              let root = environment["CIO_DATAPIPELINES_SCENARIOS"].map(URL.init(fileURLWithPath:))
        else { return [] }
        let reps = environment["CIO_DATAPIPELINES_REPS"].flatMap(Int.init) ?? 1
        let onlyRep = environment["CIO_DATAPIPELINES_REP"].flatMap(Int.init)
        let selected = environment["CIO_DATAPIPELINES_ONLY"].map { Set($0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }) }
        let suffix = ".scenario.ndjson"
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []).filter { $0.hasSuffix(suffix) }.sorted()
        return names.compactMap { file -> GeofenceReplayCase? in
            let url = root.appendingPathComponent(file)
            let name = String(file.dropLast(suffix.count))
            guard selected?.contains(name) ?? true, GeofenceResults.runsHere(url) else { return nil }
            return GeofenceReplayCase(name: name, rep: 0, path: url.path)
        }.flatMap { file in
            (onlyRep.map { [$0] } ?? Array(1 ... max(1, reps))).map { GeofenceReplayCase(name: file.name, rep: $0, path: file.path) }
        }
    }()
}

/// Puts each input in the record stream right before it is fed, through the logger the SDK writes its
/// tail to, so markers and the SDK's records share one order.
@MainActor
final class GeofenceMarkers {
    private var count = 0

    @available(iOS 17.0, *)
    func mark(_ record: Scenario.Record, on harness: ReplayHarness) {
        // Only `key=value` tokens with no spaces: the tail parser drops anything else
        harness.logger.debug("replay input \(count) \(GeofenceLog.delimiter)ev=\(record.ev) io=marker at=\(record.at)", nil)
        count += 1
    }
}

/// The rows and dumps the harness gate reads, in the shared runner's formats (`ResultsLog` in
/// `ScenarioTests`): `results-<uuid>.ndjson` rows and `dump/<scenario>-<rep>.txt`.
enum GeofenceResults {
    private static let directory: URL? = ProcessInfo.processInfo.environment["CIO_DATAPIPELINES_RESULTS"].map(URL.init(fileURLWithPath:))

    private static let file: URL? = directory?.appendingPathComponent("results-\(UUID().uuidString).ndjson")

    private static let lock = NSLock()

    /// Module `geofence`, platform `ios` or `any`; a file whose header can't be read is kept, so its
    /// run fails by name.
    static func runsHere(_ file: URL) -> Bool {
        guard let text = try? String(contentsOf: file, encoding: .utf8),
              let line = text.split(separator: "\n").first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }),
              let header = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
              header["k"] as? String == "scenario"
        else { return true }
        return header["module"] as? String == "geofence" && ["ios", "any"].contains(header["platform"] as? String ?? "")
    }

    /// `<ev>|<io>|<sorted fields>`, the stream hash's line.
    static func line(_ record: [String: String]) -> String {
        let fields = record.filter { $0.key != "ev" && $0.key != "io" }.sorted { $0.key < $1.key }
        return "\(record["ev"] ?? "")|\(record["io"] ?? "")|" + fields.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
    }

    static func dump(_ replayCase: GeofenceReplayCase, emitted: [[String: String]]) {
        guard let directory else { return }
        let dir = directory.appendingPathComponent("dump")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let text = emitted.enumerated().map { index, record in
            let fields = record.filter { $0.key != "ev" && $0.key != "io" }.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
            return (["\(index)", record["io"] ?? "", record["ev"] ?? ""] + fields).joined(separator: " ")
        }.joined(separator: "\n")
        try? (text + "\n").write(to: dir.appendingPathComponent("\(replayCase.name)-\(replayCase.rep).txt"), atomically: true, encoding: .utf8)
    }

    static func append(_ replayCase: GeofenceReplayCase, notes: [String], hash: String) {
        guard let file else { return }
        let row: [String: Any] = [
            "platform": "ios",
            "scenario": replayCase.name,
            "rep": replayCase.rep,
            "mode": "deterministic",
            "notes": notes,
            "hash": hash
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
