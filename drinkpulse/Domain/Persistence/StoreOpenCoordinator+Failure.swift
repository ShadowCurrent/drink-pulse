import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// A failed open with an active journal (REC-05 evidence rule, plan 14-04). The decision comes
/// from the files, never from the thrown error alone (Pitfall 2): a live set byte-identical to
/// the verified backup is never moved; a changed set is rolled back with evidence kept.
extension StoreOpenCoordinator {

    func journalFailure(_ error: any Error, journal: MigrationJournal, state: StoreState) -> StartupError {
        guard env.isProtectedDataAvailable() else {
            log.error("Journal-active open failed while locked — journal kept")
            return failure(.locked, StartupDiagnostics(openError: OpenErrorKind(error)), state: state)
        }
        var cleared = state
        cleared.journal = nil

        // Completed-migration guard: the store already carries the current schema (the success
        // save failed last launch), so this failure is not a failed migration. Not with a custom
        // last stage: its didMigrate runs after the metadata names the new schema (plan 14-05).
        if !env.lastStageIsCustom,
           let live = env.readDigest(env.storeURL), let current = env.currentSchemaDigest(), live == current {
            log.error("Journal-active open failed on a migrated store — journal cleared, no rollback")
            // The marker names the current schema, so the next launch does not back up the
            // migrated store over the pre-migration backup (D-18, final review I1).
            cleared.schemaMarker = SchemaMarker(appSchema: env.currentAppSchema, fileDigest: live)
            saveLoggingFailure(cleared)
            return classify(error, state: cleared)
        }
        guard !env.rollbackGate.didRollBack else {
            // Pitfall 3: at most one restructuring per process; the next process decides.
            log.error("Journal-active open failed after a rollback in this process — no file action")
            return classify(error, state: state)
        }
        let record = BackupRecord(
            folderName: journal.backupFolderName, fromSchema: journal.fromSchema, fromDigest: journal.fromDigest
        )
        let backupMain = env.backup.folder(record.folderName).appendingPathComponent(env.storeURL.lastPathComponent)
        guard env.ops.exists(backupMain) else {
            log.fault("Journal names a missing backup — no rollback")
            saveLoggingFailure(cleared)
            return classify(error, state: cleared)
        }

        let kind = OpenErrorKind(error)
        if env.backup.isIdentical(record, to: env.fileSet) {
            switch kind {
            case .unknownDataStoreSchema, .backwardMigration:
                // A store from a newer app: never moved, no marker (REC-01, REC-02).
                saveLoggingFailure(cleared)
                return classify(error, state: cleared)
            case .loadIssueModelContainer, .unknownSchema, .other:
                var next = cleared
                next.failure = StoreRollback(env: env).marker(evidenceFolderName: nil, previous: state.failure, record: record)
                saveLoggingFailure(next)
                return markerFailure(next, openError: kind)
            }
        }

        var next = state
        do {
            // The restore waits for the next process: the failed container may still hold SQLite
            // handles that delete the live `-wal` by name when they close (final review I2).
            try StoreRollback(env: env).run(journal: journal, state: &next, restoreNow: false)
        } catch .accessMissing {
            return accessMissing(state: next)
        } catch .stateSaveFailed {
            let locked = !env.isProtectedDataAvailable()
            return failure(locked ? .locked : .unknown, StartupDiagnostics(openError: kind), state: next)
        } catch {
            log.error("Rollback incomplete — \(String(describing: error), privacy: .public)")
        }
        return markerFailure(next, openError: kind)
    }

    /// Launch with a leftover `rollingBack` journal: finish the rollback, then report.
    func resumeRollback(journal: MigrationJournal, state: StoreState) -> StartupError {
        var next = state
        if env.rollbackGate.didRollBack {
            log.error("Rollback pending but already run in this process — no file action")
        } else {
            do {
                try StoreRollback(env: env).run(journal: journal, state: &next, restoreNow: true)
            } catch .accessMissing {
                return accessMissing(state: next)
            } catch .stateSaveFailed {
                let locked = !env.isProtectedDataAvailable()
                return failure(locked ? .locked : .unknown, state: next)
            } catch {
                log.error("Resumed rollback incomplete — \(String(describing: error), privacy: .public)")
            }
        }
        return markerFailure(next, openError: nil)
    }

    /// `lowSpace` for an `outOfSpace` marker, otherwise a blocked `migrationFailed`.
    func markerFailure(_ state: StoreState, openError: OpenErrorKind?) -> StartupError {
        var diagnostics = StartupDiagnostics(openError: openError)
        if let available = availableBytes() {
            diagnostics.spaceVsBound = StartupDiagnostics.SpaceVsBound(
                available: available,
                required: StoragePreflight.requiredBytes(storeBytes: env.fileSet.totalBytes(using: env.ops))
            )
        }
        if state.failure?.kind == .outOfSpace {
            return failure(.lowSpace(neededMB: neededMB()), diagnostics, state: state)
        }
        return failure(.cannotOpenWithThisVersion(.migrationFailed), diagnostics, state: state)
    }

    private func saveLoggingFailure(_ state: StoreState) {
        do { try save(state) } catch { log.error("Store state save failed — journal kept for the next launch") }
    }
}
