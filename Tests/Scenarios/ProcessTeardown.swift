// The SDK has no public way to stop an instance, as a process exit does on a device. These are the
// unit tests' own teardown hooks (DEBUG only), the one reason this file needs `@testable`.
@testable import CioDataPipelines
@testable import CioMessagingPush

enum ProcessTeardown {
    /// The app process ends: the data pipelines and push instances are gone, as on a relaunch.
    static func stopSdk() {
        CustomerIO.resetTestEnvironment()
        MessagingPush.resetTestEnvironment()
    }
}
