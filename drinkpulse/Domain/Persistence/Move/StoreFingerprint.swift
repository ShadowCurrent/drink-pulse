import Foundation

/// Size and modification time of the two files of a store that hold data. Equal values mean that nobody
/// wrote to the store in between. The `-shm` does not count: SQLite changes it for readers too.
nonisolated struct StoreFingerprint: Codable, Equatable, Sendable {
    struct File: Codable, Equatable, Sendable {
        var size: Int64
        /// Nanoseconds since 1970. A `Date` would round them.
        var modifiedNs: Int64
    }

    /// Nil when there is no such file.
    var main: File?
    var wal: File?

    /// Throws when a file cannot be examined, which is not the same as "no file".
    static func read(_ storeURL: URL) throws -> StoreFingerprint {
        StoreFingerprint(
            main: try file(at: storeURL), wal: try file(at: StoreFileSet(storeURL: storeURL).url(suffix: "-wal"))
        )
    }

    private static func file(at url: URL) throws -> File? {
        var info = stat()
        guard lstat(url.path, &info) == 0 else {
            let code = errno
            guard code == ENOENT else { throw StoreMover.posixError(code) }
            return nil
        }
        let modifiedNs = Int64(info.st_mtimespec.tv_sec) * 1_000_000_000 + Int64(info.st_mtimespec.tv_nsec)
        return File(size: info.st_size, modifiedNs: modifiedNs)
    }

    /// True when every file that is still there is as in `other`.
    func isRest(of other: StoreFingerprint) -> Bool {
        (main == nil || main == other.main) && (wal == nil || wal == other.wal)
    }
}
