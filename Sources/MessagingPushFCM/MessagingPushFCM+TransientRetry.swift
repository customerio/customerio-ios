@_spi(Internal) import CioMessagingPush
import CioInternalCommon
import Foundation

extension MessagingPushFCM {
    /// Waits before each retry of a Firebase fetch that failed with a transient error, as on Android.
    static let transientRetryDelays: [TimeInterval] = [30, 60, 120]

    /// Runs `fetch`, retrying a transient failure after each of `retryDelays`; `onFailure` gets any other or lasting failure.
    /// A token registered meanwhile drops any result; a newer fetch drops retries and failures. The next launch fetches again.
    func fetchRetryingTransientErrors(
        retryDelays: [TimeInterval] = MessagingPushFCM.transientRetryDelays,
        chain: Int? = nil,
        registeredTokenCountAtStart: Int? = nil,
        fetch: @escaping (@escaping (String?, Error?) -> Void) -> Void,
        onFailure: @escaping (Error?) -> Void,
        onFetched: @escaping (String) -> Void
    ) {
        let chain = chain ?? fetchChainCount.mutating { count in
            count += 1
            return count
        }
        let registeredTokenCountAtStart = registeredTokenCountAtStart ?? MessagingPush.registeredTokenCount.wrappedValue
        fetch { [weak self] value, error in
            if let value {
                // A token was registered since this fetch started, so keep it
                if MessagingPush.registeredTokenCount.wrappedValue == registeredTokenCountAtStart { onFetched(value) }
                return
            }
            guard let self, !self.isStale(chain: chain, registeredTokenCountAtStart: registeredTokenCountAtStart) else { return }
            guard let error, let delay = retryDelays.first, Self.isTransientFirebaseError(error) else {
                onFailure(error)
                return
            }

            DIGraphShared.shared.logger.debug("CIO: Firebase registration not available yet, retrying in \(Int(delay)) s")
            scheduleRetry(delay) { [weak self] in
                guard let self, !self.isStale(chain: chain, registeredTokenCountAtStart: registeredTokenCountAtStart) else { return }

                self.fetchRetryingTransientErrors(
                    retryDelays: Array(retryDelays.dropFirst()),
                    chain: chain,
                    registeredTokenCountAtStart: registeredTokenCountAtStart,
                    fetch: fetch,
                    onFailure: onFailure,
                    onFetched: onFetched
                )
            }
        }
    }

    private func isStale(chain: Int, registeredTokenCountAtStart: Int) -> Bool {
        fetchChainCount.wrappedValue != chain || MessagingPush.registeredTokenCount.wrappedValue != registeredTokenCountAtStart
    }
}
