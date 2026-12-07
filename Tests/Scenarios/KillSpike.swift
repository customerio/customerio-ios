@testable import CioDataPipelines
@testable import CioInternalCommon
import Foundation
import XCTest

/// Kill spike (SPIKE ONLY): how long after a public call returns does a process kill still lose it?
///
/// One trial is two test processes on the same simulator, started by the harness's
/// `tools/kill_spike.py`. The first wipes the app's data, initializes the SDK, makes the call's setup
/// calls and lets them settle, makes the call on the main thread, runs the main run loop for
/// `KILL_DELAY_MS` of real time, then sends itself SIGKILL. The second reads Segment's queue files
/// as the kill left them, relaunches the SDK over that disk and reports the identity and token it
/// serves. The SDK and Segment run on their own queues and tasks: only the OS's push-permission
/// answer is stood in (no host app to ask), and it answers right away.
final class KillSpikeSession: XCTestCase {
    private let capture = HandOffCapture()
    private static let writeKey = "kill-spike"
    private static let settle: TimeInterval = 1.5

    func test_session() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let session = environment["KILL_SESSION"], let call = environment["KILL_CALL"].flatMap(KillCall.init) else {
            throw XCTSkip("runs only in a session process started by kill_spike.py")
        }
        if session == "kill" {
            kill(call, delay: Double(environment["KILL_DELAY_MS"] ?? "0").map { $0 / 1000 } ?? 0)
        } else {
            relaunch()
        }
    }

    private func kill(_ call: KillCall, delay: TimeInterval) {
        wipeAppData()
        let sdk = build()
        runMain(Self.settle)
        call.setup(sdk)
        runMain(Self.settle)
        let before = capture.snapshot().count
        call.call(sdk)
        let returned = Date()
        runMain(delay)
        let handedOff = capture.snapshot().dropFirst(before).filter(\.isHandOff).map(Self.summary)
        let line: [String: Any] = [
            "killed_after_ms": Date().timeIntervalSince(returned) * 1000,
            "handed_off": handedOff
        ]
        print("KILLED " + Self.json(line))
        fflush(stdout)
        // A kill: nothing flushed, nothing torn down
        Darwin.kill(getpid(), SIGKILL)
    }

    private func relaunch() {
        let queued = SegmentQueueFiles.events()
        let sdk = build()
        runMain(Self.settle)
        let line: [String: Any] = [
            "user_id": CustomerIO.shared.userId as Any? ?? NSNull(),
            "token": sdk.registeredDeviceToken as Any? ?? NSNull(),
            "queued": queued,
            "relaunch_handed_off": capture.snapshot().filter(\.isHandOff).map(Self.summary)
        ]
        print("RELAUNCHED " + Self.json(line))
        fflush(stdout)
    }

    private func build() -> CustomerIOInstance {
        DIGraphShared.shared.override(value: ImmediateDeviceInfo() as DeviceInfo, forType: DeviceInfo.self)
        capture.start()
        CustomerIO.initialize(
            withConfig: SDKConfigBuilder(cdpApiKey: Self.writeKey)
                .logLevel(.debug)
                .apiHost(ReplayRunner.unreachableHost)
                .cdnHost(ReplayRunner.unreachableHost)
                .build()
        )
        return CustomerIO.shared
    }

    /// Real time passes with the main run loop running, as in the app.
    private func runMain(_ seconds: TimeInterval) {
        let until = Date().addingTimeInterval(seconds)
        repeat {
            RunLoop.main.run(mode: .default, before: min(until, Date().addingTimeInterval(0.001)))
        } while Date() < until
    }

    private static func summary(_ record: Emitted) -> String {
        record.ev + "{" + ["user", "event", "token", "anon"].compactMap { key in record.fields[key].map { "\(key)=\($0)" } }.joined(separator: ", ") + "}"
    }

    private static func json(_ object: [String: Any]) -> String {
        (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }

    /// A fresh install: the app's preferences, Application Support and Documents are empty.
    private func wipeAppData() {
        let fileManager = FileManager.default
        if let library = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first {
            let preferences = library.appendingPathComponent("Preferences")
            for file in (try? fileManager.contentsOfDirectory(atPath: preferences.path)) ?? [] where file.hasSuffix(".plist") {
                UserDefaults.standard.removePersistentDomain(forName: String(file.dropLast(".plist".count)))
            }
        }
        for directory in [FileManager.SearchPathDirectory.applicationSupportDirectory, .documentDirectory, .cachesDirectory] {
            guard let url = try? fileManager.url(for: directory, in: .userDomainMask, appropriateFor: nil, create: false),
                  let contents = try? fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            else { continue }
            contents.forEach { try? fileManager.removeItem(at: $0) }
        }
    }
}

/// The calls the spike kills after, each with the setup calls it needs settled first.
enum KillCall: String {
    case IDENTIFY, SWITCH, CLEAR, TOKEN, PROFILE, DEVICE, TRACK, METRIC

    static let token = "kill-token-1"

    func setup(_ sdk: CustomerIOInstance) {
        switch self {
        case .IDENTIFY: break
        case .TOKEN, .PROFILE, .TRACK: sdk.identify(userId: "A", traits: nil as [String: Any]?)
        case .SWITCH, .CLEAR, .DEVICE, .METRIC:
            sdk.identify(userId: "A", traits: nil as [String: Any]?)
            sdk.registerDeviceToken(Self.token)
        }
    }

    func call(_ sdk: CustomerIOInstance) {
        switch self {
        case .IDENTIFY: sdk.identify(userId: "A", traits: nil as [String: Any]?)
        case .SWITCH: sdk.identify(userId: "B", traits: nil as [String: Any]?)
        case .CLEAR: sdk.clearIdentify()
        case .TOKEN: sdk.registerDeviceToken(Self.token)
        case .PROFILE: sdk.setProfileAttributes(["plan": "kill-pro"])
        case .DEVICE: sdk.setDeviceAttributes(["kill-attr": "v"])
        case .TRACK: sdk.track(name: "kill-e1", properties: nil as [String: Any]?)
        case .METRIC: sdk.trackMetric(deliveryID: "kill-d1", event: .opened, deviceToken: Self.token)
        }
    }
}

/// The OS's push-permission answer, given right away on another queue.
struct ImmediateDeviceInfo: DeviceInfo {
    let deviceManufacturer = "Apple"
    let deviceModel: String? = "iPhone 16"
    let osVersion: String? = "26.0"
    let osName: String? = "iOS"
    let customerAppName = "Replay"
    let customerAppVersion = "1.0"
    let customerBundleId = "io.customer.replay"
    let deviceLocale = "en-US"

    func isPushSubscribed(completion: @escaping (Bool) -> Void) {
        DispatchQueue.global().async { completion(true) }
    }
}

/// The events Segment's queue files hold, one summary per event: its type, name, user and token.
enum SegmentQueueFiles {
    static func events() -> [String] {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let files = FileManager.default.enumerator(at: home, includingPropertiesForKeys: [.isRegularFileKey])?
            .compactMap { $0 as? URL }
            .filter { !$0.path.contains("/Preferences/") && (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true } ?? []
        return files.flatMap { file -> [String] in
            // Segment writes `{ "batch": [` and closes the array when it finishes the file
            guard let text = try? String(contentsOf: file, encoding: .utf8), let batch = text.range(of: "\"batch\""),
                  let array = text[batch.upperBound...].firstIndex(of: "[")
            else { return [] }
            return topLevelObjects(text[text.index(after: array)...]).map { summary(file.lastPathComponent, $0) }
        }
    }

    private static func topLevelObjects(_ text: Substring) -> [String] {
        var objects: [String] = []
        var depth = 0, inString = false, escaped = false
        var begin = text.startIndex
        for index in text.indices {
            let c = text[index]
            if escaped { escaped = false
                continue
            }
            if inString { if c == "\\" { escaped = true } else if c == "\"" { inString = false }
                continue
            }
            switch c {
            case "\"": inString = true
            case "{": if depth == 0 { begin = index }
                depth += 1
            case "}": depth -= 1
                if depth == 0 { objects.append(String(text[begin ... index])) }
            case "]" where depth == 0: return objects
            default: break
            }
        }
        if depth > 0 { objects.append("partial") }
        return objects
    }

    private static func summary(_ file: String, _ json: String) -> String {
        if json == "partial" { return "\(file): partial event at the end" }
        guard let data = json.data(using: .utf8), let event = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let type = event["type"] as? String
        else { return "\(file): unparsed" }
        let name = event["event"] as? String ?? event["name"] as? String
        let token = ((event["context"] as? [String: Any])?["device"] as? [String: Any])?["token"] as? String
        return [type, name, "user=\(event["userId"] as? String ?? "null")", token.map { "token=\($0)" }].compactMap { $0 }.joined(separator: " ")
    }
}
