import Foundation
import Testing
@testable import drinkpulse

/// Measures bytes on disk under one directory for the REC-16 disk-usage tests (plan 14-05).
/// Samples after every instrumented file operation and, while `ModelContainer.init` runs, from
/// a background poller every 2 ms; keeps the maximum. Sizes stay inside assertions: nothing here
/// prints or logs them (REC-15).
///
/// Limits: SQLite-internal growth that appears and disappears between two samples is not
/// observable (edge REC-16/concurrency); files SQLite or SwiftData write outside the store
/// directory (the container `tmp/`, SQLite temp files, the `CurrentSchemaDigest` scratch store)
/// are not counted, because parallel tests share the temp folder (14-05 final review).
final class DiskUsageMeter: @unchecked Sendable {
    let directory: URL
    /// File names left out of the total (the small store state file is metadata, not store data).
    let excludedNames: Set<String>
    private let lock = NSLock()
    private var peak: Int64 = 0
    /// Runs in `sample()` between measuring and recording; a test makes a sample late with it.
    var beforeRecording: () -> Void = {}

    init(directory: URL, excludedNames: Set<String>) {
        self.directory = directory
        self.excludedNames = excludedNames
    }

    /// Logical size of every regular file under `directory`, except `excludedNames`.
    func total() -> Int64 {
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey]
        guard let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: keys) else {
            return 0
        }
        var sum: Int64 = 0
        for case let url as URL in enumerator where !excludedNames.contains(url.lastPathComponent) {
            // A file moved or removed between listing and reading counts as 0: the next sample sees
            // it at its new place.
            guard let values = try? url.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
            sum += Int64(values.fileSize ?? 0)
        }
        return sum
    }

    func sample() {
        let current = total()
        beforeRecording()
        lock.withLock { peak = max(peak, current) }
    }

    /// Starts a new peak window at the current total.
    func resetPeak() {
        let current = total()
        lock.withLock { peak = current }
    }

    var peakBytes: Int64 { lock.withLock { peak } }

    /// `ops` with a sample after every copy, move and remove.
    func instrumented(_ ops: StoreFileOps) -> StoreFileOps {
        var wrapped = ops
        wrapped.copy = { [self] from, to in
            defer { sample() }
            try ops.copy(from, to)
        }
        wrapped.move = { [self] from, to in
            defer { sample() }
            try ops.move(from, to)
        }
        wrapped.remove = { [self] url in
            defer { sample() }
            try ops.remove(url)
        }
        return wrapped
    }

    /// Runs `body` while a poller thread samples every 2 ms. Returns after the poller has ended,
    /// so a late sample never counts for the next peak window.
    func whileSampling<T>(_ body: () throws -> T) rethrows -> T {
        let running = RunningFlag()
        let ended = DispatchSemaphore(value: 0)
        let poller = Thread { [self] in
            while running.isRunning {
                sample()
                usleep(2_000)
            }
            ended.signal()
        }
        // The caller waits for the poller, so it must not run at a lower priority.
        poller.qualityOfService = .userInteractive
        poller.start()
        sample()
        defer {
            running.stop()
            if ended.wait(timeout: .now() + 10) == .timedOut { Issue.record("the disk poller did not end") }
            sample()
        }
        return try body()
    }
}

/// A lock-protected stop flag shared with the poller.
private final class RunningFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var running = true

    var isRunning: Bool { lock.withLock { running } }
    func stop() { lock.withLock { running = false } }
}
