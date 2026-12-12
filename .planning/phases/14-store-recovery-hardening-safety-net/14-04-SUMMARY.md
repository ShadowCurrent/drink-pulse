---
phase: 14-store-recovery-hardening-safety-net
plan: 04
subsystem: persistence
tags: [swiftdata, sqlite, store-recovery, backup, journal, rollback, migration-safety]

requires:
  - phase: 14-store-recovery-hardening-safety-net
    provides: StoreProbe/StoreDiagnosis/StartupError (14-01); StoreState/StoreStateFile, PreMigrationBackup, StoragePreflight, RecoveryManifest/RecoveryRetention, BuildIdentity (14-02); ContainerLoader calling makeContainer (14-03)
provides:
  - StoreOpenCoordinator (+Preflight, +Failure): the store-open pipeline, throws only StartupError
  - StoreOpenEnvironment (+ production factory) and RollbackGate
  - StoreRollback: resumable failed-migration rollback with evidence folder and failure marker
  - QuiescentStoreReader: read-only digest / quick_check that also reads sidecar-less stores
  - CurrentSchemaDigest: current-schema digest from a throwaway scratch store
  - StoreBootstrap.makeContainer(schema:configuration:protectedData:backupRoot:recoveryRoot:) routed through the coordinator
affects: [14-05]

actuals:
  tokens: unknown
  tasks: 3
  commits: 4

tech-stack:
  added: []
  patterns:
    - "Every file action of the safety net goes through injected seams (StoreFileOps, capacity, protected data, open, state write, rollback gate)"
    - "Kill simulation rebuilds each kill point on disk, never a throwing seam (in-process cleanup would run)"
    - "Store tests open through StoreBootstrap.makeTestContainer with per-store roots at <store>.roots/"

key-files:
  created:
    - drinkpulse/Domain/Persistence/StoreOpenEnvironment.swift
    - drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift
    - drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift
    - drinkpulse/Domain/Persistence/StoreOpenCoordinator+Failure.swift
    - drinkpulse/Domain/Persistence/StoreRollback.swift
    - drinkpulse/Domain/Persistence/QuiescentStoreReader.swift
    - drinkpulse/Domain/Persistence/CurrentSchemaDigest.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenHarness.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorTests.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorTests+Blocks.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorFailureTests.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorFailureTests+Resume.swift
    - drinkpulseTests/Domain/Persistence/QuiescentStoreReaderTests.swift
    - drinkpulseTests/Domain/Persistence/CurrentSchemaDigestTests.swift
    - drinkpulseTests/Domain/Persistence/StoreBootstrap+TestRoots.swift
    - drinkpulseTests/Features/Shell/ContainerLoaderTests+ScreenEvents.swift
  modified:
    - drinkpulse/Domain/Persistence/StoreBootstrap.swift
    - drinkpulse/Domain/Persistence/StoreMetadataReader.swift
    - drinkpulse/Domain/Persistence/StoreProbe.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenFailureTests.swift
    - drinkpulseTests/Domain/Persistence/StoreDiagnosisTests.swift
    - drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift
    - drinkpulseTests/Domain/Persistence/MigrationChainV2V3Tests.swift
    - drinkpulseTests/Domain/Persistence/MigrationTests.swift
    - drinkpulseTests/Features/Shell/ContainerLoaderTests.swift
    - docs/architecture.md

key-decisions:
  - "Pending digest and backup verification use QuiescentStoreReader: SQLite URI immutable=1 only when the -wal is absent or empty, so cleanly closed (sidecar-less) stores are readable read-only (14-02 finding)"
  - "Completed-migration guard compares the live digest with CurrentSchemaDigest (scratch store, cloudKitDatabase .none) and writes the current schema marker, never rolls back"
  - "The rollback restore runs in the next process: the process whose open failed only moves the failed set into evidence and saves the marker with a rollingBack journal (final review I2: a lingering handle could delete the restored -wal by name)"
  - "A successful open clears any failure marker; the out-of-space retry is recorded only after the preflight passes"
  - "A restore failure keeps the rollingBack journal so a new build never pending-checks the half-migrated set and replaces the backup"

patterns-established:
  - "StoreOpenHarness: one temp directory per test with private roots, scripted protected data, capacity, open behaviour and state writes"

requirements-completed: [REC-03, REC-04, REC-05, REC-06, REC-16]

coverage:
  - id: C1
    description: "Protected data unavailable: deviceLocked, nothing written, three launches byte-identical"
    requirement: REC-03
    verification:
      - kind: unit
        ref: "StoreOpenCoordinatorTests/protectedDataUnavailable_threeLaunches_throwDeviceLocked_andWriteNothing"
        status: pass
    human_judgment: false
  - id: C2
    description: "Pending migration: preflight, verified backup and journal before the open; no store -> no backup; insufficient space -> lowSpace without backup or open"
    requirement: REC-04
    verification:
      - kind: unit
        ref: "StoreOpenCoordinatorTests (pending, preflight, backup failure tests)"
        status: pass
    human_judgment: false
  - id: C3
    description: "Journal-active failure decided from the files: unchanged set never moved, changed set rolled back with evidence, marker, per-build block, one outOfSpace retry"
    requirement: REC-05
    verification:
      - kind: unit
        ref: "StoreOpenCoordinatorFailureTests, StoreOpenCoordinatorTests+Blocks"
        status: pass
    human_judgment: false
  - id: C4
    description: "Kill at every rollback step (5 points) finishes exactly once in the next process"
    requirement: REC-06
    verification:
      - kind: unit
        ref: "StoreOpenCoordinatorFailureTests+Resume/killDuringRollback_nextLaunchFinishesItExactlyOnce"
        status: pass
    human_judgment: false
  - id: C5
    description: "Order protected data -> state -> resume -> blocks -> pending -> preflight -> backup -> journal -> open; backup before the first container (single-flight in ContainerLoader)"
    requirement: REC-16
    verification:
      - kind: unit
        ref: "StoreOpenCoordinatorTests/insufficientSpace_throwsLowSpace_withoutBackupOrOpen, storeWithoutMarker_backsUpToUnknown_journalsBeforeOpen_andClearsInOneSave"
        status: pass
    human_judgment: true
---

# Phase 14 Plan 04: Store-open coordinator Summary

**The store open is now the safety net: backup and journal before a migration, probe-decided handling of a failed open, a resumable rollback that keeps evidence and blocks the build, and makeContainer routed through it.**

## Performance

- **Duration:** ~75 min (19:05 -> 20:30)
- **Tasks:** 3 of 3, plus one final-review fix pass
- **Files:** 16 created, 10 modified

## Execution mode

Inline with `superpowers:executing-plans` + `superpowers:test-driven-development` (memory
gsd-plan-superpowers-execute). Ledger `.superpowers/sdd/14-04-PLAN/progress.md` (deleted at the end).
Red/green runs via Xcode MCP `RunSomeTests` on iPhone 18 Pro (iOS 27.2 simulator, active destination
confirmed with `XcodeListRunDestinations`); `task-done` ran each task's `<automated>` command (CLI, simulator
20933337-…). No "result bundle could not be opened" this time. Final whole-branch review by **one fresh
superpowers reviewer subagent** (code-reviewer.md + review package, range `5d36a734..b9eb875d`): 0 Critical,
4 Important (all fixed test-first), 7 Minor (deferred).

## Accomplishments

- `StoreOpenCoordinator.open()` runs the decided order and throws only `StartupError`; diagnostics carry marker summary, free-space bucket, space-vs-bound and schema comparison.
- `StoreRollback`: journal `rollingBack` before the first move, older evidence removed (manifest `evidence` only), live set moved by `recoverStore(folderName:)`, manifest, restore in the next process, marker with the journal cleared; every step skipped when the files show it already ran.
- `QuiescentStoreReader` and `CurrentSchemaDigest` remove the two blockers the plan did not foresee (sidecar-less reads, current digest without a table).
- `makeContainer` keeps its call shape; the app and `ContainerLoader` are unchanged.

## Task Commits

1. **Task 1: success pipeline** - `7c4857a9` (feat)
2. **Task 2: failure path and resumable rollback** - `46c5fc09` (feat)
3. **Task 3: makeContainer routed, test roots** - `b9eb875d` (feat)
4. **Final review fixes** - `7034d946` (fix)

## TDD evidence (red -> green)

- **Task 1 RED:** build failed: `Cannot find 'QuiescentStoreReader' / 'RollbackGate' / 'StoreOpenEnvironment' / 'StoreOpenCoordinator' in scope` (StoreOpenHarness.swift). GREEN: 31/31 (StoreOpenCoordinatorTests, QuiescentStoreReaderTests, CurrentSchemaDigestTests).
- **Task 2 RED:** StoreOpenCoordinatorFailureTests 13 tests, 11 failed (`error.diagnostics.diagnosis → .unknown` where migrationFailed expected; `no rollingBack journal before the first move`; journal not cleared). The 2 that passed (locked keeps journal, no second restructure) hold trivially under the classify-only code. GREEN: 36/36 after one test fix (the backup swap also calls `ops.move`).
- **Task 3** (mechanical, not TDD): 10 store classes 119/119 (MCP); `<automated>` CLI `** TEST SUCCEEDED **`.
- **Final fixes RED:** 5 failed — `schemaMarker?.appSchema → "SchemaV4"` (I1); `!harness.exists(harness.storeURL) → false` and `journal?.phase → nil` (I2, three tests); `outOfSpaceRetriesUsed → 1` (I3). I4 kill points passed on first run (coverage of existing branches). GREEN: 39/39; scoped CLI run 94 tests in 10 suites passed.

## Apple API sources (AGENTS.md)

- `ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)` (Xcode DocumentationSearch, 2026-12-12): `cloudKitDatabase: .none` for the scratch store.
- `ModelContainer.init(for:migrationPlan:configurations:)`, `SwiftDataError ~=`, `Data.write(.atomic)`, `volumeAvailableCapacityForImportantUsage`, `FileManager` copy/move: as cited in 14-01/14-02.
- SQLite (system library, not Apple framework docs): URI query parameter `immutable` and `SQLITE_OPEN_URI` (sqlite.org "Uniform Resource Identifiers"); WAL close deletes the `-wal` by name (sqlite.org WAL docs), the basis of fix I2.

## Decisions Made

See key-decisions. The owner made no decision in this plan (no checkpoint, no UIKit, no schema change).

## Rulings

1. task-start cannot parse XML plan tasks — BASE by hand, brief = plan task read in full. Cost: none.
2. QuiescentStoreReader (immutable=1 only with absent/empty `-wal`) for the pending digest and backup verify. Cost if wrong: a non-empty `-wal` without `-shm` still reads unreadable (one extra backup, or verify failure -> unknown).
3. StoreMetadataReader gains an `OpenTarget` parameter (default plain); `StoreProbe.quickCheckResult` extracted. Cost: none.
4. Environment adds `readDigest`, `currentSchemaDigest`, `writeState`, `rollbackGate` beyond the plan's list. Cost: none.
5. CurrentSchemaDigest from a scratch store, only in the journal-active failure branch. Cost if wrong: guard reads nil and falls through to the rollback rules.
6. Success clears any failure marker (plan: "from another build"); otherwise a same-build outOfSpace marker would block the next launch. Cost: none.
7. Blocked outOfSpace retry reports the shortfall, or the whole bound in MB when space now suffices. Cost: odd figure in that rare case (the reviewer tied it to I3, now fixed).
8. Test harness and test files split beyond the plan's list. Cost: none.
9. Kill simulation rebuilds each kill point on disk instead of throwing StoreFileOps. Cost: none.
10. Restore failure keeps the journal `rollingBack` (with the marker). Cost if wrong: one rollback retry per launch until the restore succeeds.
11. `recoverStore` gains `folderName`. Cost: none.
12. A journal naming a missing backup: classify only, journal cleared. Cost if wrong: a half-migrated set without a backup is reported, not restored.
13. RollbackGate is an injected class (production `.shared`). Cost: none.
14. Test fix: PhaseRecorder records only moves of live store files. Cost: none.
15. MigrationTests (not in the plan's list) also use private roots. Cost: none.
16. Shared helper `makeTestContainer` / `testRoots(for:)` with roots at `<store>.roots/`. Cost: leftovers in the simulator tmp dir.
17. Backup verify failure classified with the before/after protected-data guard (Pitfall 5); StoreDiagnosisTests readings `[true,false]` -> `[true,true,false]`, readCount 2 -> 3 (one extra reading at pipeline start, same scenario). Cost: none.
18. Locked-at-start error carries `ProbeSummary(.notProbed(false,false))`. Cost: none.
19. ContainerLoaderTests (314 lines, from 14-03) split into `+ScreenEvents` for the 300-line gate. Cost: none.
20. Final: I2 re-graded and fixed by deferring the restore instead of waiting for a 14-05 measurement. Cost if wrong: one launch with no live store (blocked screen) before the restore.
21. Final: marker S measured on the backup folder (live set is empty when the deferred-restore marker is written). Cost: none.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing] Sidecar-less stores unreadable read-only** — found while designing Task 1 from the 14-02 finding. Without a fix every cleanly closed store would be "pending" each launch and every backup would fail verification. Fix: QuiescentStoreReader (Ruling 2), tested in QuiescentStoreReaderTests.

**2. [Rule 2 - Missing] No current-schema digest for the completed-migration guard** — the plan names the comparison but no source. Fix: CurrentSchemaDigest (Ruling 5).

**3. [Rule 1 - Bug, final review I1] Guard left the old marker** — next launch would back up the migrated store over the pre-migration backup. Fixed test-first in `7034d946`.

**4. [Rule 1 - Bug, final review I2] Restore in the failing process** — a lingering handle may delete the restored `-wal` by name. Restore deferred to the next process; fixed test-first.

**5. [Rule 1 - Bug, final review I3] Out-of-space retry used up by the preflight** — now recorded only after the preflight passes; fixed test-first.

**6. [Rule 2 - Missing, final review I4] Resume branches untested** — kill points `afterMainMovedOnly`, `afterPartialRestore` added.

**Total deviations:** 6. **Impact on plan:** behaviour change vs the plan text: after a failed migration the live store is absent until the next launch restores it (the screen is the same blocked `migrationFailed`).

## Issues Encountered

- `xcodebuild` test runs print runtime `CoreData: warning: Migration was completed by another client` lines (simulator log, not compiler warnings).
- One verbose build-log grep cost context; filter build logs by file glob next time.

## Deferred minors

- QuiescentStoreReader immutable read in `finishSuccess` while the container is open (wrong or nil marker digest -> one extra backup); `walBytes == nil` conflates missing and unreadable attributes; doc comment says "quiescent" for that call.
- RollbackGate is set before the first `rollingBack` save; a failed save blocks the rollback for the process (data stays safe).
- A locked device during the backup copy is reported as `unknown` instead of `locked`.
- An unreadable state file skips a `rollingBack` journal; `ensureBackup` could then replace the good backup (needs a downgrade from a newer state format or a corrupt atomic write).
- CurrentSchemaDigest removes the scratch folder while container handles may linger (harmless, possible SQLite log noise).
- The missing-backup branch should log a dedicated diagnostics flag.
- MigrationTests leave `.roots` folders and `.state.json` files in the simulator tmp dir.
- For 14-05: check whether `didMigrate` of a custom last stage runs after the metadata commit; if so the completed-migration guard must not apply to a custom last stage.

## Self-Check: PASSED

- All 16 files in key-files.created exist; the 10 modified files changed.
- Commits 7c4857a9, 46c5fc09, b9eb875d, 7034d946 in `git log` (4 since BEFORE 5d36a734).
- Acceptance greps: Task 1 (1, 1, 0, 1), Task 2 (4 >= 1, 1, 1, 0), Task 3 (2 >= 1, 1 >= 1, isExcludedFromBackup grep exit 1, 0 files over 300 lines).
- Build: test build succeeded; no `.swift:…: warning` lines in the scoped CLI log. No Swift file over 300 lines.
- Privacy: logs hold only case names and Booleans; no path, size, digest or user data; no network, no print, no `try!`, no force unwrap; every `catch` logs or maps the error.

## User Setup Required

None.

## Next Phase Readiness

- 14-05: REC-16 3xS disk proof (the rollback now holds backup + evidence across one launch, restore in the next), the error shape of a throwing migration stage (Pitfall 2), the custom-last-stage `didMigrate` check above, device checks (A1 executable mtime, A2 protection class, locked variant), ADR-0017, open-questions release blocker for the support address.
- Full suite not run; proposed to the owner (recommended: shared Domain persistence code changed, 10+ test classes touched).

---
*Phase: 14-store-recovery-hardening-safety-net*
*Completed: 2026-12-12*
