import Foundation
import Synchronization

nonisolated enum StoreLockError: Error, Equatable {
    /// The last try found the lock taken. A cancelled wait ends like this too, and the lock may be free by
    /// then: a caller that shows "in use" has to check first whether it was cancelled.
    case busy
    /// There is no lock file, and the caller may not create it.
    case missing
    /// Any other failure, with its `errno`.
    case failed(Int32)
}

/// The lock between the app and the widget for work on the store files (ADR 0025): exclusive for the app
/// while it changes files, shared for each read of the widget.
///
/// `flock` belongs to the open file, so the system frees it when the process ends, and two locks in one
/// process exclude each other. Nobody may delete the file, or two processes could lock two files.
///
/// End it with `release()`. `deinit` is only the safety net: Swift may free an object after its last use,
/// which can be before the end of the work that needs the lock.
nonisolated final class StoreLock: Sendable {
    enum Mode {
        case shared, exclusive
    }

    private static let pollInterval = Duration.milliseconds(50)

    /// Nil after the release, so that a file descriptor is never closed twice. The system reuses the
    /// numbers, and a second close would hit a file of someone else.
    private let descriptor: Mutex<Int32?>

    private init(descriptor: Int32) {
        self.descriptor = Mutex(descriptor)
    }

    deinit {
        release()
    }

    /// One try, without waiting. Only the app passes `creating: true`.
    static func tryAcquire(_ mode: Mode, at url: URL, creating: Bool) throws(StoreLockError) -> StoreLock {
        let descriptor = open(url.path, O_RDONLY | O_CLOEXEC | (creating ? O_CREAT : 0), 0o600)
        guard descriptor >= 0 else {
            let code = errno
            throw code == ENOENT && !creating ? .missing : .failed(code)
        }
        guard flock(descriptor, (mode == .shared ? LOCK_SH : LOCK_EX) | LOCK_NB) == 0 else {
            let code = errno
            close(descriptor)
            throw code == EWOULDBLOCK ? .busy : .failed(code)
        }
        return StoreLock(descriptor: descriptor)
    }

    /// Tries again every 50 ms until the timeout, and throws `.busy` after it. `@concurrent`, because this
    /// target runs a nonisolated async function on the actor of the caller, often the main actor.
    @concurrent
    static func acquire(
        _ mode: Mode, at url: URL, creating: Bool, timeout: Duration
    ) async throws(StoreLockError) -> StoreLock {
        let deadline = ContinuousClock.now + timeout
        while true {
            if let lock = try tryAcquire(mode, at: url, creating: creating, before: deadline) { return lock }
            do {
                try await ContinuousClock().sleep(until: nextTry(before: deadline))
            } catch {
                // Only cancelling ends a sleep early.
                throw .busy
            }
        }
    }

    /// The same wait for work that cannot suspend, as in `performExpiringActivity`. It blocks its thread, so
    /// never call it on the main thread. `isCancelled` is asked before each try and ends the wait as `.busy`.
    @available(*, noasync)
    static func acquireBlocking(
        _ mode: Mode, at url: URL, creating: Bool, timeout: Duration, isCancelled: () -> Bool
    ) throws(StoreLockError) -> StoreLock {
        let deadline = ContinuousClock.now + timeout
        while !isCancelled() {
            if let lock = try tryAcquire(mode, at: url, creating: creating, before: deadline) { return lock }
            Thread.sleep(forTimeInterval: (nextTry(before: deadline) - .now) / .seconds(1))
        }
        throw .busy
    }

    /// Nil when the lock is taken and there is time for another try.
    private static func tryAcquire(
        _ mode: Mode, at url: URL, creating: Bool, before deadline: ContinuousClock.Instant
    ) throws(StoreLockError) -> StoreLock? {
        do {
            return try tryAcquire(mode, at: url, creating: creating)
        } catch {
            guard error == .busy, ContinuousClock.now < deadline else { throw error }
            return nil
        }
    }

    private static func nextTry(before deadline: ContinuousClock.Instant) -> ContinuousClock.Instant {
        min(.now + pollInterval, deadline)
    }

    /// More than one call, also from several threads, is no error.
    func release() {
        descriptor.withLock { descriptor in
            // Closing the only descriptor of this open file also frees its lock.
            if let number = descriptor { close(number) }
            descriptor = nil
        }
    }
}
