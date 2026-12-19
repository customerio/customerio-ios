import CioDataPipelines
@_spi(Internal) import CioInternalCommon
import CioMessagingPush
import CioMessagingPushAPN
import Foundation
import UserNotifications

struct RunResult {
    /// Every record of the run, in order: the runner's markers, the SDK's hand-off log and its requests
    let emitted: [Emitted]
    /// Harness notes: inputs it couldn't feed, lines it couldn't read
    let notes: [String]
    /// Hand-off lines the harness couldn't read (a malformed escape, a token that isn't key=value):
    /// the run's case fails on them
    var harnessErrors: [String] = []
    /// What the app's preferences hold after the last step, normalized (`StorageSnapshot`)
    var storage: [String: String] = [:]
}

/// The OS's side of the device facts the SDK reads. Only one answers later, on a device: "are
/// notifications allowed" (`UNUserNotificationCenter.getNotificationSettings`). Its reads wait here
/// until time passes, then get the answer the OS gives at that moment: granted unless a file says
/// otherwise (`os.push_permission`). The rest are fixed.
final class ReplayDeviceInfo: DeviceInfo, @unchecked Sendable {
    let deviceManufacturer = "Apple"
    let deviceModel: String? = "iPhone 16"
    let osVersion: String? = "26.0"
    let osName: String? = "iOS"
    let customerAppName = "Replay"
    let customerAppVersion = "1.0"
    let customerBundleId = "io.customer.replay"
    let deviceLocale = "en-US"

    private let lock = NSLock()
    private var granted = true
    private var reads: [(Bool) -> Void] = []
    /// Told when a read starts waiting for its answer
    private let onPending: () -> Void

    init(onPending: @escaping () -> Void) {
        self.onPending = onPending
    }

    /// `os.push_permission`: the answer from now on.
    func setPushPermission(granted: Bool) {
        lock.withLock { self.granted = granted }
    }

    var hasPendingReads: Bool { lock.withLock { !reads.isEmpty } }

    func isPushSubscribed(completion: @escaping (Bool) -> Void) {
        lock.withLock { reads.append(completion) }
        onPending()
    }

    /// Answers the reads made so far in the order they were made, and any made while answering. True
    /// when there was one.
    @discardableResult
    func answerPendingReads() -> Bool {
        var answered = false
        while let next = lock.withLock({ reads.isEmpty ? nil : (read: reads.removeFirst(), answer: granted) }) {
            next.read(next.answer)
            answered = true
        }
        return answered
    }

    /// The process died: it never hears back.
    func dropPendingReads() {
        lock.withLock { reads.removeAll() }
    }
}

/// Feeds a scenario file's inputs to the real SDK, set up as an app with data pipelines and the APN
/// push module, and records what it sends out. Each input is a public call, the OS starting the app,
/// an OS callback through the entry point the OS or the app delegate uses, or an OS fact behind a seam
/// the tests mock (`DeviceInfo`, `HttpClient` for the network, and the notification center). The SDK's
/// fire-and-forget tasks start through a spawner that counts them (`ReplayTaskSpawner`). The output is the SDK's own
/// hand-off log (`DataPipelineLogTail`, read through the diagnostics test sink) and the requests it sends,
/// with a marker for each input in between. Inputs with the same `at` go back to back; when `at`
/// moves on, and at the end, time passes (`timePasses`). The runner never waits on Segment or on the
/// outputs the file expects.
@MainActor
final class ReplayRunner {
    private let writeKey: String
    private let capture = HandOffCapture()
    private let spawner = ReplayTaskSpawner()
    private let deviceInfo: ReplayDeviceInfo
    private let network: ReplayNetwork
    private var notes: [String] = []
    private var everInitialized = false
    /// The step being run, for notes
    private var step = 0
    /// The options the scenario sets on top of the suite's config
    private var sdkConfig = SdkConfig()

    private var diGraph: DIGraphShared { .shared }

    /// The app's view of the SDK: what a public call goes to.
    private var sdk: CustomerIOInstance { CustomerIO.shared }

    init(writeKey: String) {
        self.writeKey = writeKey
        let capture = capture
        let spawner = spawner
        self.deviceInfo = ReplayDeviceInfo { spawner.wake() }
        self.network = ReplayNetwork(apiPath: Self.apiPath, onPending: { spawner.wake() }) { ev, fields in capture.output(ev, fields) }
        if ParityInterceptor.isOn { ParityInterceptor.install() }
    }

    /// The run's process stops at its end, once time has passed: the SDK's spawned tasks are done by
    /// then, so none runs against an SDK the teardown hooks just reset.
    func run(_ scenario: FileScenario) async -> RunResult {
        sdkConfig = scenario.sdkConfig
        // A fresh install: nothing on disk
        wipeAppData()
        capture.start()
        for (index, group) in scenario.groups.enumerated() {
            if index > 0 {
                await timePasses()
                await checkLateOutput()
                // Parity mode: Segment gets time too, as it would between steps on a phone
                if ParityInterceptor.isOn { await awaitUploads(at: "step \(index - 1)") }
            }
            step = index
            for input in group.inputs {
                capture.mark(group: index, input, fed: input.feed != nil)
                feed(input)
            }
        }
        await timePasses()
        await checkLateOutput()
        // A spawner the SDK doesn't use would leave every wait meaningless
        if everInitialized, spawner.spawned == 0 { note("task spawner never used: the SDK started its tasks some other way") }
        if ParityInterceptor.isOn {
            await awaitUploads(at: "the end")
            // One more flush for any extra copy, as Android's drain does
            await flushSegment()
            ParityRecords.write(writeKey: writeKey, requests: ParityInterceptor.requests(), emitted: capture.snapshot())
        }
        let malformed = capture.malformedLines()
        malformed.forEach { notes.append("unparsed hand-off line: \($0)") }
        let result = RunResult(emitted: capture.snapshot(), notes: notes, harnessErrors: malformed, storage: StorageSnapshot.of(writeKey: writeKey))
        capture.stop()
        stopProcess()
        return result
    }

    // One case per input
    // swiftlint:disable:next cyclomatic_complexity
    private func feed(_ input: FileInput) {
        guard let feed = input.feed else {
            // The run goes on without it: what it would have caused shows up as missing
            note(FileScenario.unsupportedNote(input.ev))
            return
        }
        switch feed {
        case .processStart(let session):
            if session > 1 { stopProcess() }
            startProcess()
        case .initialize:
            CustomerIO.initialize(withConfig: config)
            MessagingPushAPN.initialize(withConfig: MessagingPushConfigBuilder().autoFetchDeviceToken(false).build())
            everInitialized = true
            if sdkConfig.trackApplicationLifecycleEvents { LifecycleLaunch.finish(capture: capture) }
        case .identify(let userId): sdk.identify(userId: userId, traits: nil as [String: Any]?)
        case .track(let name): sdk.track(name: name, properties: nil as [String: Any]?)
        case .screen(let title): sdk.screen(title: title, properties: nil as [String: Any]?)
        case .setProfileAttributes(let count): sdk.setProfileAttributes(Self.attributes(count))
        case .setDeviceAttributes(let count): sdk.setDeviceAttributes(Self.attributes(count))
        case .clearIdentify: sdk.clearIdentify()
        case .registerDeviceToken(let token): sdk.registerDeviceToken(token)
        case .deleteDeviceToken: sdk.deleteDeviceToken()
        case .trackMetric(let deliveryId, let metric, let token): sdk.trackMetric(deliveryID: deliveryId, event: metric, deviceToken: token)
        case .readIdentity: readIdentity()
        case .pushPermission(let granted): deviceInfo.setPushPermission(granted: granted)
        // What the app delegate passes on from `didRegisterForRemoteNotificationsWithDeviceToken`
        case .pushToken(let token): MessagingPush.shared.registerDeviceToken(apnDeviceToken: token)
        // The notification service extension's call
        case .pushDelivered(let deliveryId, let token):
            MessagingPush.shared.didReceive(ReplayNotifications.request(deliveryId: deliveryId, token: token)) { _ in }
        // What the app's `didReceiveRemoteNotification` passes to the push module for a silent push
        case .silentPush(let deliveryId, let token):
            _ = MessagingPush.shared.handleBackgroundPush(userInfo: ReplayNotifications.silentPushUserInfo(deliveryId: deliveryId, token: token))
        case .pushOpened(let deliveryId, let token): openPush(deliveryId: deliveryId, token: token)
        case .appBackgrounded: LifecycleLaunch.leave()
        case .appForegrounded: LifecycleLaunch.returnTo()
        }
    }

    /// The four synchronous identity getters, read on the caller's thread. iOS has no public
    /// `isUserIdentified`: it's read where the SDK's other modules read it, `DataPipelineTracking`.
    private func readIdentity() {
        let userId = CustomerIO.shared.userId
        let isUserIdentified = DIGraphShared.shared.getOptional(DataPipelineTracking.self)?.isUserIdentified ?? false
        let anonymousId = CustomerIO.shared.anonymousId
        let registeredDeviceToken = CustomerIO.shared.registeredDeviceToken
        capture.output(DataPipelinesVocabulary.identity, [
            "p.userId": userId ?? "",
            "p.isUserIdentified": String(isUserIdentified),
            "anon": anonymousId,
            "p.registeredDeviceToken": registeredDeviceToken ?? ""
        ])
    }

    /// The OS tells the notification center's delegate the user tapped the push.
    private func openPush(deliveryId: String, token: String) {
        guard let response = ReplayNotifications.tap(ReplayNotifications.request(deliveryId: deliveryId, token: token)) else {
            return note("os.push_opened: the OS's tap response could not be built")
        }
        let center = UNUserNotificationCenter.current()
        guard let delegate = center.delegate else {
            return note("os.push_opened: the notification center has no delegate to tell")
        }
        delegate.userNotificationCenter?(center, didReceive: response, withCompletionHandler: {})
    }

    private func note(_ note: String) {
        if !notes.contains(note) { notes.append(note) }
    }

    /// The suite's fixed config, public options only. Nothing leaves the process: Segment's uploads
    /// and settings fetch go to a closed local port, and the SDK's own requests to the network
    /// stand-in. Lifecycle events are off unless the scenario turns them on (`sdk_config`): every
    /// other scenario would have to list them.
    private var config: SDKConfigBuilderResult {
        SDKConfigBuilder(cdpApiKey: writeKey)
            .logLevel(.debug)
            .apiHost(ParityInterceptor.isOn ? ParityInterceptor.apiHost : Self.unreachableHost)
            .cdnHost(ParityInterceptor.isOn ? ParityInterceptor.apiHost : Self.unreachableHost)
            .trackApplicationLifecycleEvents(sdkConfig.trackApplicationLifecycleEvents)
            .build()
    }

    /// `host/path` without a scheme, as the region defaults are (`cdp.customer.io/v1`).
    static let unreachableHost = "127.0.0.1:1/v1"

    /// The API host's path, which an output's `path` is relative to.
    static let apiPath = "/" + (unreachableHost.split(separator: "/", maxSplits: 1).dropFirst().first.map(String.init) ?? "")

    /// The OS launches the app over whatever is on disk: a new graph, so nothing of the last process
    /// is in memory, with the run's OS seams and a fresh notification center.
    private func startProcess() {
        diGraph.reset()
        diGraph.override(value: deviceInfo, forType: DeviceInfo.self)
        diGraph.override(value: network as HttpClient, forType: HttpClient.self)
        diGraph.override(value: spawner as TaskSpawning, forType: TaskSpawning.self)
        // The test process has no app to hold a UIApplication background-task assertion for the receipt drain
        diGraph.override(value: NoBackgroundTaskRunner() as BackgroundTaskRunner, forType: BackgroundTaskRunner.self)
        diGraph.override(value: ReplayHttpRequestRunner(network: network) as HttpRequestRunner, forType: HttpRequestRunner.self)
        ReplayNotificationCenter.startProcess()
    }

    /// The process ends: the SDK instances stop through the unit tests' own teardown hooks, and the
    /// OS's answers they were still waiting for die with them.
    private func stopProcess() {
        deviceInfo.dropPendingReads()
        network.dropPending()
        spawner.processDied()
        ProcessTeardown.stopSdk(writeKey: writeKey)
        ReplayNotificationCenter.stopProcess()
    }

    /// Time passes: the OS answers every push-permission read made so far, the network answers every
    /// request, the main queue runs what was queued on it, and the SDK's tasks finish (or wait on an
    /// answer), until one pass finds all of them quiet.
    private func timePasses() async {
        let (deviceInfo, network) = (deviceInfo, network)
        for _ in 0 ..< Self.maxRounds {
            var busy = deviceInfo.answerPendingReads()
            busy = network.answerPending() || busy
            await mainQueueHop()
            busy = await spawner.settle(unlessPending: { deviceInfo.hasPendingReads || network.hasPendingAnswers }) || busy
            if !busy, !deviceInfo.hasPendingReads, !network.hasPendingAnswers { return }
        }
        note("time passes: SDK tasks, push-permission reads or requests still running after \(Self.maxRounds) rounds")
    }

    /// Late output: anything the SDK hands off after time passed came from work the runner didn't wait
    /// for, and would be graded in the wrong step.
    private func checkLateOutput() async {
        let settled = capture.snapshot().count
        try? await Task.sleep(nanoseconds: Self.lateNanoseconds)
        let late = capture.snapshot().dropFirst(settled).filter { !$0.isMarker }
        if !late.isEmpty { note("late output after step \(step): " + late.map(\.ev).joined(separator: ", ")) }
    }

    /// How long the SDK has to show it still had work going after time passed (100 ms).
    private static let lateNanoseconds: UInt64 = 100000000

    /// Parity mode: flushes Segment (its public `flush(completion:)` returns once the uploads it started
    /// are answered) until the interceptor has every event handed off so far, then starts the next
    /// step's records. Storage appends are asynchronous, so one flush can miss the last event.
    private func awaitUploads(at point: String) async {
        if ScenarioFiles.environment("REPLAY_PARITY_WAIT") == "quiet" { return await awaitQuietUploads(at: point) }
        let expected = capture.snapshot().filter { $0.isHandOff && Self.uploaded.contains($0.ev) }.count
        for _ in 0 ..< 40 where ParityInterceptor.eventCount() < expected {
            await flushSegment()
            if ParityInterceptor.eventCount() < expected { try? await Task.sleep(nanoseconds: 50000000) }
        }
        let received = ParityInterceptor.eventCount()
        if received < expected { note("network: received \(received) of \(expected) events by \(point)") }
        ParityInterceptor.nextStep()
    }

    /// `REPLAY_PARITY_WAIT=quiet`: flushes until no new upload has arrived for a second, whatever the
    /// hand-off log says. For comparing a build with no hand-off log (nothing to count) against one
    /// with it: both then wait the same way.
    private func awaitQuietUploads(at point: String) async {
        var lastCount = -1
        var quietSince = Date()
        for _ in 0 ..< 80 {
            await flushSegment()
            try? await Task.sleep(nanoseconds: 250000000)
            let count = ParityInterceptor.eventCount()
            if count != lastCount {
                lastCount = count
                quietSince = Date()
            } else if Date().timeIntervalSince(quietSince) >= 1 {
                ParityInterceptor.nextStep()
                return
            }
        }
        note("network: uploads never went quiet by \(point)")
        ParityInterceptor.nextStep()
    }

    /// Segment's public flush, until it reports its uploads answered (at most 2 s).
    private func flushSegment() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let resumed = OnceFlag()
            CustomerIO.shared.flush { if resumed.claim() { continuation.resume() } }
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { if resumed.claim() { continuation.resume() } }
        }
    }

    /// Hand-offs Segment turns into an uploaded event; a reset uploads nothing.
    private static let uploaded: Set<String> = ["segment.identify", "segment.track", "segment.screen", "segment.alias"]

    /// The main queue drained up to now.
    private func mainQueueHop() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
    }

    /// Bounds a run whose SDK never stops asking; a correct one settles in a round or two.
    private static let maxRounds = 100

    /// Values aren't graded; only how many there are.
    private static func attributes(_ count: Int) -> [String: Any] {
        Dictionary(uniqueKeysWithValues: (0 ..< count).map { ("attr\($0 + 1)", "v\($0 + 1)") })
    }

    /// A fresh install, as far as the SDK and Segment can tell: what they store is gone. A run launched
    /// into the simulator's xctest agent has no app container, so its home is the simulator's own:
    /// only what they write is removed, never the simulator's other files or preference domains.
    /// - the app group an app with the push module shares with its extension (`group.{bundleId}.cio`)
    /// - preference domains named `io.customer.…` (the SDK's suites) and `com.segment.…` (Segment's
    ///   `com.segment.storage.<writeKey>`); in the standard domain, the SDK's `io.customer.…` keys and
    ///   the version and build Segment's lifecycle plugin keeps to tell an install from an update
    /// - in Application Support, the SDK's `io.customer…` folders and its event bus's `Events`; in
    ///   Application Support and Documents, Segment's `segment` folder of queued events
    private func wipeAppData() {
        let fileManager = FileManager.default
        if let group = AppGroupIdentifier.identifier(forProcessBundleIdentifier: Bundle.main.bundleIdentifier),
           let container = fileManager.containerURL(forSecurityApplicationGroupIdentifier: group) {
            ((try? fileManager.contentsOfDirectory(at: container, includingPropertiesForKeys: nil)) ?? []).forEach { try? fileManager.removeItem(at: $0) }
        }
        if let library = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first {
            let preferences = library.appendingPathComponent("Preferences")
            for file in (try? fileManager.contentsOfDirectory(atPath: preferences.path)) ?? [] where file.hasSuffix(".plist") {
                let domain = String(file.dropLast(".plist".count))
                guard Self.storedDomainPrefixes.contains(where: domain.hasPrefix) else { continue }
                UserDefaults.standard.removePersistentDomain(forName: domain)
            }
        }
        for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix("io.customer.") || Self.segmentStandardKeys.contains(key) {
            UserDefaults.standard.removeObject(forKey: key)
        }
        let stored: [(FileManager.SearchPathDirectory, (String) -> Bool)] = [
            (.applicationSupportDirectory, { $0.hasPrefix("io.customer") || $0 == "Events" || $0 == "segment" }),
            (.documentDirectory, { $0 == "segment" })
        ]
        for (directory, isStored) in stored {
            guard let url = try? fileManager.url(for: directory, in: .userDomainMask, appropriateFor: nil, create: false),
                  let contents = try? fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            else { continue }
            contents.filter { isStored($0.lastPathComponent) }.forEach { try? fileManager.removeItem(at: $0) }
        }
    }

    /// Preference domains the SDK (`io.customer.sdk.<bundle>.<siteId>`, `.shared`) and Segment
    /// (`com.segment.storage.<writeKey>`) create
    private static let storedDomainPrefixes = ["io.customer.", "com.segment."]

    /// What Segment's lifecycle plugin keeps in the standard domain: `Application Installed` is sent
    /// when they're absent
    private static let segmentStandardKeys: Set<String> = ["SEGVersionKey", "SEGBuildKeyV2"]
}
