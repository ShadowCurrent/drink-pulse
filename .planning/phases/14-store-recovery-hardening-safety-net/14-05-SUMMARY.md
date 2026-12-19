---
phase: 14-store-recovery-hardening-safety-net
plan: 05
subsystem: persistence
tags: [swiftdata, store-recovery, migration-safety, disk-usage, e2e, adr]

requires:
  - phase: 14-store-recovery-hardening-safety-net
    provides: StoreOpenCoordinator, StoreOpenEnvironment, StoreRollback, PreMigrationBackup, StoragePreflight, RecoveryRetention (14-01..14-04)
provides:
  - End-to-end proof of the safety net on real files with real and throwing migration plans
  - REC-16 disk-usage measurement (DiskUsageMeter, StoreDiskUsageTests)
  - Pinned error shape of a failed custom migration stage (12-ERROR-SHAPES "Phase 14 addition")
  - Completed-migration guard exception for a custom last stage (StoreOpenEnvironment.lastStageIsCustom)
  - Locked classification of a backup copy that fails while protected data is unavailable
  - Pre-migration preflight max(4.5 x store size, 50 MB)
  - ADR-0017 and the owner-approved REC-01/05/15/16 and roadmap amendments
affects: [15-recovered-data-ui, 17-schema-v6]

actuals:
  tokens: unknown
  tasks: 5
  commits: 7

tech-stack:
  added: []
  patterns:
    - "E2E store tests: one launch = a fresh coordinator and a fresh RollbackGate over the production environment with temp roots (E2EStore)"
    - "Disk proofs as factors of S: failure messages name factors, never byte counts"

key-files:
  created:
    - drinkpulseTests/Domain/Persistence/MigrationFixtures+Throwing.swift
    - drinkpulseTests/Domain/Persistence/E2EStore.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorEndToEndTests.swift
    - drinkpulseTests/Domain/Persistence/DiskUsageMeter.swift
    - drinkpulseTests/Domain/Persistence/StoreDiskUsageTests.swift
    - docs/decisions/0017-store-recovery-safety-net.md
  modified:
    - drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift
    - drinkpulse/Domain/Persistence/StoreOpenCoordinator+Failure.swift
    - drinkpulse/Domain/Persistence/StoreOpenEnvironment.swift
    - drinkpulse/Domain/Persistence/MigrationPlan.swift
    - drinkpulse/Domain/Persistence/StoragePreflight.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenHarness.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorTests.swift
    - drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorFailureTests.swift
    - drinkpulseTests/Domain/Persistence/MigrationPlanTests.swift
    - drinkpulseTests/Domain/Persistence/StoragePreflightTests.swift
    - .planning/phases/12-test-foundation-and-error-characterization/12-ERROR-SHAPES.md
    - docs/architecture.md
    - .planning/REQUIREMENTS.md
    - .planning/ROADMAP.md
    - .planning/PROJECT.md

key-decisions:
  - "Owner 2026-12-13: a device locked during the pre-migration backup copy is reported as locked"
  - "Measured on iOS 27.2: a custom last stage's didMigrate runs after Z_METADATA names the new schema; the completed-migration guard skips a custom last stage"
  - "Owner 2026-12-13: REC-16 bounds raised to peak 4.5 x S and persistent 3 x S after the measurement breached 3 x / 2 x; code unchanged"
  - "Owner 2026-12-13: pre-migration free-space preflight raised to max(4.5 x S, 50 MB)"
  - "Owner 2026-12-13: amendment wording for REC-01, REC-05, REC-15, REC-16 and Phase 14 goal/criteria 1 and 5 approved (D-12 note not applicable: option a)"
  - "Owner 2026-12-13: the 14-04 full-suite decision was unit-only drinkpulseTests"

patterns-established:
  - "Pattern: a throwing test-only SchemaMigrationPlan reuses the shipped stages and replaces only the last one"

requirements-completed: [REC-01, REC-04, REC-05, REC-06, REC-11, REC-15, REC-16]

coverage:
  - id: D1
    description: "A V1 store migrates through makeContainer with one verified backup, current marker, no journal, events intact"
    requirement: REC-04
    verification:
      - kind: integration
        ref: "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorEndToEndTests.swift#v1Store_realPlan_migratesWithOneVerifiedBackup_markerSet_noJournal_eventsIntact"
        status: pass
    human_judgment: false
  - id: D2
    description: "Unchanged and changed failed migrations: marker, evidence only when changed, restore, same-build block, new-build retry and prune"
    requirement: REC-05
    verification:
      - kind: integration
        ref: "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorEndToEndTests.swift"
        status: pass
    human_judgment: false
  - id: D3
    description: "REC-16 disk usage within the owner-amended bounds (peak 4.5 x S, persistent 3 x S)"
    requirement: REC-16
    verification:
      - kind: integration
        ref: "drinkpulseTests/Domain/Persistence/StoreDiskUsageTests.swift"
        status: pass
    human_judgment: false
  - id: D4
    description: "Owner device checks A1 (reinstall retry), locked variant, A3 Save a copy, mail fallback, Share diagnostics, A2 protection class"
    verification: []
    human_judgment: true
    rationale: "Real-device behaviour (reinstall timestamps, Data Protection, system sheets) cannot run on the simulator"

duration: 75min
completed: 2026-12-13
status: complete
---

# Phase 14 Plan 05: Safety net proof, REC-16 disk bound and living docs Summary

**The store-recovery safety net is proven on real files. Two latent defects were fixed (a lock during the backup reported as unknown; a failed custom last stage never rolled back), REC-16 is measured, its bounds amended by the owner, and the docs describe what was built (ADR-0017).**

## Performance

- **Duration:** about 75 min
- **Completed:** 2026-12-13
- **Tasks:** 5 (Task 3 is an owner checkpoint) plus the owner-assigned extra fix
- **Commits:** 7 code/doc commits (BEFORE 14730571)

## Accomplishments

- Extra owner task (open-questions 2026-12-13): a backup copy that fails while protected data is unavailable now throws `locked`.
- E2E tests on real files: success, unchanged failure (`willMigrate` throws), changed failure (`didMigrate` throws), per-build blocking and new-build retry.
- The open question about `didMigrate` order was settled by measurement, and the guard was fixed.
- The REC-16 disk use was measured; the owner amended the bounds and the preflight.
- Added ADR-0017. Rewrote the safety-net section in `docs/architecture.md`. Applied the approved REQUIREMENTS/ROADMAP/PROJECT wording. Updated the context files and the DEVLOG.

## Task Commits

0. Extra: locked during backup: `dbb91cde` (fix)
1. Task 1: `afa6ff37` (fix, custom last stage guard), `58f0eca1` (test, e2e and error shape)
2. Task 2: `cf633301` (test, disk usage)
3. Task 3 (owner checkpoint): `c8d056c2` (fix, preflight 4.5 x)
4. Task 4: `7ebcccf0` (docs)
5. Final review fix: `42354f13` (docs, meter scope)

## TDD evidence (red before green)

- **Locked during backup:** `backupCopyFails_whileProtectedDataGone_throwsDeviceLocked_withoutOpen` failed with `harness.launchError()?.variant → .unknown`, then passed. Regression: 70/70 in StoreOpenCoordinatorTests, StoreOpenCoordinatorFailureTests and StoreDiagnosisTests (MCP).
- **Custom last stage:**
  - `customLastStage_liveDigestMatchesCurrent_stillRollsBack` failed with `diagnosis → .unknown`, recovery folders `→ 0`, `failure?.kind → nil`.
  - The e2e `didMigrateThrows_changedStore_...` failed with `first.diagnosis → .unknown` and `evidence.count → 0`.
  - After the fix: 7/7 (MCP).
  - `MigrationPlanTests.lastStageIsCustom_followsTheLastStageKind` passed on its first run, because the plumbing landed first (ruling).
- **Error shape:** the first run had placeholders. It measured `caseName → "loadIssueModelContainer"`, `domain → "SwiftData.SwiftDataError"`, `code → 1` for both stages. The values were then pinned.
- **REC-16:** the first run against 3 x S / 2 x S failed. Retries 2 and 3 had `failPeak → 4.3259 x S`; `finalFactor → 2.5808 x S`. The owner amended the bounds and the run is green.
- **Preflight 4.5 x:** `requiredBytes(20_000_000) → 60_000_000` (expected 90_000_000). Five tests were red, then 100/100 passed in seven classes (CLI).
- **Task `<automated>` runs (task-done, xcodebuild):** Task 1 and Task 2 `** TEST SUCCEEDED **`. Task 4 doc gates passed. Task 5: build exit 0, no compiler warning (one `appintentsmetadataprocessor` tool line), no Swift file over 300 lines. The phase-14 unit suites in one run: 206 tests in 21 suites passed.

## Apple API sources (AGENTS.md)

- `MigrationStage.custom(fromVersion:toVersion:willMigrate:didMigrate:)`, closures `(ModelContext) throws -> Void`: Xcode DocumentationSearch, 2026-12-13. The order relative to the metadata commit is not documented. It is measured and pinned by `StoreOpenCoordinatorEndToEndTests`.
- `ModelContainer.init(for:migrationPlan:configurations:)`: same search.
- The other sources are unchanged from 14-01..14-04 and are collected in ADR-0017.

## Rulings

1. Plan truth "backup restored so the live store is byte-identical" predates 14-04 I2 (deferred restore). The E2E tests assert the restore in the next process. Cost if wrong: the test pins a launch earlier or later than the owner expects.
2. The owner's extra fix ran first as Task 0, in a separate commit. Cost: none.
3. The `willMigrate` failure leaves main and `-wal` byte-identical (measured), so the planned fallback was not needed. Cost: none.
4. The completed-migration guard skips a custom last stage (owner pre-decision in open-questions). Cost if wrong: a completed migration whose success save failed, and whose next open failed, is rolled back. This is data-safe; a new build retries.
5. The `lastStageIsCustom` derivation test passed on first run (plumbing first). Cost: none.
6. New helper `E2EStore.swift`, not in the plan's file list. Cost: none.
7. Both throwing stages surface as `loadIssueModelContainer`. The stage's own error is not visible. Cost: none.
8. The state file is excluded from the disk meter. Cost: a few hundred bytes unmeasured.
9. A "retry" is one migrate-and-fail launch plus the restore launch, measured after the restore. Cost: none.
10. One seven-class regression run used xcodebuild instead of MCP, because MCP output is large. Cost: none.
11. Architecture: the interim bullet was replaced by a new subsection, not the whole section. Cost: none.
12. The `<automated>` grep for "warning:" matched a tool log line, not a compiler warning. It was counted as clean. Cost: none.
13. Final review Important 1 (the meter sees only the store directory): the measurement scope is documented in the meter, ADR-0017, architecture and the REC-16 note. There is no RED test, because a shared tmp/ under parallel tests is noise. Cost if wrong: an out-of-directory staging file could exceed 4.5 x S. A migration then fails out of space and is rolled back (data-safe).
14. The reviewer's "Declined to judge" items stand: the owner's bound choice, device checks, the CLI run, the deferred-restore wording, the excluded state file, the in-memory `UITestSeed`. Cost: none.

## Deferred minors

- The 4.5 x preflight widens the band where a deterministic migration bug after rollback is marked `outOfSpace` (low-space screen plus one extra same-build retry) instead of `migrationFailed`. The owner should confirm.
- `neededMB()` on a blocked out-of-space retry returns the whole bound, now 1.5 x larger, when space already suffices.
- The `DiskUsageMeter` sampler is stopped but not awaited.
- `StoreOpenEnvironment.production` names `MigrationPlan` twice (in `lastStageIsCustom` and in `open`).
- The completed-migration guard is skipped for every custom last stage (accepted in ADR-0017).
- `14-CONTEXT.md` still says 3 x S. It is frozen; ADR-0017 records the amendment.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] A failed custom last stage was never rolled back.** Found by the Task 1 e2e test. Fixed test-first in `afa6ff37`.

**2. [Owner decision] REC-16 breach.** Measured 4.33 x S peak and 2.58 x S persistent. Per the plan's prohibition, the run stopped and the owner was asked. The owner raised the bounds (4.5 x / 3 x) and the preflight (4.5 x, `c8d056c2`).

**Total deviations:** 2. **Impact:** a production behaviour change for a future custom last stage. The free-space preflight is stricter (needs 4.5 x the store size).

## Issues Encountered

- The disk-usage run needs a seeded store of 3000 events. A full run takes seconds, not minutes.
- MCP `RunSomeTests` returns every test inline. For big runs, xcodebuild output went to a log file.

## Full suite

- 14-04: the owner chose unit-only `drinkpulseTests` (recorded 2026-12-13).
- 14-05: a full-suite run is proposed to the owner at the end of this plan (recommended: shared Domain persistence code changed and more than three test classes were affected). The decision is recorded in the DEVLOG.

## Device checklist (owner, real iPhone)

Done on 2026-12-19 (iPhone, iOS 27.3.0); details and limits are in 14-UAT.md, tests 24 to 29.

1. A1: same `CFBundleVersion` reinstall after a forced `migrationFailed` marker retries. Passed for a rebuilt binary (D-08); reinstalling the same binary keeps the block.
2. The locked variant. Passed with the Debug hook: the app retried by itself after a real unlock.
3. A3: Save a copy to Files. Passed with the one synthetic file of the Debug hook.
4. The mail fallback with Copy address. Passed.
5. Share diagnostics contain no personal data. Passed.
6. A2: the protection class on copies. Passed: every copy has the class of the live store.

## Next Phase Readiness

- Phase 14 is built (5/5 plans). Close it with `/gsd-verify-work 14`, then plan Phase 15 (recovered-data UI).
- Open items before release: the support address and the App Store ID constant (release blockers), REC-17 and Phase 15.1 approval, and the device checks.

## Self-Check

- All created files exist (`git ls-files` for the five new test files and ADR-0017).
- Commits dbb91cde, afa6ff37, 58f0eca1, cf633301, c8d056c2, 7ebcccf0 and 42354f13 exist (`git log`).
- No shipped schema changed: `git diff --quiet aa04e426 -- drinkpulse/Domain/Persistence/Schemas` exits 0.

## Self-Check: PASSED

---
*Phase: 14-store-recovery-hardening-safety-net*
*Completed: 2026-12-13*
