@_spi(Internal) import CioInternalCommon
import Foundation

/// The SDK's fire-and-forget tasks (`TaskSpawning`, overridden in the graph): each is started exactly
/// as the live spawner starts it and watched from a second task until it finishes, so tracking can't
/// change where or when the work runs. Time passing waits here until everything started is finished,
/// or until the OS or the network has something to answer that the work may be waiting on.
final class ReplayTaskSpawner: TaskSpawning, @unchecked Sendable {
    private struct State {
        var inFlight = 0
        /// Every task started through here, across processes
        var spawned = 0
        /// Bumped when the process dies: its tasks no longer count
        var process = 0
        var waiters: [CheckedContinuation<Void, Never>] = []
    }

    private let lock = NSLock()
    private var state = State()

    @discardableResult
    func spawn<Success: Sendable>(
        @_inheritActorContext @_implicitSelfCapture _ operation: sending @escaping @isolated(any) () async -> Success
    ) -> Task<Success, Never> {
        let process = started()
        let task = Task(operation: operation)
        Task { [weak self] in
            _ = await task.value
            self?.finished(process)
        }
        return task
    }

    @discardableResult
    func spawnDetached<Success: Sendable>(
        priority: TaskPriority?,
        _ operation: sending @escaping @isolated(any) () async -> Success
    ) -> Task<Success, Never> {
        let process = started()
        let task = Task.detached(priority: priority, operation: operation)
        Task.detached { [weak self] in
            _ = await task.value
            self?.finished(process)
        }
        return task
    }

    /// Returns once everything started has finished, or right away when `pending` says something is
    /// waiting to be answered. True when work was still running on entry.
    func settle(unlessPending pending: () -> Bool) async -> Bool {
        var running = false
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let now = lock.withLock { () -> Bool in
                running = state.inFlight > 0
                if !running || pending() { return true }
                state.waiters.append(continuation)
                return false
            }
            if now { continuation.resume() }
        }
        return running
    }

    /// How many tasks the SDK has started through here. None after an initialize means the SDK starts
    /// them some other way, and the runner can't wait for them.
    var spawned: Int { lock.withLock { state.spawned } }

    /// Something became pending: a settling wait returns, so it can be answered.
    func wake() {
        resume(lock.withLock { takeWaiters() })
    }

    /// The process died: what it started never finishes as far as the next one is concerned.
    func processDied() {
        resume(lock.withLock { () -> [CheckedContinuation<Void, Never>] in
            state.process += 1
            state.inFlight = 0
            return takeWaiters()
        })
    }

    private func started() -> Int {
        lock.withLock {
            state.inFlight += 1
            state.spawned += 1
            return state.process
        }
    }

    private func finished(_ process: Int) {
        resume(lock.withLock { () -> [CheckedContinuation<Void, Never>] in
            guard process == state.process else { return [] }
            state.inFlight -= 1
            guard state.inFlight == 0 else { return [] }
            return takeWaiters()
        })
    }

    /// Called under `lock`.
    private func takeWaiters() -> [CheckedContinuation<Void, Never>] {
        defer { state.waiters = [] }
        return state.waiters
    }

    private func resume(_ waiters: [CheckedContinuation<Void, Never>]) {
        waiters.forEach { $0.resume() }
    }
}
