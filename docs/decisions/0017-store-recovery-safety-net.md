# 0017 — Store recovery safety net: diagnose, back up, roll back, never set aside

**Status**: Accepted  
**Date**: 2026-12-13

## Context

Before Phase 14, `StoreBootstrap` opened the store and, on any `ModelContainer` error, moved all
three store files into `RecoveredStores/`, opened a fresh empty store and kept at most three
recovery folders. The owner lost real data this way: an in-place schema amendment made the store
unopenable, the app set it aside silently, and the count-based trim could delete it later.

Phase 12 measured the error shapes on the iOS 27.2 simulator: every failed open, and every failed
custom migration stage (plan 14-05), throws `SwiftDataError` with domain `SwiftData.SwiftDataError`,
code 1, an empty `userInfo` and no underlying error. Only `unknownDataStoreSchema` and
`backwardMigration` can be told apart by the error value, so the error alone cannot say whether a
store is corrupt, locked, from a newer app or half-migrated.

## Decision

This ADR supersedes the automatic move-aside that `StoreBootstrap` performed before Phase 14.

1. **Diagnose-only opens.** A failed open without a migration journal is classified from
   read-only SQLite probes (`StoreProbe`, `StoreDiagnosis`) and protected-data readings taken
   before and after the probes. No store file is moved, renamed or deleted.
2. **No set-aside action at all (D-14).** Not automatic, and not after a user confirmation either.
   A proven-corrupt store gets a blocking screen that explains the damage and lets the user save a
   copy to Files. REC-01 is amended accordingly.
3. **Backup, journal, rollback for migrations.** Before a pending migration: free-space preflight
   max(4.5 x store size, 50 MB), a verified single-latest backup in `PreMigrationBackups/`, then a
   journal in the state file, then the open. A failed migration that changed the live store is
   rolled back: the failed files move into an `evidence` folder, the backup is restored in the
   next process, a `migrationFailed` marker blocks the same build, and a new build retries. A
   failed migration that left the store byte-identical gets the marker only.
4. **Completed-migration guard with a custom-stage exception.** A store already at the current
   schema digest is not rolled back after a failed open, unless the plan's last stage is
   `.custom`: on iOS 27.2 its `didMigrate` runs after the metadata names the new schema (measured
   in plan 14-05).
5. **Retention.** Folders carry a manifest (`evidence` or `snapshot`). Only the latest evidence is
   kept, deleted after the first successful open on another build. A `snapshot` is never deleted
   before the user handled it (REC-11); handling starts a 30-day expiry (Phase 15). No count-based
   trim.
6. **Disk bound (REC-16, amended 2026-12-13).** Peak extra disk use during migration and repeated
   retries stays within 4.5 x the store size, persistent extra use within 3 x. The original
   3 x / 2 x figures did not hold: an evidence folder holds the migrated store with its `-wal`
   (measured about 1.6 x the store size) and the previous evidence stays on disk while the next
   build retries (measured peak about 4.3 x). The owner chose to raise the bounds, and the
   preflight with them, over deleting evidence before a retry. The measurement counts files
   under the store directory only, sampled every 2 ms and after every file operation: files
   SQLite or SwiftData write elsewhere (the container `tmp/`, SQLite temp files) and growth that
   appears and disappears between two samples are not counted. The measured peak sits about
   0.2 x the store size below the bound.
7. **Platform APIs behind `Services/` protocols** (ADR-0008 pattern, owner-accepted 2026-12-11 and
   2026-12-12; no new UIKit view):
   - `ProtectedDataService`: `UIApplication.isProtectedDataAvailable` and
     `UIApplication.ProtectedDataDidBecomeAvailableMessage` (iOS 26+) through
     `NotificationCenter.addObserver(of:for:using:)` with `.protectedDataDidBecomeAvailable`
     (Xcode DocumentationSearch 2026-12-11/12). Locked is detected with this flag, never from an
     error code.
   - `StorageCapacityService`: `URLResourceValues.volumeAvailableCapacityForImportantUsage`
     (Foundation, article "Checking Volume Storage Capacity", DocumentationSearch 2026-12-12).
   - `PasteboardService`: `UIPasteboard.general.string` for Copy address in the mail fallback
     (owner decision option a in plan 14-03, DocumentationSearch 2026-12-12).
   - Migration stages: `MigrationStage.custom(fromVersion:toVersion:willMigrate:didMigrate:)`
     (SwiftData, DocumentationSearch 2026-12-13); the order relative to the metadata commit is not
     documented and is pinned by a test.
8. **Functional-only blocking screen.** `StartupErrorView` is a pure renderer of
   `StartupErrorScreenModel`; its visual design is deferred by the owner.

## Consequences

### Positive
- No store is ever set aside or trimmed without the user; the owner's existing snapshot survives.
- Every migration is restorable, and a killed process resumes the rollback from the journal.
- Each failure class has a documented retry policy (`docs/architecture.md`).

### Negative / trade-offs
- A corrupt store blocks the app until the user acts; there is no "start fresh" escape hatch.
- After a failed migration the live store is absent until the next launch restores it (the
  screen is the same blocked `migrationFailed`).
- A migration needs 4.5 x the store size free, and retries can use up to that much at peak.
- Treating a custom last stage as never completed can roll back a completed migration whose
  success save failed and whose next open failed for another reason (data-safe; a new build
  retries).

### Alternatives considered
- **Set aside after the user confirms** (the earlier REC-01 text) — rejected (D-14): it is a "use
  the app now" escape hatch, and Phase 15 restore cannot open a corrupt SQLite file anyway.
- **Count-based trim of recovery folders** — rejected (REC-11): it deleted data-bearing snapshots.
- **One backup per source schema version** — replaced by the stricter single latest copy (D-18).
- **Delete the previous evidence before a retry** to keep the 3 x bound — rejected by the owner on
  2026-12-13 in favour of raising the bound; the evidence of the previous failure is kept until
  the next one replaces it.
