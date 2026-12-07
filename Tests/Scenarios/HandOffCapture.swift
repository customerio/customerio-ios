@testable import CioDataPipelines
import Foundation

/// One record of a run, in the order it happened: a line the SDK's hand-off log wrote (an input it
/// received, `io=in`, or a call it made into Segment, `io=out`), a request the SDK sent through the
/// network stand-in (`io=out`, `http.<method>`), or a marker the runner wrote as it
/// reached an input (`io=feed`, or `io=skip` for one it can't feed). A marker names the input's
/// group, so the grader can tell whose window each hand-off fell in.
struct Emitted {
    let index: Int
    let ev: String
    let io: String
    let fields: [String: String]

    static let fed = "feed"
    static let skipped = "skip"
    static let handOff = "out"

    var isMarker: Bool { io == Self.fed || io == Self.skipped }

    var isHandOff: Bool { io == Self.handOff }

    /// The group of inputs a marker belongs to.
    var group: Int? { isMarker ? fields["group"].flatMap(Int.init) : nil }
}

/// The run's record stream: the runner's markers, every line the SDK writes (`DataPipelineLogTail`, through the
/// diagnostics test sink) and every request it sends, in the order they arrive.
final class HandOffCapture: @unchecked Sendable {
    private let lock = NSLock()
    private var emitted: [Emitted] = []
    private var malformed: [String] = []

    /// Routes every hand-off line the SDK writes here, until `stop`.
    func start() {
        DataPipelinesDiagnostics.setTestSink { [weak self] line in self?.ingest(line) }
    }

    func stop() {
        DataPipelinesDiagnostics.setTestSink(nil)
    }

    /// One line the SDK wrote.
    func ingest(_ message: String) {
        let parsed = Result { try LogTailRecord.parse(message) }
        lock.withLock {
            switch parsed {
            case .success(let record):
                emitted.append(Emitted(index: emitted.count, ev: record.ev, io: record.io, fields: record.fields))
            case .failure(let error):
                malformed.append("\(error): \(message)")
            }
        }
    }

    /// An output that doesn't come through the log: a request the SDK sent.
    func output(_ ev: String, _ fields: [String: String]) {
        lock.withLock {
            emitted.append(Emitted(index: emitted.count, ev: ev, io: Emitted.handOff, fields: fields))
        }
    }

    /// The runner reached `input`, the next of group `group`, and fed it or skipped it.
    func mark(group: Int, _ input: FileInput, fed: Bool) {
        lock.withLock {
            let fields = input.fields.merging(["group": String(group)]) { _, group in group }
            emitted.append(Emitted(index: emitted.count, ev: input.ev, io: fed ? Emitted.fed : Emitted.skipped, fields: fields))
        }
    }

    func snapshot() -> [Emitted] {
        lock.withLock { emitted }
    }

    func malformedLines() -> [String] {
        lock.withLock { malformed }
    }
}
