@_spi(Internal) import CioMessagingPush
import CioInternalCommon
import Foundation

extension MessagingPushFCM {
    /// Waits before each retry of a Firebase fetch that failed with a transient error, as on Android.
    static let transientRetryDelays: [TimeInterval] = [30, 60, 120]

    /// Runs `fetch` and retries a transient failure, such as no network, after each of `retryDelays`.
    /// `onFailure` gets a failure that isn't transient or outlasts every retry.
    /// If the app closes before then, nothing is reported, and the next launch fetches again.
    func fetchRetryingTransientErrors(
        retryDelays: [TimeInterval] = MessagingPushFCM.transientRetryDelays,
        fetch: @escaping (@escaping (String?, Error?) -> Void) -> Void,
        onFailure: @escaping (Error?) -> Void,
        onFetched: @escaping (String) -> Void
    ) {
        fetch { [weak self] value, error in
            if let value {
                onFetched(value)
                return
            }
            guard let self, let error, let delay = retryDelays.first, MessagingPush.isTransientTokenError(error) else {
                onFailure(error)
                return
            }

            DIGraphShared.shared.logger.debug("CIO: Firebase registration not available yet, retrying in \(Int(delay)) s")
            scheduleRetry(delay) { [weak self] in
                self?.fetchRetryingTransientErrors(retryDelays: Array(retryDelays.dropFirst()), fetch: fetch, onFailure: onFailure, onFetched: onFetched)
            }
        }
    }
}
