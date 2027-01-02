import Foundation
import Synchronization
import Testing
@testable import drinkpulse

/// `flock` belongs to one open of the file, so two locks in this process exclude each other as two
/// processes do. A class, so that `deinit` can delete the folder of each test.
final class StoreLockTests {
    private let folder: URL
    private let url: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "store-lock-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appending(path: "store.lock")
    }

    deinit {
        // Best effort: a folder left behind in tmp does not affect another test.
        try? FileManager.default.removeItem(at: folder)
    }

    private func lock(_ mode: StoreLock.Mode) throws -> StoreLock {
        try StoreLock.tryAcquire(mode, at: url, creating: true)
    }

    /// The descriptors of this process that have the lock file open. Found by the file and not by a
    /// total, because other tests open files at the same time.
    private func openDescriptorCount() throws -> Int {
        var file = stat()
        try #require(stat(url.path, &file) == 0)
        return (0..<getdtablesize()).count { descriptor in
            var open = stat()
            return fstat(descriptor, &open) == 0 && open.st_dev == file.st_dev && open.st_ino == file.st_ino
        }
    }

    // MARK: - Modes

    @Test func twoSharedLocks_areHeldAtOnce() throws {
        let first = try lock(.shared)
        let second = try lock(.shared)
        defer { first.release(); second.release() }
        #expect(try openDescriptorCount() == 2)
    }

    @Test(arguments: [
        (held: StoreLock.Mode.exclusive, wanted: StoreLock.Mode.shared),
        (held: .shared, wanted: .exclusive),
        (held: .exclusive, wanted: .exclusive)
    ])
    func anExclusiveLock_excludesEveryOther(held: StoreLock.Mode, wanted: StoreLock.Mode) throws {
        let first = try lock(held)
        defer { first.release() }
        #expect(throws: StoreLockError.busy) { try lock(wanted) }
        #expect(try openDescriptorCount() == 1)
    }

    /// One reader that ends must not let a writer in while another one reads.
    @Test func exclusive_waitsForTheLastSharedLock() throws {
        let first = try lock(.shared)
        let second = try lock(.shared)
        first.release()
        #expect(throws: StoreLockError.busy) { try lock(.exclusive) }
        second.release()
        try lock(.exclusive).release()
    }

    // MARK: - The file

    @Test func withoutAFile_andNotCreating_isMissing_andCreatesNothing() throws {
        #expect(throws: StoreLockError.missing) { try StoreLock.tryAcquire(.shared, at: url, creating: false) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    }

    /// Waiting does not help here: only the app creates the file.
    @Test func acquire_withoutAFile_isMissingAtOnce() async {
        let clock = ContinuousClock()
        let start = clock.now
        await #expect(throws: StoreLockError.missing) {
            try await StoreLock.acquire(.shared, at: url, creating: false, timeout: .seconds(60))
        }
        #expect(clock.now - start < .seconds(30))
    }

    @Test func notCreating_usesTheFileThatIsThere() throws {
        try lock(.exclusive).release()
        let held = try StoreLock.tryAcquire(.exclusive, at: url, creating: false)
        defer { held.release() }
        #expect(throws: StoreLockError.busy) { try StoreLock.tryAcquire(.shared, at: url, creating: false) }
    }

    @Test func creatingInAMissingFolder_failsWithTheSystemError() {
        #expect(throws: StoreLockError.failed(ENOENT)) {
            try StoreLock.tryAcquire(.exclusive, at: folder.appending(path: "missing/store.lock"), creating: true)
        }
    }

    /// A pipe can be opened by its number, but `flock` refuses it.
    @Test func aFileThatCannotBeLocked_failsWithTheSystemError() {
        let pipe = Pipe()
        let pipeURL = URL(filePath: "/dev/fd/\(pipe.fileHandleForReading.fileDescriptor)")
        // Without this, Swift may close the pipe as soon as its number is read.
        _ = withExtendedLifetime(pipe) {
            #expect(throws: StoreLockError.failed(ENOTSUP)) {
                try StoreLock.tryAcquire(.shared, at: pipeURL, creating: false)
            }
        }
    }

    // MARK: - Release

    @Test func release_freesTheLock_andClosesTheFile() throws {
        let held = try lock(.exclusive)
        held.release()
        #expect(try openDescriptorCount() == 0)
        try lock(.exclusive).release()
    }

    @Test func deinit_freesTheLock_andClosesTheFile() throws {
        var held: StoreLock? = try lock(.exclusive)
        #expect(held != nil)
        #expect(throws: StoreLockError.busy) { try lock(.exclusive) }
        held = nil
        #expect(try openDescriptorCount() == 0)
        try lock(.exclusive).release()
    }

    /// The next open gets the lowest free number, which is mostly that of the released lock. A second
    /// close of this number would free the lock of someone else.
    @Test func aSecondRelease_doesNotTouchALaterLock() throws {
        let first = try lock(.exclusive)
        first.release()
        let second = try lock(.exclusive)
        defer { second.release() }
        first.release()
        #expect(throws: StoreLockError.busy) { try lock(.shared) }
    }

    /// Each thread opens the file again right after its release. A second close would hit one of these.
    @Test func releaseFromManyThreads_closesOnce() throws {
        for _ in 0..<50 {
            let held = try lock(.exclusive)
            let later = Mutex<[StoreLock]>([])
            DispatchQueue.concurrentPerform(iterations: 16) { [url] _ in
                held.release()
                // `try?`: a lock that fails is missing in the count below.
                guard let next = try? StoreLock.tryAcquire(.shared, at: url, creating: false) else { return }
                later.withLock { $0.append(next) }
            }
            #expect(try openDescriptorCount() == 16)
            later.withLock { $0.forEach { $0.release() } }
            #expect(try openDescriptorCount() == 0)
        }
    }

    // MARK: - Waiting

    @Test func acquire_ofAFreeLock_holdsIt() async throws {
        let held = try await StoreLock.acquire(.exclusive, at: url, creating: true, timeout: .zero)
        defer { held.release() }
        #expect(throws: StoreLockError.busy) { try lock(.shared) }
    }

    @Test func acquire_isBusyAfterTheTimeout_andNotBefore() async throws {
        let held = try lock(.exclusive)
        defer { held.release() }
        let clock = ContinuousClock()
        let start = clock.now
        await #expect(throws: StoreLockError.busy) {
            try await StoreLock.acquire(.shared, at: url, creating: true, timeout: .milliseconds(300))
        }
        let waited = clock.now - start
        #expect(waited >= .milliseconds(300))
        #expect(waited < .seconds(30))
        #expect(try openDescriptorCount() == 1)
    }

    /// The main thread is blocked until the waiter has the lock, so a wait that needs the main thread can
    /// never get it. The lock stays held for the first 0.3 s, so that the first try of the waiter fails and
    /// only a later one can get it.
    @MainActor
    @Test func acquire_getsALockThatBecomesFree_whileTheMainThreadIsBlocked() async throws {
        let held = try lock(.exclusive)
        var isWaiting = false
        let waiter = Task {
            isWaiting = true
            return try await StoreLock.acquire(.shared, at: url, creating: true, timeout: .seconds(60))
        }
        while !isWaiting { await Task.yield() }
        blockThread(seconds: 0.3)
        held.release()
        #expect(blockUntilTheLockIsTaken(limit: .seconds(30)))
        try await waiter.value.release()
    }

    /// `Thread.sleep` cannot be called from an async function directly.
    private func blockThread(seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }

    /// Blocks the calling thread. False when nobody took the lock in time.
    private func blockUntilTheLockIsTaken(limit: Duration) -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + limit
        while clock.now < deadline {
            // Any error ends the loop, and `.busy` is the only one that an existing file can give.
            guard let probe = try? lock(.exclusive) else { return true }
            probe.release()
            blockThread(seconds: 0.02)
        }
        return false
    }

    // MARK: - Cancelling

    @Test func aCancelledWait_endsAsBusyLongBeforeTheTimeout_andLeavesNothingOpen() async throws {
        let held = try lock(.exclusive)
        let clock = ContinuousClock()
        let start = clock.now
        let waiter = Task { [url] in
            try await StoreLock.acquire(.shared, at: url, creating: true, timeout: .seconds(300))
        }
        try await Task.sleep(for: .milliseconds(120))
        waiter.cancel()
        await #expect(throws: StoreLockError.busy) { try await waiter.value }
        #expect(clock.now - start < .seconds(60))
        #expect(try openDescriptorCount() == 1)

        held.release()
        try lock(.exclusive).release()
        #expect(try openDescriptorCount() == 0)
    }

    // MARK: - Waiting without a suspension

    private func acquireBlocking(
        timeout: Duration, creating: Bool = true, isCancelled: () -> Bool = { false }
    ) throws -> StoreLock {
        try StoreLock.acquireBlocking(.shared, at: url, creating: creating, timeout: timeout, isCancelled: isCancelled)
    }

    @Test func blocking_ofAFreeLock_holdsIt() throws {
        let held = try acquireBlocking(timeout: .zero)
        defer { held.release() }
        #expect(throws: StoreLockError.busy) { try lock(.exclusive) }
        try lock(.shared).release()
    }

    @Test func blocking_isBusyAfterTheTimeout_andNotBefore() throws {
        let held = try lock(.exclusive)
        defer { held.release() }
        let start = ContinuousClock.now
        #expect(throws: StoreLockError.busy) { try acquireBlocking(timeout: .milliseconds(220)) }
        let waited = ContinuousClock.now - start
        #expect(waited >= .milliseconds(220))
        #expect(waited < .seconds(30))
        #expect(try openDescriptorCount() == 1)
    }

    /// Released after the second try, so that only a later one can get the lock.
    @Test func blocking_getsALockThatBecomesFree() throws {
        let held = try lock(.exclusive)
        var tries = 0
        let taken = try acquireBlocking(timeout: .seconds(60)) {
            tries += 1
            if tries == 3 { held.release() }
            return false
        }
        defer { taken.release() }
        #expect(tries == 3)
        #expect(throws: StoreLockError.busy) { try lock(.exclusive) }
    }

    @Test func blocking_withoutAFile_isMissingAtOnce() {
        let start = ContinuousClock.now
        #expect(throws: StoreLockError.missing) { try acquireBlocking(timeout: .seconds(60), creating: false) }
        #expect(ContinuousClock.now - start < .seconds(30))
    }

    @Test(arguments: [0, 2]) func blocking_endsAsBusy_whenCancelled(afterTries: Int) throws {
        let held = try lock(.exclusive)
        defer { held.release() }
        let start = ContinuousClock.now
        var tries = 0
        #expect(throws: StoreLockError.busy) {
            try acquireBlocking(timeout: .seconds(300)) {
                defer { tries += 1 }
                return tries == afterTries
            }
        }
        #expect(tries == afterTries + 1)
        #expect(ContinuousClock.now - start < .seconds(60))
        #expect(try openDescriptorCount() == 1)
    }
}
