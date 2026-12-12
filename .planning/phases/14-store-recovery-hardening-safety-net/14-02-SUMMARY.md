---
phase: 14-store-recovery-hardening-safety-net
plan: 02
subsystem: database
tags: [swiftdata, sqlite3, store-recovery, backup, retention, free-space, transferable]

requires:
  - phase: 14-store-recovery-hardening-safety-net
    provides: StoreProbe.quickCheck (14-01, used by tests as the copy verifier), StoreOpenFailureTests.storeBytes(of:)
provides:
  - StoreState JSON state file (schema marker, migration journal, failure marker, last backup) with atomic save and fresh/loaded/unreadable load
  - StoreState.pendingReason (D-04, Pattern 5) without hardcoded digests
  - BuildIdentity (CFBundleVersion + executable mtime in ms)
  - StoreFileSet + StoreFileOps file-operation seam
  - PreMigrationBackup (ensureBackup create/verify/swap/reuse, all-or-nothing restore, isIdentical)
  - StoreFileCopyItem / StoreCopyExport (temporary export copies only)
  - RecoveryManifest + RecoveryRetention (pure rule + prune)
  - StoragePreflight max(3S, 50 MB) + StorageCapacityProviding / SystemStorageCapacity
affects: [14-04, 14-05]

actuals:
  tokens: 13764
  tasks: 3
  commits: 4

tech-stack:
  added: []
  patterns:
    - "Every recovery file operation goes through StoreFileOps closures (scriptable failures, 14-05 instrumentation)"
    - "Backup order: .incoming-<hex> copy -> size check -> verifyCopy -> old to .outgoing -> rename -> remove others"
    - "Typed throws (BackupError, StoreStateFile.SaveError) for recovery primitives"

key-files:
  created:
    - drinkpulse/Domain/Persistence/StoreState.swift
    - drinkpulse/Domain/Persistence/StoreStateFile.swift
    - drinkpulse/Domain/Persistence/BuildIdentity.swift
    - drinkpulse/Domain/Persistence/FileProtection.swift
    - drinkpulse/Domain/Persistence/StoreFileSet.swift
    - drinkpulse/Domain/Persistence/PreMigrationBackup.swift
    - drinkpulse/Domain/Persistence/StoreCopyExport.swift
    - drinkpulse/Domain/Persistence/RecoveryManifest.swift
    - drinkpulse/Domain/Persistence/RecoveryRetention.swift
    - drinkpulse/Domain/Persistence/StoragePreflight.swift
    - drinkpulse/Services/StorageCapacityService.swift
    - drinkpulseTests/Domain/Persistence/StoreStateTests.swift
    - drinkpulseTests/Domain/Persistence/PreMigrationBackupTests.swift
    - drinkpulseTests/Domain/Persistence/PreMigrationBackupTests+Failures.swift
    - drinkpulseTests/Domain/Persistence/StoreCopyExportTests.swift
    - drinkpulseTests/Domain/Persistence/RecoveryRetentionTests.swift
    - drinkpulseTests/Domain/Persistence/StoragePreflightTests.swift
    - drinkpulseTests/Services/FakeStorageCapacity.swift
  modified: []

key-decisions:
  - "isIdentical compares main and -wal (presence + bytes) and ignores -shm (SQLite rewrites it on every open, 14-01)"
  - "restore is all-or-nothing: files restored by a failed call are removed again so 14-04's rollback finds free live paths"
  - "A read-only quick_check cannot verify a sidecar-less WAL copy; the production verifyCopy in 14-04 must handle that case"

patterns-established:
  - "FileProtection.copy(from:to:) carries the live protection class to every copy; the exclude-from-backup value is never touched"

requirements-completed: [REC-04, REC-05, REC-06, REC-11, REC-16]

coverage:
  - id: D1
    description: "Atomic StoreState file with fresh/loaded/unreadable load, build identity and every pending reason"
    requirement: REC-06
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreStateTests.swift (16 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Verified single-latest pre-migration backup with scripted failures at every step, all-or-nothing restore, REC-05 identity rule"
    requirement: REC-04
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/PreMigrationBackupTests.swift + PreMigrationBackupTests+Failures.swift (20 tests)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Save a copy to Files hands out temporary copies only, cleaned up in one call"
    requirement: REC-05
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreCopyExportTests.swift (4 tests)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Recovery manifest and retention rule: missing manifest never deletable, 30-day boundary, no manifest written into legacy folders"
    requirement: REC-11
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/RecoveryRetentionTests.swift (9 tests)"
        status: pass
    human_judgment: false
  - id: D5
    description: "Free-space bound max(3S, 50 MB) with saturating multiply and MB round-up"
    requirement: REC-16
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoragePreflightTests.swift (10 tests)"
        status: pass
    human_judgment: false
  - id: D6
    description: "Protection class carried to backup, restore and export copies"
    verification: []
    human_judgment: true
    rationale: "The iOS 27.2 simulator reports no protection class (set .complete, read back nil); verifiable only on device (plan 14-05, research A2)"

duration: 13min
completed: 2026-12-12
status: complete
---

# Phase 14 Plan 02: Disk-side recovery mechanics Summary

**State file with journal and failure marker, verified single-latest pre-migration backup with all-or-nothing restore, export copies, retention rule and the max(3S, 50 MB) free-space bound — all injectable units for the 14-04 coordinator.**

## Performance

- **Duration:** ~13 min (09:44 -> 09:57)
- **Tasks:** 3 of 3, plus one final-review fix pass
- **Files:** 18 created, 0 modified (StoreBootstrap.swift untouched)

## Execution mode: superpowers (experiment)

One-off token-cost comparison with 14-01 (run without skills). Loaded `superpowers:executing-plans` and
`superpowers:test-driven-development`; no subagents, no `gsd-executor`. Workflow used: plan workspace and
ledger (`.superpowers/sdd/14-02-PLAN/progress.md`, deleted at the end), `task-start`-free inline loop,
`task-done` running each task's `<automated>` command (CLI `xcodebuild`) after the Xcode MCP red/green runs,
and a final whole-branch review done as a **self-review** (the owner forbade subagents, so no fresh reviewer;
weaker than an independent review). The review found two Important issues, both fixed in one pass (below).

## Accomplishments

- `StoreState` + `StoreStateFile`: atomic JSON next to the store; missing -> fresh; garbage or newer format -> unreadable (pending-unknown, never destructive); a failed save throws `SaveError` and leaves the old file loadable.
- `BuildIdentity`: CFBundleVersion + executable mtime in whole ms; 1 ms difference is unequal.
- `PreMigrationBackup`: copy into `.incoming-<hex>`, size check, injected `verifyCopy`, old folder to `.outgoing-<hex>`, rename, then remove other folders; each scripted failure leaves the previous backup byte-identical; reuse with zero copies for the same schema + non-nil digest; out-of-space maps to `copyFailed(outOfSpace: true)`.
- `restore` refuses occupied live paths and removes its own copies on any failure; `isIdentical` is the REC-05 rule.
- `StoreFileCopyItem`/`StoreCopyExport`: per-file temp copies in one `StoreCopyExport-<hex>` folder.
- `RecoveryManifest`/`RecoveryRetention`, `StoragePreflight`, `StorageCapacityProviding` + fake.

## Task Commits

1. **Task 1: StoreState, StoreStateFile, BuildIdentity** - `51ab2236` (feat)
2. **Task 2: StoreFileSet, PreMigrationBackup, StoreCopyExport** - `ff16a645` (feat)
3. **Task 3: RecoveryManifest, RecoveryRetention, StoragePreflight, StorageCapacityService** - `98bf9bb6` (feat)
4. **Final review fix: all-or-nothing restore, export protection class** - `d71e079c` (fix)

## TDD evidence (red -> green)

All runs via Xcode MCP `RunSomeTests` on iPhone 18 Pro (iOS 27.2 simulator, active destination confirmed).

- **Task 1 RED:** build failed, 39 errors in StoreStateTests.swift, e.g. `Cannot find 'BuildIdentity' in scope`, `Cannot find type 'StoreState' in scope`. **GREEN:** 16/16 passed. `<automated>` (CLI): `** TEST SUCCEEDED **`.
- **Task 2 RED:** after fixing a test-only parse error (`set` read as a setter keyword), build failed with `Cannot find 'StoreCopyExport' in scope` (and the other new types). **First GREEN attempt:** 21/23 — `backup_withoutAnySidecar...` and `isIdentical_liveHasWalBackupLacks...` caught `.verifyFailed` (finding below); those two tests were changed to a recording/accepting verifier. **GREEN:** 23/23. `<automated>`: `** TEST SUCCEEDED **`.
- **Task 3 RED:** build-for-testing failed: `FakeStorageCapacity.swift:5 Cannot find type 'StorageCapacityProviding' in scope`. **GREEN:** 19/19. `<automated>`: `** TEST SUCCEEDED **`. Note: `totalBytes_missingShm_countsMainPlusWal` targets `StoreFileSet.totalBytes` built in Task 2, so it was never seen red.
- **Final fix RED:** `restoreCopyFailsMidway_removesEveryRestoredFile` failed (`Expectation failed: env.set.allURLs.allSatisfy { !Self.exists($0) }`). **GREEN:** all five suites 59/59.

## Apple API sources (AGENTS.md)

- `FileRepresentation.init(exportedContentType:shouldAllowToOpenInPlace:exporting:)` and `SentTransferredFile` (CoreTransferable; Xcode DocumentationSearch 2026-12-12). The docs advise a content type closer than `.data`; no system UTType names a SQLite store, so `.data` + `suggestedFileName` (plan's choice) stays.
- `URLResourceValues.volumeAvailableCapacityForImportantUsage: Int64?` and the article "Checking Volume Storage Capacity" (Foundation; DocumentationSearch 2026-12-12).
- `Data.write(to:options: .atomic)`, `FileAttributeKey.protectionKey`, `FileManager.copyItem/moveItem/contentsEqual(atPath:andPath:)` — as cited in the plan and research (A2).

## Decisions Made

- `isIdentical` ignores `-shm` (see key-decisions); otherwise 14-04 would always see "different" after its probes.
- Added `FileProtection.swift` (not in the plan's file list): one protection-class helper shared by state file, backup, restore and export.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] restore was not all-or-nothing** — found in the final self-review. A copy failure on the second file left the first restored file at its live path, which would block 14-04's rollback move. Fix: remove every file restored by the failed call. Test `restoreCopyFailsMidway_removesEveryRestoredFile` RED -> GREEN. Commit `d71e079c`.

**2. [Rule 2 - Missing] export copy did not take the live protection class** (plan truth D-15/A2). Fixed with `FileProtection.copy`. No red test possible: the simulator reports no protection class (set `.complete`, read back nil); a device check belongs to 14-05.

**3. [Rule 3 - Test] two backup tests used the read-only quick_check on sidecar-less copies** and could not pass; they now use a recording/accepting verifier (finding below).

**Total deviations:** 3. **Impact on plan:** none on scope.

## Issues Encountered

- **Finding for 14-04:** `StoreProbe.quickCheck` (read-only open) on a backup copy of a WAL store without `-wal`/`-shm` returns not-ok, so the backup throws `verifyFailed`. A cleanly closed store has no sidecars, so the production `verifyCopy` must handle this case (for example open the copy read-write: it is our own copy, never the live file).
- Xcode MCP `GetBuildLog` without a glob repeats one error across every compile task; filter by file glob.

## Deferred minors

- `StoreStateFile` and `RecoveryManifest` use `FileManager` directly, not `StoreFileOps`; 14-05's disk instrumentation may want them behind the seam.

## Self-Check: PASSED

- All 18 files in key-files.created exist; StoreBootstrap.swift unchanged.
- Commits 51ab2236, ff16a645, 98bf9bb6, d71e079c in `git log`.
- Acceptance greps: Task 1 (1, 2, 2, 0), Task 2 (1, 1, isExcludedFromBackup gate exit 1 = pass, 4), Task 3 (1, 1, 3, 0 files over 300 lines).
- Build for testing: succeeded, 0 warnings (GetBuildLog, severity warning: 0 entries).
- Privacy: logs carry constant strings only (no path, size, date or error description); no network, no print, no `try!`; every `try?` has a reason comment.

## User Setup Required

None.

## Next Phase Readiness

- 14-04 composes: `StoreStateFile` (journal before open, Pitfall 6), `StoreState.pendingReason` with `MigrationPlan.schemas.last`, `PreMigrationBackup(root: defaultRoot(), ops: .live, verifyCopy: <must handle sidecar-less copies>)`, `isIdentical` for the REC-05 evidence rule, `RecoveryRetention.prune` after a successful open, `StoragePreflight.check(storeBytes: set.totalBytes(using:), available: SystemStorageCapacity()...)`.
- 14-05: device checks for A1 (executable mtime on reinstall), A2 (protection class), A3 (per-file export into Files).

---
*Phase: 14-store-recovery-hardening-safety-net*
*Completed: 2026-12-12*
