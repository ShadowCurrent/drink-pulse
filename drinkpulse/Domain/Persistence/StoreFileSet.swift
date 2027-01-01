import Foundation

/// The SQLite file set of one store: main file, `-wal` and `-shm` (same suffix convention as
/// `StoreBootstrap.storeFiles(of:)`).
nonisolated struct StoreFileSet: Sendable, Equatable {
    static let suffixes = ["", "-wal", "-shm"]

    let storeURL: URL

    var allURLs: [URL] { Self.suffixes.map(url(suffix:)) }

    func url(suffix: String) -> URL {
        storeURL.deletingPathExtension().appendingPathExtension(storeURL.pathExtension + suffix)
    }

    func presentFiles(using ops: StoreFileOps) -> [URL] {
        allURLs.filter(ops.exists)
    }

    /// Summed size of the present files; a missing file counts 0 bytes.
    func totalBytes(using ops: StoreFileOps) -> Int64 {
        allURLs.reduce(0) { $0 + (ops.exists($1) ? ops.size($1) ?? 0 : 0) }
    }
}

/// Every file operation of the recovery safety net goes through this seam, so tests can
/// script failures and plan 14-05 can instrument disk usage.
nonisolated struct StoreFileOps: Sendable {
    var copy: @Sendable (URL, URL) throws -> Void
    var move: @Sendable (URL, URL) throws -> Void
    var remove: @Sendable (URL) throws -> Void
    var exists: @Sendable (URL) -> Bool
    var size: @Sendable (URL) -> Int64?
    var contentsEqual: @Sendable (URL, URL) -> Bool
    var makeDirectory: @Sendable (URL) throws -> Void
    var listDirectory: @Sendable (URL) throws -> [String]

    static let live = StoreFileOps(
        copy: { try FileManager.default.copyItem(at: $0, to: $1) },
        move: { try FileManager.default.moveItem(at: $0, to: $1) },
        remove: { try FileManager.default.removeItem(at: $0) },
        exists: { FileManager.default.fileExists(atPath: $0.path) },
        size: { url in
            ((try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?.int64Value
        },
        contentsEqual: { FileManager.default.contentsEqual(atPath: $0.path, andPath: $1.path) },
        makeDirectory: { try FileManager.default.createDirectory(at: $0, withIntermediateDirectories: true) },
        listDirectory: { try FileManager.default.contentsOfDirectory(atPath: $0.path) }
    )
}

nonisolated extension StoreFileOps {
    /// Both files have the same bytes, or both are missing.
    func isSame(_ file: URL, _ copy: URL) -> Bool {
        let hasFile = exists(file)
        return hasFile == exists(copy) && (!hasFile || contentsEqual(file, copy))
    }
}
