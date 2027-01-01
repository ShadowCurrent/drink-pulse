import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

nonisolated enum StoreMoveError: Error, Equatable {
    case sourceMissing
    case targetExists
    case outOfSpace
    /// A file operation before the rename failed.
    case copyFailed
    /// A copy is not equal to its source, or the source changed during the copy.
    case different
    case renameFailed
}

/// Brings a closed store into another folder (ADR 0025): copy into `<target>.incoming-<id>`, compare,
/// force to disk, rename to `<target>`. The rename is the only switch: without the target folder the
/// source is the truth, with it the target. The source is only read. After a kill an incoming folder can
/// remain, which the next run removes.
///
/// Takes no lock and does not know whether the store may move: the caller does both.
nonisolated struct StoreMover {
    private let source: URL
    private let targetFolder: URL
    private let ops: StoreFileOps
    private let available: Int64?
    private let sync: (URL) throws -> Void
    private let setClass: (URL) -> Void

    /// `available` is the free space in bytes; nil means unknown, and the move tries.
    init(
        source: URL, targetFolder: URL, ops: StoreFileOps, available: Int64?,
        sync: @escaping (URL) throws -> Void = StoreMover.flushToDisk,
        setClass: @escaping (URL) -> Void = FileProtection.setUntilFirstUnlock
    ) {
        self.source = source
        self.targetFolder = targetFolder
        self.ops = ops
        self.available = available
        self.sync = sync
        self.setClass = setClass
    }

    private var parent: URL { targetFolder.deletingLastPathComponent() }
    private var incomingPrefix: String { targetFolder.lastPathComponent + ".incoming-" }

    /// Everything that moves. Not the `-shm`: it holds no data, and SQLite builds it from the `-wal`.
    private var files: [URL] {
        [source, StoreFileSet(storeURL: source).url(suffix: "-wal"), StoreStateFile.url(forStore: source)]
    }

    /// An error means that this run did not create the target folder. The source is the truth only if the
    /// target folder does not exist.
    func run() throws(StoreMoveError) {
        let start = ContinuousClock.now
        guard !ops.exists(targetFolder) else { throw .targetExists }
        guard ops.exists(source) else { throw .sourceMissing }
        removeLeftovers()
        guard hasSpace() else {
            log.error("Store move stopped: not enough space")
            throw .outOfSpace
        }
        let incoming = parent.appending(
            path: incomingPrefix + PreMigrationBackup.shortID(), directoryHint: .isDirectory
        )
        let count: Int
        do throws(StoreMoveError) {
            count = try fill(incoming)
            try rename(incoming)
        } catch {
            // If the source vanished during the move, this folder could be the last copy.
            if ops.exists(source), ops.exists(incoming) { remove(incoming) }
            throw error
        }
        // The target is the truth now, so nothing below may fail the move.
        do {
            try sync(parent)
        } catch {
            log.error("Store move: flush after the rename failed: \(Self.type(of: error), privacy: .public)")
        }
        let elapsedMs = Int((ContinuousClock.now - start) / .milliseconds(1))
        log.notice("Store moved: \(count, privacy: .public) files in \(elapsedMs, privacy: .public) ms")
    }

    /// Removes what interrupted moves left next to the target, but only while the source or the target has
    /// its main file: otherwise a leftover could be the last copy. A failure is logged only: a leftover
    /// takes space but is never opened.
    func removeLeftovers() {
        let target = targetFolder.appending(path: source.lastPathComponent)
        guard ops.exists(parent), ops.exists(source) || ops.exists(target) else { return }
        do {
            for name in try ops.listDirectory(parent) where name.hasPrefix(incomingPrefix) {
                remove(parent.appending(path: name))
            }
        } catch {
            log.error("Store move: leftovers not listed: \(Self.type(of: error), privacy: .public)")
        }
    }

    /// True when an interrupted move left a folder, or when nobody can tell.
    func hasLeftover() -> Bool { hasLeftover { _ in true } }

    /// The same for a folder with the main file in it. Without the source and the target that file could be
    /// the last copy.
    func hasLeftoverWithStore() -> Bool {
        hasLeftover { ops.exists($0.appending(path: source.lastPathComponent)) }
    }

    private func hasLeftover(where matches: (URL) -> Bool) -> Bool {
        do {
            return try ops.listDirectory(parent).contains { name in
                name.hasPrefix(incomingPrefix) && matches(parent.appending(path: name))
            }
        } catch {
            log.error("Store move: leftovers not listed: \(Self.type(of: error), privacy: .public)")
            return true
        }
    }

    // MARK: - Steps

    /// Twice the store size, at least 50 MB.
    private func hasSpace() -> Bool {
        guard let available else { return true }
        let (twice, overflow) = StoreFileSet(storeURL: source).totalBytes(using: ops).multipliedReportingOverflow(by: 2)
        return available >= max(overflow ? .max : twice, StoragePreflight.floorBytes)
    }

    /// Returns the number of copied files.
    private func fill(_ incoming: URL) throws(StoreMoveError) -> Int {
        try step("create folder") { try ops.makeDirectory(incoming) }
        let copies = files.map { (source: $0, copy: incoming.appending(path: $0.lastPathComponent)) }
        let present = copies.filter { ops.exists($0.source) }
        for file in present {
            try step("copy") { try ops.copy(file.source, file.copy) }
        }
        // After the last copy and for the missing files too, so that a change in between shows.
        guard copies.allSatisfy({ ops.isSame($0.source, $0.copy) }) else {
            log.error("Store move stopped: a copy differs")
            throw .different
        }
        let written = present.map(\.copy) + [incoming]
        written.forEach(setClass)
        for item in written {
            try step("flush") { try sync(item) }
        }
        return present.count
    }

    private func rename(_ incoming: URL) throws(StoreMoveError) {
        do {
            try ops.move(incoming, targetFolder)
        } catch {
            log.error("Store move step rename failed: \(Self.type(of: error), privacy: .public)")
            // The files decide, not the error: with the folder at the target, the switch has happened.
            guard ops.exists(targetFolder), !ops.exists(incoming) else { throw .renameFailed }
        }
    }

    private func step(_ name: String, _ work: () throws -> Void) throws(StoreMoveError) {
        do {
            try work()
        } catch {
            log.error("Store move step \(name, privacy: .public) failed: \(Self.type(of: error), privacy: .public)")
            throw PreMigrationBackup.isOutOfSpace(error) ? .outOfSpace : .copyFailed
        }
    }

    private func remove(_ incoming: URL) {
        do {
            try ops.remove(incoming)
        } catch {
            log.error("Store move: incoming folder not removed: \(Self.type(of: error), privacy: .public)")
        }
    }

    private static func type(of error: any Error) -> String { String(describing: Swift.type(of: error)) }

    // MARK: - Flush

    /// `F_FULLFSYNC`, because `fsync` alone only reaches the drive, which may write later and in another
    /// order (man page fsync(2)). Works for folders too.
    static func flushToDisk(_ url: URL) throws {
        let descriptor = open(url.path, O_RDONLY | O_CLOEXEC)
        guard descriptor >= 0 else { throw posixError(errno) }
        defer { close(descriptor) }
        let fullFlush = fcntl(descriptor, F_FULLFSYNC)
        let fullFlushCode = errno
        if fullFlush == 0 { return }
        // Only for a file system without it: after a real write error `fsync` could still report success.
        guard [ENOTSUP, ENOTTY, ENODEV].contains(fullFlushCode) else { throw posixError(fullFlushCode) }
        let flush = fsync(descriptor)
        let flushCode = errno
        guard flush == 0 else { throw posixError(flushCode) }
    }

    static func posixError(_ code: Int32) -> POSIXError { POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO) }
}
