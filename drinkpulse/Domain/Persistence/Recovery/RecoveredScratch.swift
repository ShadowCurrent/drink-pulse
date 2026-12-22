import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The temporary folder one recovered copy is opened in. Opening a store of an older version
/// migrates it, so the original is never opened, only its scratch copy. The folder holds health
/// data: every read removes its own.
nonisolated enum RecoveredScratch {
    static let prefix = "RecoveredStoreScratch-"

    static func makeFolder(in tempRoot: URL, ops: StoreFileOps = .live) throws -> URL {
        let folder = tempRoot.appendingPathComponent(prefix + PreMigrationBackup.shortID(), isDirectory: true)
        try ops.makeDirectory(folder)
        return folder
    }

    static func remove(_ folder: URL, ops: StoreFileOps = .live) {
        do { try ops.remove(folder) } catch { log.error("Recovered scratch removal failed") }
    }

    static func sweep(tempRoot: URL = .temporaryDirectory, ops: StoreFileOps = .live) {}
}
