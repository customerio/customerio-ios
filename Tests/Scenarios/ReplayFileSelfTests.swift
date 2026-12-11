@testable import CioDataPipelines
@_spi(Internal) import CioInternalCommon
import Foundation
import Testing

/// The suite must not be able to pass by accident: every way a scenario or a run can be wrong has
/// to show up as a violation or a rejected file, and an empty directory has to find nothing rather
/// than pass.
@Suite("Replay file self-tests")
struct ReplayFileSelfTests {
    private let header = #"{"k":"scenario","v":1,"name":"self","platform":"any","module":"datapipelines","t0":"2026-01-01T00:00:00.000+00:00","source":{"kind":"authored"}}"#
    private let start = #"{"k":"when","at":0.0,"ev":"process.start","session":1}"#
    private let initialize = #"{"k":"when","at":0.0,"ev":"api.initialize"}"#
    private let identify = #"{"k":"when","at":1.0,"ev":"api.identify","user":"A"}"#
    private let identified = #"{"k":"then","at":1.0,"ev":"segment.identify","user":"A","anon":"anon0"}"#
    private let track = #"{"k":"when","at":2.0,"ev":"api.track","event":"e1"}"#
    private let tracked = #"{"k":"then","at":2.0,"ev":"segment.track","event":"e1","user":"A","anon":"anon0"}"#

    /// The file's records after a first start and initialize, which are group 0.
    private func scenario(_ lines: String...) throws -> FileScenario {
        try FileScenario(ScenarioFileLoader.parse(([header, start, initialize] + lines).joined(separator: "\n")))
    }

    /// The file's `then` records as parsed, which the harness gate grades.
    private func thens(_ lines: String...) throws -> [ScenarioFileRecord] {
        try ScenarioFileLoader.parse(([header, start, initialize] + lines).joined(separator: "\n")).records.filter { $0.kind == .then }
    }

    private func marker(_ group: Int, _ ev: String, fed: Bool = true) -> Emitted {
        Emitted(index: 0, ev: ev, io: fed ? Emitted.fed : Emitted.skipped, fields: ["group": String(group)])
    }

    private func out(_ ev: String, _ fields: [String: String] = [:]) -> Emitted {
        Emitted(index: 0, ev: ev, io: Emitted.handOff, fields: fields)
    }

    /// The SDK's own input lines, which the grader leaves out.
    private func sdkInput(_ ev: String) -> Emitted {
        Emitted(index: 0, ev: ev, io: "in", fields: ["call": "1"])
    }

    private func stream(_ records: Emitted...) -> [Emitted] {
        stream(records)
    }

    /// The records numbered in the order given, as the capture numbers them.
    private func stream(_ records: [Emitted]) -> [Emitted] {
        records.enumerated().map { Emitted(index: $0.offset, ev: $0.element.ev, io: $0.element.io, fields: $0.element.fields) }
    }

    private var started: [Emitted] {
        [marker(0, "process.start"), marker(0, "api.initialize")]
    }

    /// identify(A), track(e1), as a correct run logs them: each call carries only what it names.
    private func run(_ identifyOut: Emitted? = nil, _ trackOut: Emitted? = nil) -> [Emitted] {
        let identifyOut = identifyOut ?? out("segment.identify", ["user": "A"])
        let trackOut = trackOut ?? out("segment.track", ["event": "e1"])
        return stream(started[0], started[1], marker(1, "api.identify"), sdkInput("api.identify"), identifyOut, marker(2, "api.track"), trackOut)
    }

    @Test
    func httpThenWithoutPathOrSegmentThenWithPath_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(track, #"{"k":"then","at":2.0,"ev":"http.post","event":"e1"}"#) }
        #expect(throws: (any Error).self) { try scenario(track, #"{"k":"then","at":2.0,"ev":"segment.track","event":"e1","path":"/track"}"#) }
        #expect(throws: (any Error).self) { try scenario(track, #"{"k":"then","at":2.0,"ev":"http.POST","path":"/track"}"#) }
    }

    @Test
    func sdkConfigInHeader_expectLifecycleEventsOnForThatScenarioOnly() throws {
        let withLifecycle = header.replacingOccurrences(of: "}}", with: #"},"sdk_config":{"track_application_lifecycle_events":true}}"#)

        #expect(try FileScenario(ScenarioFileLoader.parse([withLifecycle, start, initialize].joined(separator: "\n"))).sdkConfig.trackApplicationLifecycleEvents)
        #expect(try !scenario().sdkConfig.trackApplicationLifecycleEvents)
    }

    @Test
    func unknownOrNonBooleanSdkConfig_expectRejected() {
        for config in [#"{"track_lifecycle":true}"#, #"{"track_application_lifecycle_events":1}"#] {
            let header = header.replacingOccurrences(of: "}}", with: #"},"sdk_config":\#(config)}"#)
            #expect(throws: (any Error).self) { try ScenarioFileLoader.parse([header, start, initialize].joined(separator: "\n")) }
        }
    }

    // MARK: - Inputs

    @Test
    func pushInputs_expectFedThroughTheirEntryPoints() throws {
        let fileScenario = try scenario(
            #"{"k":"when","at":1.0,"ev":"os.push_token","token":"a1B2"}"#,
            #"{"k":"when","at":1.0,"ev":"os.push_delivered","delivery":"d1","token":"a1a1a1a1"}"#,
            #"{"k":"when","at":1.0,"ev":"os.silent_push","delivery":"d2","token":"a1a1a1a1"}"#,
            #"{"k":"when","at":1.0,"ev":"os.push_opened","delivery":"d1","token":"a1a1a1a1"}"#
        )
        #expect(fileScenario.groups[1].inputs.map(\.feed) == [
            .pushToken(Data([0xA1, 0xB2])),
            .pushDelivered(deliveryId: "d1", token: "a1a1a1a1"),
            .silentPush(deliveryId: "d2", token: "a1a1a1a1"),
            .pushOpened(deliveryId: "d1", token: "a1a1a1a1")
        ])
        #expect(fileScenario.unsupported.isEmpty)
    }

    @Test
    func pushTokenNotHex_expectRejected() {
        for token in ["tok1", "abc", ""] {
            #expect(throws: (any Error).self) { try scenario(#"{"k":"when","at":1.0,"ev":"os.push_token","token":"\#(token)"}"#) }
        }
    }

    @Test
    func inputThisSuiteCannotFeed_expectNotedAndTheFileStillAccepted() throws {
        let metric = #"{"k":"when","at":1.0,"ev":"api.track_metric","delivery":"d1","metric":"clicked","token":"a1a1a1a1"}"#
        let reported = #"{"k":"then","at":1.0,"ev":"segment.track","event":"Report Delivery Event"}"#
        let fileScenario = try scenario(metric, reported, track, #"{"k":"then","at":2.0,"ev":"segment.track","event":"e1"}"#)
        #expect(fileScenario.groups[1].inputs.map(\.feed) == [nil])
        #expect(fileScenario.unsupported == ["api.track_metric"])
        #expect(fileScenario.unsupported.map(FileScenario.unsupportedNote) == ["unsupported input: api.track_metric"])
        // Its `then` stays in the file, and the harness grades it as missing: nothing feeds the input that makes it
        #expect(fileScenario.groups.map(\.at) == [0.0, 1.0, 2.0])
    }

    @Test
    func metricThePublicCallHasACaseFor_expectFedInLowerCase() throws {
        let fileScenario = try scenario(#"{"k":"when","at":1.0,"ev":"api.track_metric","delivery":"d1","metric":"OPENED","token":"tok1"}"#)
        #expect(fileScenario.groups[1].inputs.map(\.feed) == [.trackMetric(deliveryId: "d1", metric: .opened, token: "tok1")])
    }

    // MARK: - Mutations

    @Test
    func eachMutation_expectTheStreamBroken() throws {
        let correct = run()
        func outputs(_ records: [Emitted]) -> [String] {
            records.filter { $0.io == Emitted.handOff }.map { "\($0.fields["event"] ?? $0.ev)@\($0.fields["user"] ?? "-")" }
        }
        #expect(outputs(StreamMutation.drop.apply(correct)) == ["segment.identify@A"])
        #expect(outputs(StreamMutation.duplicate.apply(correct)) == ["segment.identify@A", "e1@-", "e1@-"])
        // The first output carrying a user, of any kind: here the identify
        #expect(outputs(StreamMutation.wrongUser.apply(correct)) == ["segment.identify@mallory", "e1@-"])
        // An anonymous user is not one to change
        let anonymous = stream(started[0], started[1], marker(1, "api.identify"), out("segment.identify", ["user": ""]), out("segment.track", ["event": "e1", "user": "A"]))
        #expect(StreamMutation.wrongUser.apply(anonymous).map { $0.fields["user"] } == [nil, nil, nil, "", "mallory"])
    }

    @Test
    func missingFieldAndWrongDelivery_expectThePayloadBroken() throws {
        let fields = ["path": "/track", "host": "h", "event": "Report Delivery Event", "p.deliveryId": "d1", "p.metric": "delivered"]
        let correct = stream(
            started[0], started[1], marker(1, "api.identify"), out("segment.identify", ["user": "A"]),
            marker(1, "os.push_delivered"), out("http.post", fields)
        )
        #expect(StreamMutation.missingField.apply(correct).last?.fields == ["host": "h", "event": "Report Delivery Event"])
        #expect(StreamMutation.wrongDelivery.apply(correct).last?.fields["p.deliveryId"] == "d9")
    }

    @Test
    func swap_expectTheFirstTrackMovedAfterTheNextOutput() {
        let records = stream(started[0], started[1], marker(1, "api.track"), out("segment.track", ["event": "e1"]), sdkInput("api.identify"), out("segment.identify", ["user": "A"]))
        let swapped = StreamMutation.swap.apply(records)
        #expect(swapped.map(\.ev) == ["process.start", "api.initialize", "api.track", "api.identify", "segment.identify", "segment.track"])
        #expect(swapped.map(\.index) == Array(0 ..< 6))
        // Nothing after it: nothing moves
        let last = stream(started[0], started[1], marker(1, "api.track"), out("segment.track", ["event": "e1"]))
        #expect(StreamMutation.swap.apply(last).map(\.ev) == last.map(\.ev))
    }

    // MARK: - Loading

    @Test
    func inputsWithTheSameAt_expectOneGroupInFileOrder() throws {
        let fileScenario = try scenario(
            #"{"k":"when","at":0.0,"ev":"os.push_permission","granted":false}"#,
            #"{"k":"when","at":1.0,"ev":"api.register_token","token":"tok1"}"#,
            #"{"k":"when","at":1.0,"ev":"api.identify","user":"A"}"#
        )
        #expect(fileScenario.groups.map(\.at) == [0.0, 1.0])
        #expect(fileScenario.groups.map { $0.inputs.compactMap(\.feed) } == [
            [.processStart(session: 1), .initialize, .pushPermission(granted: false)],
            [.registerDeviceToken("tok1"), .identify(userId: "A")]
        ])
    }

    @Test
    func unknownThenField_expectRejectedByName() {
        for field in [#""usr":"A""#, #""only":"ios""#, #""p.":"x""#] {
            do {
                _ = try scenario(identify, #"{"k":"then","at":1.0,"ev":"segment.identify",\#(field)}"#)
                Issue.record("a then with \(field) was accepted")
            } catch {
                let name = field.split(separator: "\"")[0]
                #expect("\(error)".contains("unknown field '\(name)'"))
            }
        }
    }

    @Test
    func propertyThenField_expectAccepted() throws {
        let line = #"{"k":"then","at":1.0,"ev":"segment.identify","user":"A","p.plan":"pro"}"#
        _ = try scenario(identify, line)
        #expect(try thens(identify, line).map(\.fields) == [["user": "A", "p.plan": "pro"]])
    }

    @Test
    func trackOrScreenWithoutEvent_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(track, #"{"k":"then","at":2.0,"ev":"segment.track","user":"A"}"#) }
    }

    @Test
    func unknownInputOrOutput_expectRejectedByName() {
        for (line, name) in [
            (#"{"k":"when","at":1.0,"ev":"bus.register_token","token":"tok1"}"#, "bus.register_token"),
            (#"{"k":"when","at":1.0,"ev":"harness.kill"}"#, "harness.kill"),
            (#"{"k":"then","at":0.0,"ev":"getters","user":"A"}"#, "getters")
        ] {
            do {
                _ = try scenario(line)
                Issue.record("\(name) was accepted")
            } catch {
                #expect("\(error)".contains("'\(name)'"))
            }
        }
    }

    @Test
    func inputFieldUnknownOrMissing_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(#"{"k":"when","at":1.0,"ev":"api.identify","user":"A","traits":1}"#) }
        #expect(throws: (any Error).self) { try scenario(#"{"k":"when","at":1.0,"ev":"api.identify"}"#) }
        #expect(throws: (any Error).self) { try scenario(#"{"k":"when","at":1.0,"ev":"os.push_permission","granted":"maybe"}"#) }
        #expect(throws: (any Error).self) { try scenario(#"{"k":"when","at":1.0,"ev":"api.profile_attributes","attrs":"some"}"#) }
    }

    @Test
    func carriedList_expectOnlyDistinctDelegatedFieldsTheLineStates() throws {
        let carried = #"{"k":"then","at":1.0,"ev":"segment.identify","user":"A","anon":"anon0","carried":["user","anon"]}"#
        _ = try scenario(identify, carried)
        #expect(try thens(identify, carried).map(\.carried) == [["user", "anon"]])
        #expect(try thens(identify, carried).map(\.fields) == [["user": "A", "anon": "anon0"]])
        for (line, why) in [
            (#"{"k":"then","at":1.0,"ev":"segment.identify","user":"A","carried":["event"]}"#, "not one of user, anon, token"),
            (#"{"k":"then","at":1.0,"ev":"segment.identify","user":"A","carried":["anon"]}"#, "which the line doesn't state"),
            (#"{"k":"then","at":1.0,"ev":"segment.identify","user":"A","carried":["user","user"]}"#, "twice"),
            (#"{"k":"then","at":1.0,"ev":"segment.identify","user":"A","carried":"user"}"#, "not a list"),
            (#"{"k":"when","at":1.0,"ev":"api.track","event":"e1","carried":["user"]}"#, "unknown field 'carried'")
        ] {
            do {
                _ = try scenario(identify, line)
                Issue.record("accepted: \(line)")
            } catch {
                #expect("\(error)".contains(why), "\(error)")
            }
        }
    }

    @Test
    func relaunch_expectItsOwnStep() throws {
        let relaunch = #"{"k":"when","at":2.0,"ev":"process.start","session":2}"#
        let initializeAgain = #"{"k":"when","at":2.0,"ev":"api.initialize"}"#
        #expect(try scenario(identify, relaunch, initializeAgain).groups.map(\.at) == [0.0, 1.0, 2.0])
        #expect(throws: (any Error).self) { try scenario(identify, #"{"k":"when","at":1.0,"ev":"process.start","session":2}"#) }
    }

    @Test
    func lineNumbers_expectTheFilesWithBlankLinesCounted() throws {
        let text = [header, start, initialize, "", identify, "  ", identified].joined(separator: "\n")
        #expect(try ScenarioFileLoader.parse(text).records.filter { $0.kind == .then }.map(\.line) == [7])
    }

    @Test
    func thenAtATimeWithNoInput_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(identify, #"{"k":"then","at":1.5,"ev":"segment.identify","user":"A"}"#) }
    }

    @Test
    func inputsGoingBackInTime_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(track, identify) }
    }

    @Test
    func processStartsOutOfOrder_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(#"{"k":"when","at":1.0,"ev":"process.start","session":3}"#) }
        #expect(throws: (any Error).self) {
            try FileScenario(ScenarioFileLoader.parse([header, identify].joined(separator: "\n")))
        }
    }

    @Test
    func malformedLine_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(identify, "{not json") }
    }

    @Test
    func unknownKind_expectRejectedByName() {
        do {
            _ = try scenario(identify, #"{"k":"wehn","at":2.0,"ev":"api.track","event":"e1"}"#)
            Issue.record("a misspelled kind was accepted")
        } catch {
            #expect("\(error)".contains("wehn"))
        }
    }

    @Test
    func recordWithoutAt_expectRejected() {
        #expect(throws: (any Error).self) { try scenario(#"{"k":"when","ev":"api.track","event":"e1"}"#) }
    }

    // MARK: - Log encoding

    @Test
    func handOffLogEncoding_expectSeparatorsWhitespaceAndControlsEscapedPerByte() {
        #expect(DataPipelineLogTail.encode("a b:c%d=e,f|g") == "a%20b%3Ac%25d%3De%2Cf%7Cg")
        #expect(DataPipelineLogTail.encode("tab\tnl\ndel\u{7F}") == "tab%09nl%0Adel%7F")
        // Whitespace outside ASCII is escaped byte by byte; other non-ASCII stays as it is
        #expect(DataPipelineLogTail.encode("nb\u{00A0}sp é") == "nb%C2%A0sp%20é")
        #expect(DataPipelineLogTail.encode("fid:APA91b-x_y") == "fid%3AAPA91b-x_y")
        #expect(DataPipelineLogTail.encode("") == "")
    }

    @Test
    func handOffLine_expectDecodedBackToThePlainValues() throws {
        let values = ["Device Created or Updated", "fid:APA91b-x_y", "50% off, k=v | w", "", "naïve\tü\u{00A0}x", "line\nbreak"]
        for value in values {
            let line = "handed off to Segment || ev=segment.track io=out \(DataPipelineLogTail.encode("p.my key"))=\(DataPipelineLogTail.encode(value))"
            let record = try LogTailRecord.parse(line)
            #expect(record.fields == ["p.my key": value])
        }
        let record = try LogTailRecord.parse("x || ev=segment.track io=out user= token=a1%3Ab2 p.n=1")
        #expect(record.ev == "segment.track")
        #expect(record.fields == ["user": "", "token": "a1:b2", "p.n": "1"])
    }

    @Test
    func handOffLogLine_expectEmptyPrintedAndAbsentLeftOut() throws {
        let lines = Synchronized<[String]>([])
        DataPipelinesDiagnostics.setTestSink { line in lines.mutating { $0.append(line) } }
        defer { DataPipelinesDiagnostics.setTestSink(nil) }
        DataPipelineLogTail.handOff("segment.track", [("event", "Device Created or Updated"), ("user", ""), ("anon", nil)])
        let line = try #require(lines.wrappedValue.first)
        #expect(line.hasSuffix(" || ev=segment.track io=out event=Device%20Created%20or%20Updated user="))
        #expect(try LogTailRecord.parse(line).fields == ["event": "Device Created or Updated", "user": ""])
    }

    @Test
    func malformedHandOffLine_expectRejected() {
        for tail in ["user=%4", "user=%G1", "user=a%", "user=%FF", "user", "=v", "user=a user=b"] {
            #expect(throws: LogTailRecord.Malformed.self, "\(tail)") { try LogTailRecord.parse("x || ev=segment.track io=out \(tail)") }
        }
        #expect(throws: LogTailRecord.Malformed.self) { try LogTailRecord.parse("no tail ev=segment.track io=out") }
    }

    // MARK: - Discovery

    @Test
    func emptyDirectory_expectNothingDiscovered() throws {
        let dir = try temporaryDirectory()
        #expect(ScenarioFiles.discover(in: dir).isEmpty)
        #expect(ScenarioFiles.discover(in: nil).isEmpty)
    }

    @Test
    func otherModulesOrPlatformsFile_expectNotDiscovered() throws {
        let dir = try temporaryDirectory()
        try write(#"{"k":"scenario","name":"drive","platform":"ios","source":{"kind":"recorded"}}"#, to: dir, as: "drive")
        try write(#"{"k":"scenario","name":"fence","module":"geofence","platform":"any","source":{"kind":"authored"}}"#, to: dir, as: "fence")
        try write(#"{"k":"scenario","name":"droid","module":"datapipelines","platform":"android","source":{"kind":"recorded"}}"#, to: dir, as: "droid")
        try write(header, to: dir, as: "ours")

        #expect(ScenarioFiles.discover(in: dir).map(ScenarioFiles.name(of:)) == ["ours"])
    }

    @Test
    func unreadableHeader_expectKeptSoTheRunFailsOnIt() throws {
        let dir = try temporaryDirectory()
        try write("not json", to: dir, as: "broken")

        let found = ScenarioFiles.discover(in: dir)
        #expect(found.map(ScenarioFiles.name(of:)) == ["broken"])
        #expect(throws: (any Error).self) { try ScenarioFiles.load(found[0]) }
    }

    private func temporaryDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("replay-self-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func write(_ line: String, to dir: URL, as name: String) throws {
        try (line + "\n").write(to: dir.appendingPathComponent("\(name)\(ScenarioFiles.suffix)"), atomically: true, encoding: .utf8)
    }
}
