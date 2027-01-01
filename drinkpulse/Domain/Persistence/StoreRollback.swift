import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The resumable failed-migration rollback (REC-05, REC-06, research Pattern 3, Pitfall 1):
/// journal `rollingBack` -> remove older evidence -> move the live set into the evidence folder
/// -> manifest -> restore the backup and verify -> failure marker with the journal cleared. Each
/// step is skipped when the files show it already happened, so a launch after a kill at any
/// point finishes the rollback exactly once.
struct StoreRollback {
    let env: StoreOpenEnvironment

    enum RollbackError: Error, Equatable {
        /// A widget could read the files at the same time; nothing was changed.
        case accessMissing
        /// The state file could not be written; no file was moved after the failed write.
        case stateSaveFailed
        /// The live set could not be moved into the evidence folder; it stays at the live paths.
        case moveFailed
        /// The backup could not be restored; the failed files are back at the live paths, the
        /// journal stays `rollingBack` so the next process retries, and the marker is recorded.
        case restoreFailed
    }

    /// Runs or resumes the rollback named by `journal`. With `restoreNow` false (the process whose
    /// open just failed) it stops after the evidence move: the marker is saved and the journal
    /// stays `rollingBack`, so the next process restores before any container exists. With
    /// `restoreNow` true, on success `state` holds the marker and no journal, saved in one write.
    func run(journal: MigrationJournal, state: inout StoreState, restoreNow: Bool) throws(RollbackError) {
        guard env.holdsExclusiveAccess else { throw .accessMissing }
        let afterKill = journal.processWasKilled == true
        // After a kill no container of this process exists yet, so the migration that follows may
        // still be rolled back if it fails.
        if !afterKill { env.rollbackGate.didRollBack = true }
        let name: String
        if case .rollingBack(let existing) = journal.phase {
            name = existing
        } else {
            name = Self.evidenceFolderName(now: env.now())
            var next = state
            next.journal?.phase = .rollingBack(evidenceFolderName: name)
            try saveOrThrow(next)
            state = next
        }
        let record = BackupRecord(
            folderName: journal.backupFolderName, fromSchema: journal.fromSchema, fromDigest: journal.fromDigest
        )
        let evidence = env.recoveryRoot.appendingPathComponent(name, isDirectory: true)
        removeOlderEvidence(keeping: name)

        var restored = false
        if env.ops.exists(evidence.appendingPathComponent(env.storeURL.lastPathComponent)) {
            restored = resumeAfterMove(into: evidence, record: record)
        } else {
            do {
                try StoreBootstrap.recoverStore(
                    at: env.storeURL, recoveryRoot: env.recoveryRoot, folderName: name, moveItem: env.ops.move
                )
            } catch {
                log.error("Rollback evidence move failed")
                throw .moveFailed
            }
        }
        writeManifestIfMissing(in: evidence)

        var next = state
        guard restoreNow || restored else {
            next.failure = marker(evidenceFolderName: name, previous: state.failure, record: record)
            save(next) // The journal on disk already says rollingBack; a failed save loses nothing.
            state = next
            log.error("Rollback moved the failed set — restore deferred to the next launch")
            return
        }
        if !restored {
            do {
                try env.backup.restore(record, to: env.fileSet)
            } catch {
                log.error("Rollback restore failed — \(String(describing: error), privacy: .public)")
                moveBack(from: evidence)
                next.failure = marker(evidenceFolderName: name, previous: state.failure, record: record)
                save(next) // Marker recorded, journal kept: the next process retries the restore.
                state = next
                throw .restoreFailed
            }
        }
        if !afterKill {
            next.failure = marker(evidenceFolderName: name, previous: state.failure, record: record)
        } else if state.failure?.kind == .migrationFailed {
            next.failure = nil // Left by an earlier restore that failed; it must not block this build.
        }
        next.journal = nil
        try saveOrThrow(next)
        state = next
        log.error("Rollback finished — marker: \(next.failure?.kind.rawValue ?? "none", privacy: .public)")
    }

    /// The evidence folder already holds the failed main file. Moves any failed sidecar still at
    /// a live path into it; then reports whether the live set is already the restored backup.
    /// A partial restore is removed (the backup still holds every file) so it can run again.
    private func resumeAfterMove(into evidence: URL, record: BackupRecord) -> Bool {
        let set = env.fileSet
        if !env.ops.exists(env.storeURL) {
            for url in set.allURLs where env.ops.exists(url) {
                let target = evidence.appendingPathComponent(url.lastPathComponent)
                guard !env.ops.exists(target) else { continue }
                do { try env.ops.move(url, target) } catch { log.error("Rollback sidecar move failed") }
            }
            return false
        }
        if env.backup.isIdentical(record, to: set) { return true }
        for url in set.allURLs where env.ops.exists(url) {
            do { try env.ops.remove(url) } catch { log.error("Partial restore removal failed") }
        }
        return false
    }

    /// Puts the failed files back at the live paths after a failed restore. The restore removed
    /// its own copies, so the live paths are free.
    private func moveBack(from evidence: URL) {
        for url in env.fileSet.allURLs {
            let source = evidence.appendingPathComponent(url.lastPathComponent)
            guard env.ops.exists(source), !env.ops.exists(url) else { continue }
            do { try env.ops.move(source, url) } catch { log.fault("Failed store file could not be moved back") }
        }
    }

    /// Only-latest evidence (D-16): removes other folders whose manifest says `evidence`. A
    /// folder without a readable manifest reads as a snapshot and is never touched (REC-11).
    private func removeOlderEvidence(keeping name: String) {
        guard let names = try? env.ops.listDirectory(env.recoveryRoot) else { return } // No root yet.
        for other in names where other != name {
            let folder = env.recoveryRoot.appendingPathComponent(other, isDirectory: true)
            guard RecoveryManifest.read(in: folder).kind == .evidence else { continue }
            do { try env.ops.remove(folder) } catch { log.error("Older evidence removal failed") }
        }
    }

    private func writeManifestIfMissing(in evidence: URL) {
        guard !env.ops.exists(evidence.appendingPathComponent(RecoveryManifest.fileName)) else { return }
        do {
            try RecoveryManifest(kind: .evidence, createdBuild: env.build).write(to: evidence)
        } catch {
            // Not fatal: without a manifest the folder reads as a snapshot and is kept (REC-11).
            log.error("Evidence manifest write failed")
        }
    }

    /// D-07: `outOfSpace` when free space is below the D-05 bound for the restored store (S
    /// measured on the backup, which the restore copies), else `migrationFailed`. A retry count
    /// already used on this build is kept.
    func marker(evidenceFolderName: String?, previous: FailureMarker?, record: BackupRecord) -> FailureMarker {
        let backupMain = env.backup.folder(record.folderName).appendingPathComponent(env.storeURL.lastPathComponent)
        let storeBytes = StoreFileSet(storeURL: backupMain).totalBytes(using: env.ops)
        let available = env.capacity.availableForImportantUsage(at: env.storeURL.deletingLastPathComponent())
        let low = available.map { $0 < StoragePreflight.requiredBytes(storeBytes: storeBytes) } ?? false
        let retries = previous?.build == env.build ? previous?.outOfSpaceRetriesUsed ?? 0 : 0
        return FailureMarker(
            kind: low ? .outOfSpace : .migrationFailed, build: env.build,
            evidenceFolderName: evidenceFolderName, outOfSpaceRetriesUsed: retries
        )
    }

    static func evidenceFolderName(now: Date) -> String {
        let timestamp = ISO8601DateFormatter().string(from: now).replacingOccurrences(of: ":", with: "-")
        return "\(timestamp)-evidence-\(PreMigrationBackup.shortID())"
    }

    private func saveOrThrow(_ state: StoreState) throws(RollbackError) {
        do {
            try StoreOpenCoordinator(env: env).save(state)
        } catch {
            log.error("Rollback state save failed")
            throw .stateSaveFailed
        }
    }

    private func save(_ state: StoreState) {
        do { try StoreOpenCoordinator(env: env).save(state) } catch { log.error("Rollback state save failed") }
    }
}
