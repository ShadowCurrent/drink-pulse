import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

nonisolated enum BackupError: Error, Equatable {
    case sourceMissing
    case copyFailed(outOfSpace: Bool)
    case sizeMismatch
    case verifyFailed
    case destinationOccupied
    case swapFailed
}

/// The single verified pre-migration backup (REC-04, D-18, D-19). Order: copy into
/// `.incoming-<hex>`, verify, rename to `<fromSchema>`, and only then remove older folders.
/// Any failure removes only the `.incoming` folder; the previous backup stays intact.
/// Copies take the live main file's protection class; the exclude-from-backup value is
/// never touched (D-15).
nonisolated struct PreMigrationBackup: Sendable {
    let root: URL
    let ops: StoreFileOps
    /// Verifies a copied set from its main file (sidecars beside it), e.g. `quick_check`.
    let verifyCopy: @Sendable (URL) -> Bool

    /// `Application Support/PreMigrationBackups`; injectable for Delete All Data (Phase 15).
    static func defaultRoot() -> URL {
        URL.applicationSupportDirectory.appendingPathComponent("PreMigrationBackups", isDirectory: true)
    }

    func folder(_ name: String) -> URL { root.appendingPathComponent(name, isDirectory: true) }

    /// With `keepingOlder` (the state file is unreadable, so nothing says which backup still
    /// matters) no existing backup is replaced or removed: a backup identical to the live set is
    /// reused, otherwise the copy gets a folder name of its own.
    func ensureBackup(
        of set: StoreFileSet, fromSchema: String, fromDigest: String?, existing: BackupRecord?, keepingOlder: Bool = false
    ) throws(BackupError) -> BackupRecord {
        let mainName = set.storeURL.lastPathComponent
        if let existing, existing.fromSchema == fromSchema, let fromDigest, existing.fromDigest == fromDigest,
           ops.exists(folder(existing.folderName).appendingPathComponent(mainName)) {
            return existing
        }
        let present = set.presentFiles(using: ops)
        guard present.contains(set.storeURL) else { throw .sourceMissing }
        var folderName = fromSchema
        if keepingOlder {
            if let same = identicalBackup(to: set) {
                return BackupRecord(folderName: same, fromSchema: fromSchema, fromDigest: fromDigest)
            }
            if ops.exists(folder(fromSchema)) { folderName = "\(fromSchema)-\(Self.shortID())" }
        }

        let incoming = folder(".incoming-\(Self.shortID())")
        do {
            try ops.makeDirectory(incoming)
        } catch {
            throw .copyFailed(outOfSpace: Self.isOutOfSpace(error))
        }
        do throws(BackupError) {
            try copyVerified(present, into: incoming, protectionFrom: set.storeURL)
            try swap(incoming, into: folderName)
        } catch {
            try? ops.remove(incoming) // Best effort: a leftover .incoming is removed by the next backup.
            log.error("Pre-migration backup failed")
            throw error
        }
        if !keepingOlder { removeOtherFolders(keeping: folderName) }
        return BackupRecord(folderName: folderName, fromSchema: fromSchema, fromDigest: fromDigest)
    }

    /// Copies the backup to the live paths; never overwrites an existing live file. All or
    /// nothing: on any failure the files restored by this call are removed again (the backup
    /// still holds them), so the live paths stay free for the caller's rollback.
    func restore(_ record: BackupRecord, to set: StoreFileSet) throws(BackupError) {
        let source = folder(record.folderName)
        let pairs = set.allURLs
            .map { (source.appendingPathComponent($0.lastPathComponent), $0) }
            .filter { ops.exists($0.0) }
        guard pairs.contains(where: { $0.1 == set.storeURL }) else { throw .sourceMissing }
        guard !pairs.contains(where: { ops.exists($0.1) }) else { throw .destinationOccupied }
        var restored: [URL] = []
        do throws(BackupError) {
            for (backup, live) in pairs {
                do {
                    try ops.copy(backup, live)
                } catch {
                    throw .copyFailed(outOfSpace: Self.isOutOfSpace(error))
                }
                restored.append(live)
                FileProtection.copy(from: backup, to: live)
            }
            guard verifyCopy(set.storeURL) else { throw .verifyFailed }
        } catch {
            log.error("Pre-migration restore failed")
            for live in restored {
                do { try ops.remove(live) } catch { log.fault("Restored copy could not be removed") }
            }
            throw error
        }
    }

    /// REC-05 evidence rule: the main file and `-wal` are present on both sides or neither, and
    /// byte-equal. `-shm` is ignored: it holds no data and SQLite rewrites it on every open.
    func isIdentical(_ record: BackupRecord, to set: StoreFileSet) -> Bool {
        let source = folder(record.folderName)
        for suffix in ["", "-wal"] {
            let live = set.url(suffix: suffix)
            let backup = source.appendingPathComponent(live.lastPathComponent)
            let liveExists = ops.exists(live)
            guard liveExists == ops.exists(backup) else { return false }
            if liveExists, !ops.contentsEqual(live, backup) { return false }
        }
        return ops.exists(set.storeURL)
    }

    /// The finished backup folder that already holds the live set; `.incoming-*` and
    /// `.outgoing-*` folders never count.
    private func identicalBackup(to set: StoreFileSet) -> String? {
        let names = (try? ops.listDirectory(root)) ?? [] // No root yet: nothing to reuse.
        return names.sorted().first { name in
            !name.hasPrefix(".")
                && isIdentical(BackupRecord(folderName: name, fromSchema: name, fromDigest: nil), to: set)
        }
    }

    // MARK: - Steps

    private func copyVerified(_ files: [URL], into incoming: URL, protectionFrom liveMain: URL) throws(BackupError) {
        for file in files {
            let target = incoming.appendingPathComponent(file.lastPathComponent)
            do {
                try ops.copy(file, target)
            } catch {
                throw .copyFailed(outOfSpace: Self.isOutOfSpace(error))
            }
            guard let copied = ops.size(target), copied == ops.size(file) else { throw .sizeMismatch }
            FileProtection.copy(from: liveMain, to: target)
        }
        guard verifyCopy(incoming.appendingPathComponent(liveMain.lastPathComponent)) else { throw .verifyFailed }
    }

    /// Renames `incoming` to `name`; an older `name` folder is first moved to `.outgoing-<hex>`
    /// and moved back if the rename fails.
    private func swap(_ incoming: URL, into name: String) throws(BackupError) {
        let target = folder(name)
        var outgoing: URL?
        if ops.exists(target) {
            let aside = folder(".outgoing-\(Self.shortID())")
            do { try ops.move(target, aside) } catch { throw .swapFailed }
            outgoing = aside
        }
        do {
            try ops.move(incoming, target)
        } catch {
            if let outgoing {
                do { try ops.move(outgoing, target) } catch {
                    log.fault("Previous backup could not be moved back from .outgoing")
                }
            }
            throw .swapFailed
        }
    }

    /// Removes every folder except `name`. A failed removal is logged and retried by the next
    /// backup; the new backup is already verified, so it is not an error.
    private func removeOtherFolders(keeping name: String) {
        let names = (try? ops.listDirectory(root)) ?? []
        for other in names where other != name {
            do { try ops.remove(folder(other)) } catch { log.error("Old backup folder removal failed") }
        }
    }

    static func shortID() -> String { String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8)).lowercased() }

    static func isOutOfSpace(_ error: any Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSCocoaErrorDomain, ns.code == NSFileWriteOutOfSpaceError { return true }
        if ns.domain == NSPOSIXErrorDomain, ns.code == Int(ENOSPC) { return true }
        if let underlying = ns.userInfo[NSUnderlyingErrorKey] as? NSError { return isOutOfSpace(underlying) }
        return false
    }
}
