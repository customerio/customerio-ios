import Foundation

// allows us to more easily have automated tests with threading
public protocol ThreadUtil {
    /// Schedules deferrable bulk work that should not compete with user-visible operations.
    func runBackground(_ block: @escaping () -> Void)

    /// Schedules non-interactive work that should run above deferrable background processing.
    func runUtility(_ block: @escaping () -> Void)

    /// Schedules work that must execute on the main thread.
    func runMain(_ block: @escaping () -> Void)

    /// Schedules work asynchronously in main-actor isolation and FIFO order. The ordering lets
    /// callers combine related main-thread mutations into one operation without interleaving.
    func runMainActor(_ block: @MainActor @escaping () -> Void)
}

public extension ThreadUtil {
    /// Preserves source compatibility for conformers that predate the utility scheduling seam.
    func runUtility(_ block: @escaping () -> Void) {
        runBackground(block)
    }

    /// Preserves source compatibility with the same asynchronous semantics as the production implementation.
    func runMainActor(_ block: @MainActor @escaping () -> Void) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                block()
            }
        }
    }
}

// sourcery: InjectRegisterShared = "ThreadUtil"
public class CioThreadUtil: ThreadUtil {
    public func runMain(_ block: @escaping () -> Void) {
        DispatchQueue.main.async(execute: block)
    }

    public func runMainActor(_ block: @MainActor @escaping () -> Void) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                block()
            }
        }
    }

    public func runBackground(_ block: @escaping () -> Void) {
        dispatchToGlobalQueue(.background, block)
    }

    public func runUtility(_ block: @escaping () -> Void) {
        dispatchToGlobalQueue(.utility, block)
    }

    // Tests override this to check the queue choice without waiting on a real queue. A method rather than an
    // init parameter, because the DI template passes every designated init's parameters to the generated call.
    func dispatchToGlobalQueue(_ qos: DispatchQoS.QoSClass, _ block: @escaping () -> Void) {
        DispatchQueue.global(qos: qos).async(execute: block)
    }
}
