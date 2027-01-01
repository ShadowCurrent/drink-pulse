import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The end of the old store. Each way first writes to the receipt what it is going to do, so that the next
/// launch can finish it after a kill at any point.
extension StoreMoveFollowUp {
    private var oldFolder: URL { oldStoreURL.deletingLastPathComponent() }
    private var oldStateURL: URL { StoreStateFile.url(forStore: oldStoreURL) }

    /// The only place that deletes a complete copy of the history. Call it only after the decision `remove`.
    func removeOldStore(_ receipt: StoreMoveReceipt) throws {
        var receipt = receipt
        if receipt.removalStartedAt == nil {
            receipt.removalStartedAt = now()
            try save(receipt)
        }
        try flushReceipt()
        // Somebody could have written since the decision. The next launch then keeps it as a copy.
        let oldFiles = try StoreFingerprint.read(oldStoreURL)
        guard OldStoreRetention.decision(receipt: receipt, oldFiles: oldFiles, now: now()) == .remove else {
            log.error("Old store not removed: it changed")
            return
        }
        // The main file last, so that what is left is a store as long as possible.
        let set = StoreFileSet(storeURL: oldStoreURL)
        let files = [set.url(suffix: "-wal"), set.url(suffix: "-shm"), oldStateURL, oldStoreURL].filter(ops.exists)
        for file in files { try ops.remove(file) }
        try finish(receipt)
        log.notice("Old store removed: \(files.count, privacy: .public) files")
    }

    /// Moves the old store to the recovered copies, which nothing deletes before the user has handled them.
    func preserveOldStore(_ receipt: StoreMoveReceipt) throws {
        var receipt = receipt
        let name = copyName(for: receipt)
        if receipt.copyFolderName != name {
            receipt.copyFolderName = name
            try save(receipt)
        }
        try flushReceipt()
        let folder = copyFolder(name)
        if ops.exists(mainFile(in: folder)) {
            // Stopped after the main file: without the `-wal` the copy would miss drinks.
            for file in StoreFileSet(storeURL: oldStoreURL).presentFiles(using: ops) {
                let target = folder.appending(path: file.lastPathComponent)
                if !ops.exists(target) { try ops.move(file, target) }
            }
        } else if ops.exists(oldStoreURL) {
            try StoreBootstrap.recoverStore(
                at: oldStoreURL, recoveryRoot: recoveryRoot, folderName: name, moveItem: ops.move
            )
        } else {
            log.error("Old store not kept as a copy: its main file is gone")
            return try finish(receipt)
        }
        if ops.exists(oldStateURL) { try ops.remove(oldStateURL) }
        try flush(folder)
        try finish(receipt)
        log.notice("Old store kept as a recovered copy")
    }

    /// The files are on disk as they are now, before the receipt says so.
    private func finish(_ receipt: StoreMoveReceipt) throws {
        var receipt = receipt
        receipt.removalStartedAt = nil
        receipt.copyFolderName = nil
        receipt.oldStoreRemovedAt = now()
        try flush(oldFolder)
        try save(receipt)
    }

    /// Also when the intent is from an earlier launch, which may have ended before its flush.
    private func flushReceipt() throws {
        try flush(location.receiptURL)
        try flush(location.receiptURL.deletingLastPathComponent())
    }

    // MARK: - The recovered copy

    /// The name from the receipt, unless an older build made a new store after that copy got its main file.
    /// That copy then stays without the `-wal` that was still at the old place: the older build has replaced it.
    private func copyName(for receipt: StoreMoveReceipt) -> String {
        if let name = receipt.copyFolderName, !(ops.exists(mainFile(in: copyFolder(name))) && ops.exists(oldStoreURL)) {
            return name
        }
        // `RecoveredCopyCatalog` reads the date from the name.
        let timestamp = ISO8601DateFormatter().string(from: now()).replacingOccurrences(of: ":", with: "-")
        return "\(timestamp)-\(PreMigrationBackup.shortID())"
    }

    private func copyFolder(_ name: String) -> URL { recoveryRoot.appending(path: name, directoryHint: .isDirectory) }
    private func mainFile(in folder: URL) -> URL { folder.appending(path: oldStoreURL.lastPathComponent) }
}
