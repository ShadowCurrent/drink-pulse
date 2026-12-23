import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "DataTransfer")

nonisolated extension BackupExport {
    static let backupPrefix = "drinkpulse-backup-"
    static let recoveredPrefix = "drinkpulse-recovered-"

    /// Delete All Data removes the backup files that an older build left in the temporary folder:
    /// each holds the full history. The exporters of today write no file there. Matches direct
    /// children by prefix and extension and nothing else. False when something may remain.
    static func removeTemporaryFiles(in tempRoot: URL, ops: StoreFileOps = .live) -> Bool {
        let names: [String]
        do {
            names = try ops.listDirectory(tempRoot)
        } catch {
            log.error("Temporary directory could not be listed")
            return false
        }
        var isComplete = true
        for name in names where isBackupFile(name) {
            do {
                try ops.remove(tempRoot.appendingPathComponent(name))
            } catch {
                log.error("Temporary backup file not removed")
                isComplete = false
            }
        }
        return isComplete
    }

    private static func isBackupFile(_ name: String) -> Bool {
        name.hasSuffix(".json") && (name.hasPrefix(backupPrefix) || name.hasPrefix(recoveredPrefix))
    }
}
