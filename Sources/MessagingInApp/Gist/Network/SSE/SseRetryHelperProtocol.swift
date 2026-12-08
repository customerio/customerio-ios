import CioInternalCommon
import Foundation

/// Protocol for SSE retry helper to enable testing with mocks.
/// Abstracts retry logic so `SseConnectionManager` can be tested
/// with controlled retry behavior.
protocol SseRetryHelperProtocol: AutoMockable {
    /// Starts retry handling for a new connection generation: makes it the active generation, resets the retry state,
    /// and returns a fresh decision stream. Any previous stream is finished (causes its iterator to exit cleanly).
    ///
    /// Returns nil and changes nothing when a newer generation has already started, so a start that a newer one
    /// overtook can't take over the newer one's retries.
    /// - Parameter generation: The generation of the connection being started
    /// - Returns: A new AsyncStream that will emit retry decisions, or nil if `generation` is stale
    func createNewRetryStream(generation: UInt64) async -> AsyncStream<(RetryDecision, UInt64)>?

    /// Schedules a retry for the given error and connection generation.
    /// Only processes if the generation matches the active one.
    /// - Parameters:
    ///   - error: The error that caused the connection failure
    ///   - generation: The connection generation this retry is for
    func scheduleRetry(error: SseError, generation: UInt64) async

    /// Resets retry state for a specific generation.
    /// Only resets if the generation matches the active one.
    /// - Parameter generation: The connection generation to reset
    func resetRetryState(generation: UInt64) async
}
