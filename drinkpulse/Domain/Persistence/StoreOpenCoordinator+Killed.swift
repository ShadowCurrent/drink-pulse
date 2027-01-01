import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// A process killed inside a migration (ADR 0021). Its `opening` journal is still there, and the
/// store may lie between two schemas: SwiftData names the new schema before `didMigrate` runs and
/// never runs that step again. The backup is restored and the whole migration starts over.
extension StoreOpenCoordinator {

    /// True when the store carries neither the schema it started from nor the current one, so no
    /// open ever succeeded on it and it holds nothing that the backup lacks. A digest that cannot
    /// be read, or a journal of another build with another current schema, proves nothing: the
    /// store could hold newer drinks, so it stays. With a container of this process around, its
    /// open handles could damage the restored files.
    func wasKilledDuringMigration(_ journal: MigrationJournal) -> Bool {
        guard journal.phase == .opening, journal.build == env.build, !env.rollbackGate.didAttemptOpen,
              let live = env.readDigest(env.storeURL), live != journal.fromDigest,
              let current = env.currentSchemaDigest(), live != current
        else { return false }
        let backupMain = env.backup.folder(journal.backupFolderName).appendingPathComponent(env.storeURL.lastPathComponent)
        guard env.ops.exists(backupMain) else {
            log.fault("Half-migrated store without a backup — opened as it is")
            return false
        }
        return true
    }

    /// Runs or resumes the restore. The returned state has no journal, so the launch goes on with
    /// a new pending migration.
    func restoreAfterKill(_ journal: MigrationJournal, state: StoreState) throws(StartupError) -> StoreState {
        log.error("Migration was cut off by the end of the process — restoring the backup")
        var next = state
        var marked = journal
        marked.processWasKilled = true
        next.journal = marked
        do {
            try StoreRollback(env: env).run(journal: marked, state: &next, restoreNow: true)
        } catch .accessMissing {
            throw accessMissing(state: state)
        } catch .stateSaveFailed {
            let locked = !env.isProtectedDataAvailable()
            throw failure(locked ? .locked : .unknown, state: next)
        } catch {
            log.error("Restore after a killed process incomplete — \(String(describing: error), privacy: .public)")
            throw markerFailure(next, openError: nil)
        }
        return next
    }
}
