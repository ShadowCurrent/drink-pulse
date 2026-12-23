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

    /// Removes what an ended process left in the temporary directory: scratch copies and the
    /// copies of "Save a copy to Files". Both hold health data. Matches direct children by their
    /// exact prefix and nothing else. Call it once per launch, before the first read or export.
    @discardableResult
    static func sweep(tempRoot: URL = .temporaryDirectory, ops: StoreFileOps = .live) -> Bool {
        let names: [String]
        do {
            names = try ops.listDirectory(tempRoot)
        } catch {
            log.error("Temporary directory could not be listed")
            return true
        }
        for name in names where name.hasPrefix(prefix) || name.hasPrefix(StoreCopyExport.folderPrefix) {
            remove(tempRoot.appendingPathComponent(name), ops: ops)
        }
        return true
    }
}
