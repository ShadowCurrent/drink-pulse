import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Block checks, pending detection, free-space preflight, backup and journal write. No branch
/// here moves or deletes a store file.
extension StoreOpenCoordinator {

    /// An unreadable state file may name an unfinished rollback. With no live store and a backup or
    /// recovered folder on disk, an open would show an empty app although the data still exists.
    /// A folder that cannot be listed counts as holding copies.
    func losesTrackOfCopies(_ load: StoreStateFile.LoadResult) -> Bool {
        guard load == .unreadable, !env.ops.exists(env.storeURL) else { return false }
        return [env.backup.root, env.recoveryRoot].contains { root in
            guard env.ops.exists(root) else { return false }
            do {
                return try !env.ops.listDirectory(root).isEmpty
            } catch {
                log.error("Recovery folder could not be listed")
                return true
            }
        }
    }

    /// D-07/D-08: `migrationFailed` blocks the same build without any file action; `outOfSpace`
    /// allows one retry per build. Returns true when this launch uses that retry; it is recorded
    /// only once the preflight passed, still before the open (final review I3).
    func checkBlocks(_ state: StoreState) throws(StartupError) -> Bool {
        guard let marker = state.failure else { return false }
        let sameBuild = marker.build == env.build
        switch marker.kind {
        case .migrationFailed:
            guard sameBuild else { return false } // A new build retries with the existing backup.
            log.error("Store open blocked — migration failed on this build")
            throw failure(.cannotOpenWithThisVersion(.migrationFailed), state: state)
        case .outOfSpace:
            if sameBuild, marker.outOfSpaceRetriesUsed >= 1 {
                log.error("Store open blocked — out-of-space retry used on this build")
                throw failure(.lowSpace(neededMB: neededMB()), state: state)
            }
            return true
        }
    }

    /// Counts the out-of-space retry for this build (in memory; the caller saves it).
    func recordRetry(_ state: inout StoreState) {
        guard let marker = state.failure else { return }
        state.failure?.outOfSpaceRetriesUsed = marker.build == env.build ? marker.outOfSpaceRetriesUsed + 1 : 1
        state.failure?.build = env.build
    }

    /// D-04, REC-04: a pending migration on an existing store is preceded by the preflight, a
    /// verified backup and the journal. Without a store, or with nothing pending, nothing happens.
    /// Returns whether the out-of-space retry was recorded with the journal.
    func prepareMigration(
        load: StoreStateFile.LoadResult, state: inout StoreState, recordingRetry: Bool
    ) throws(StartupError) -> Bool {
        guard env.ops.exists(env.storeURL) else { return false }
        let digest = env.readDigest(env.storeURL)
        guard let reason = StoreState.pendingReason(
            load: load, storeExists: true, currentAppSchema: env.currentAppSchema, fileDigest: digest
        ) else { return false }
        log.info("Store migration pending — reason: \(String(describing: reason), privacy: .public)")
        try requireExclusiveAccess(state: state)

        let set = env.fileSet
        let storeBytes = set.totalBytes(using: env.ops)
        let available = availableBytes()
        if case .insufficient(let neededMB) = StoragePreflight.check(storeBytes: storeBytes, available: available) {
            var diagnostics = StartupDiagnostics.empty
            diagnostics.schemaComparison = StartupDiagnostics.SchemaComparison(pendingReason: reason)
            if let available {
                diagnostics.spaceVsBound = StartupDiagnostics.SpaceVsBound(
                    available: available, required: StoragePreflight.requiredBytes(storeBytes: storeBytes)
                )
            }
            log.error("Store migration preflight failed — low space")
            throw failure(.lowSpace(neededMB: neededMB), diagnostics, state: state)
        }

        let record: BackupRecord
        do {
            record = try env.backup.ensureBackup(
                of: set, fromSchema: state.schemaMarker?.appSchema ?? "unknown",
                fromDigest: digest, existing: state.lastBackup, keepingOlder: load == .unreadable
            )
        } catch {
            throw backupFailed(error, reason: reason, state: state)
        }
        var next = state
        if recordingRetry { recordRetry(&next) }
        next.lastBackup = record
        next.journal = MigrationJournal(
            phase: .opening, fromSchema: record.fromSchema, fromDigest: digest,
            build: env.build, backupFolderName: record.folderName
        )
        try saveOrStop(next)
        state = next
        return recordingRetry
    }

    /// Out of space -> `lowSpace`; a copy that fails verification -> the 14-01 classification of
    /// the live store (corruption evidence -> `corruptFile`); anything else -> `locked` when
    /// protected data is now unavailable, otherwise `unknown`. The store is
    /// not opened (REC-04).
    private func backupFailed(_ error: BackupError, reason: StoreState.PendingReason, state: StoreState) -> StartupError {
        var diagnostics = StartupDiagnostics.empty
        diagnostics.schemaComparison = StartupDiagnostics.SchemaComparison(pendingReason: reason)
        log.error("Pre-migration backup failed — \(String(describing: error), privacy: .public)")
        switch error {
        case .copyFailed(outOfSpace: true):
            return failure(.lowSpace(neededMB: neededMB()), diagnostics, state: state)
        case .verifyFailed:
            // The live store is probed with the same protected-data guard as a failed open, so a
            // locked device is never read as corruption (Pitfall 5).
            return classify(kind: .other, state: state)
        default:
            // A copy or verify step that fails because the device locked mid-copy is reported as
            // locked (retried on unlock), as the journal save does (owner decision 2026-12-13).
            let locked = !env.isProtectedDataAvailable()
            return failure(locked ? .locked : .unknown, diagnostics, state: state)
        }
    }

    /// The preflight shortfall in MB; when space now suffices, the whole bound in MB (the
    /// screen still needs a figure for a blocked out-of-space retry).
    func neededMB() -> Int {
        let storeBytes = env.fileSet.totalBytes(using: env.ops)
        if case .insufficient(let neededMB) = StoragePreflight.check(storeBytes: storeBytes, available: availableBytes()) {
            return neededMB
        }
        let required = StoragePreflight.requiredBytes(storeBytes: storeBytes)
        return Int((required + StoragePreflight.bytesPerMB - 1) / StoragePreflight.bytesPerMB)
    }
}

// MARK: - Diagnostics helpers

extension StartupDiagnostics.FreeSpaceBucket {
    /// Decimal MB boundaries: below 50 MB, 50-500 MB inclusive, above 500 MB.
    nonisolated init(availableBytes: Int64) {
        if availableBytes < 50_000_000 {
            self = .below50MB
        } else if availableBytes <= 500_000_000 {
            self = .from50To500MB
        } else {
            self = .above500MB
        }
    }
}

extension StartupDiagnostics.SpaceVsBound {
    nonisolated init(available: Int64, required: Int64) {
        self = available < required ? .belowBound : .atOrAboveBound
    }
}

extension StartupDiagnostics.MarkerSummary {
    nonisolated init(failure: FailureMarker, currentBuild: BuildIdentity) {
        let kind: Kind = switch failure.kind {
        case .migrationFailed: .migrationFailed
        case .outOfSpace: .outOfSpace
        }
        self.init(kind: kind, sameBuild: failure.build == currentBuild)
    }
}

extension StartupDiagnostics.SchemaComparison {
    /// Nil when the reason says nothing about the store's version (no marker, unreadable state).
    nonisolated init?(pendingReason: StoreState.PendingReason) {
        switch pendingReason {
        case .metadataUnreadable: self = .unreadable
        case .schemaChanged, .digestChanged: self = .knownToApp
        case .noMarker, .stateUnreadable: return nil
        }
    }
}
