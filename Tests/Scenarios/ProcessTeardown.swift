// The SDK has no public way to stop an instance, as a process exit does on a device. These are the
// unit tests' own teardown hooks (DEBUG only), and Segment's registry of live write keys, the
// reasons this file needs `@testable`.
@testable import CioAnalytics
@testable import CioDataPipelines
@testable import CioMessagingPush

enum ProcessTeardown {
    /// The app process ends: the data pipelines and push instances are gone, as on a relaunch.
    static func stopSdk(writeKey: String) {
        weak var stopped = (DataPipeline.shared._implementation as? DataPipelineImplementation)?.analytics
        CustomerIO.resetTestEnvironment()
        MessagingPush.resetTestEnvironment()
        // Segment keeps each live instance's write key in process memory and refuses a second
        // instance for one (`Analytics.init`); an instance gives its key back only when it's freed.
        // A process exit clears that memory. Here the stopped instance can outlive the reset, still
        // held by work it started, so its key is given back as the exit would.
        if stopped != nil { Analytics.removeActiveWriteKey(writeKey) }
    }
}
