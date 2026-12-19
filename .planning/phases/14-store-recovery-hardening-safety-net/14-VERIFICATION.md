---
phase: 14-store-recovery-hardening-safety-net
verified: 2026-12-19T21:39:02Z
status: human_needed
score: 5/5 roadmap success criteria verified (SC3 with one owner decision open, see human_verification); 64/64 must-have truths verified; 34/34 plan artifacts present and substantive
re_verification:
  previous_status: gaps_found
  previous_score: "4/5 roadmap success criteria verified (SC3 FAILED on one path); 63/64 must-have truths verified, 1 FAILED"
  gaps_closed:
    - "SC3 / 14-02 unreadable-state truth, store-present variant (the round 2 BLOCKER): while the state file is unreadable, no existing backup folder is replaced or removed (PreMigrationBackup.ensureBackup, keepingOlder mode, set by StoreOpenCoordinator+Preflight.prepareMigration when the state load is .unreadable). An identical finished backup is reused; otherwise the copy gets a suffixed folder name. Owner decision option (a), 2026-12-19: keep the old backup and open the app. Owner accepted the consequences described in human_verification item 1 (first sub-point)."
    - "H1 (SC2 timing), W3, WR-01, W4 (SC2 and SC4 wording): closed in round 2 (unchanged in round 3; see Scope)."
  gaps_remaining:
    - "New residual, decision needed (WARNING, not a BLOCKER): the next migration with a readable state removes the older complete copy that keepingOlder preserved. Not disclosed to the owner in the round 3 question. See human_verification item 1 (second sub-point)."
    - "W4 checkbox (ROADMAP.md line 75), W5, W6, IN-01, IN-02, business branch in StartupErrorView (see Warnings)."
  regressions: []
covered_files:
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-01-PLAN.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-01-SUMMARY.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-02-PLAN.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-02-SUMMARY.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-03-PLAN.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-03-SUMMARY.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-04-PLAN.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-04-SUMMARY.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-05-PLAN.md"
  - ".planning/phases/14-store-recovery-hardening-safety-net/14-05-SUMMARY.md"
  - "docs/architecture.md"
  - "docs/decisions/0017-store-recovery-safety-net.md"
  - "drinkpulse/Domain/Persistence/BuildIdentity.swift"
  - "drinkpulse/Domain/Persistence/PreMigrationBackup.swift"
  - "drinkpulse/Domain/Persistence/RecoveryManifest.swift"
  - "drinkpulse/Domain/Persistence/RecoveryRetention.swift"
  - "drinkpulse/Domain/Persistence/StartupDiagnostics+Text.swift"
  - "drinkpulse/Domain/Persistence/StartupDiagnostics.swift"
  - "drinkpulse/Domain/Persistence/StartupError.swift"
  - "drinkpulse/Domain/Persistence/StoragePreflight.swift"
  - "drinkpulse/Domain/Persistence/StoreBootstrap.swift"
  - "drinkpulse/Domain/Persistence/StoreCopyExport.swift"
  - "drinkpulse/Domain/Persistence/StoreDiagnosis.swift"
  - "drinkpulse/Domain/Persistence/StoreFileSet.swift"
  - "drinkpulse/Domain/Persistence/StoreMetadataReader.swift"
  - "drinkpulse/Domain/Persistence/StoreOpenCoordinator+Failure.swift"
  - "drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift"
  - "drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift"
  - "drinkpulse/Domain/Persistence/StoreOpenEnvironment.swift"
  - "drinkpulse/Domain/Persistence/StoreProbe.swift"
  - "drinkpulse/Domain/Persistence/StoreRollback.swift"
  - "drinkpulse/Domain/Persistence/StoreState.swift"
  - "drinkpulse/Domain/Persistence/StoreStateFile.swift"
  - "drinkpulse/Features/Shell/ContainerLoader.swift"
  - "drinkpulse/Features/Shell/StartupErrorScreenModel.swift"
  - "drinkpulse/Features/Shell/StartupErrorView+Previews.swift"
  - "drinkpulse/Features/Shell/StartupErrorView.swift"
  - "drinkpulse/Features/Shell/SupportLinks.swift"
  - "drinkpulse/Localizable.xcstrings"
  - "drinkpulse/Services/PasteboardService.swift"
  - "drinkpulse/Services/ProtectedDataService.swift"
  - "drinkpulse/Services/StorageCapacityService.swift"
  - "drinkpulse/UITestSeed+StoreFailure.swift"
  - "drinkpulse/UITestSeed.swift"
  - "drinkpulse/drinkpulseApp.swift"
  - "drinkpulseTests/Domain/Persistence/DiskUsageMeter.swift"
  - "drinkpulseTests/Domain/Persistence/MigrationChainV1Tests.swift"
  - "drinkpulseTests/Domain/Persistence/MigrationChainV2V3Tests.swift"
  - "drinkpulseTests/Domain/Persistence/MigrationFixtures+Throwing.swift"
  - "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift"
  - "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageTests.swift"
  - "drinkpulseTests/Domain/Persistence/MigrationSweepTests.swift"
  - "drinkpulseTests/Domain/Persistence/MigrationV4ToV5Tests.swift"
  - "drinkpulseTests/Domain/Persistence/PreMigrationBackupTests+KeepingOlder.swift"
  - "drinkpulseTests/Domain/Persistence/PreMigrationBackupTests.swift"
  - "drinkpulseTests/Domain/Persistence/RecoveryRetentionTests.swift"
  - "drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift"
  - "drinkpulseTests/Domain/Persistence/StartupDiagnosticsTextTests.swift"
  - "drinkpulseTests/Domain/Persistence/StartupErrorTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoragePreflightTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreCopyExportTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreDiagnosisTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreDiskUsageTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorEndToEndTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorFailureTests+Resume.swift"
  - "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorFailureTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreOpenFailureTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreStateTests.swift"
  - "drinkpulseTests/Features/Shell/ContainerLoaderTests+ScreenEvents.swift"
  - "drinkpulseTests/Features/Shell/ContainerLoaderTests.swift"
  - "drinkpulseTests/Features/Shell/StartupErrorScreenModelTests.swift"
  - "drinkpulseTests/Services/FakePasteboard.swift"
  - "drinkpulseTests/Services/FakeProtectedData.swift"
  - "drinkpulseTests/Services/FakeStorageCapacity.swift"
  - "drinkpulseUITests/Features/Shell/StartupErrorUITests.swift"
  - "drinkpulseUITests/Features/Shell/StartupErrorVariantsUITests.swift"
covered_digest: "v4:sha256:c6dcc2ac666fd58309319efcdc5cb1076d19b4e10bcf13176d7c66a248a35e35"
behavior_unverified: 0
overrides_applied: 0
gaps: []
warnings:
  - "Keep-older residual (new, round 3): the next migration with a readable state removes the older complete copy kept under an unreadable state. The app's D-18 rule (single latest copy) does this. It needs a later real migration (Phase 17, SchemaV6) and a prior partial restore. Judged WARNING, human decision requested (human_verification item 1). The owner was not told this in the round 3 question."
  - "14-03 must-have (StartupErrorView holds no business branching): the view calls StoreCopyExport.prepare and branches on it (StartupErrorView.swift, saveCopy button). No forbidden type is referenced and the branch only routes an event, so this is a wording drift, not a break. Move the preparation into ContainerLoader (a save-copy event) to restore the wording."
  - "W4 remainder: ROADMAP.md line 75 still shows the Phase 14 checkbox as '[ ]' although all five plans are executed and REC-01 to REC-16 are Complete."
  - "W5: SupportLinks.production has appStoreID nil, so Check for update is hidden in the shipped build (owner amendment 2026-12-11). Enable before release."
  - "W6: placeholder support address support@example.invalid cannot receive mail. Owner input pending. Release blocker."
  - "IN-01 and IN-02 remain open in 14-REVIEW-DISPOSITION.md (test without assertion; try? in StoreBootstrap.swift lines 102 and 114 without a reason comment)."
  - "Keep-older disk growth (info): one extra copy per launch with an unreadable state and a changed live store. The state is rewritten on the first successful open (finishSuccess saves when the state changed), so the mode normally ends after one launch. It recurs only while that save keeps failing. The owner accepted the extra disk use."
deferred:
  - truth: "Delete All Data also removes recovery snapshots and pre-migration backups (REC-14). Interim: a full store copy stays in PreMigrationBackups after Delete All Data until Phase 15."
    addressed_in: "Phase 15"
    evidence: "ROADMAP Phase 15 success criterion 5; REQUIREMENTS REC-14 unchecked; DeleteAllData.swift calls StoreBootstrap.clearRecoveredStores only."
human_verification:
  - test: "Decide on the keep-older residual: after a half-finished restore under an unreadable state file, the next real migration with a readable state removes the older complete backup (PreMigrationBackup.removeOtherFolders keeping the new fromSchema folder). Accept this as the D-18 single-latest-copy rule, or change the rule so that a backup made under an unreadable state is kept until the owner or a later migration confirms it."
    expected: "Owner records the decision in ADR-0017 or a DEVLOG entry (ADR-0017 is frozen: record it as an appended DEVLOG entry or a new ADR). If accepted, nothing changes. If changed, a test pins the rule with a store present, an unreadable state and a previous backup folder, plus a later readable migration."
    why_human: "Whether deleting the older copy at the next migration is acceptable is a data-retention decision with no deterministic answer. The code is consistent with the approved D-18 rule. The owner was not told about this consequence when deciding option (a) on 2026-12-19."
---

# Phase 14: Store recovery hardening: safety net, Re-verification Report

**Phase Goal:** Opening or migrating the store can never silently lose data: nothing moves the store aside automatically, every migration has a restorable backup, every recovery event survives a killed process, and the user sees a blocking screen with a clear next step.
**Verified:** 2026-12-19T21:39:02Z (after HEAD dfe9c975)
**Status:** human_needed
**Re-verification:** Yes. Previous status gaps_found (round 2, after HEAD 59bdbcf7). Round 1 (87126cbc) was human_needed.

## Scope and Evidence Basis

- **Diff reviewed (round 3):** 8038f22f..dfe9c975 (single commit `fix(14): never drop an older backup while the state file is unreadable`). Production: `PreMigrationBackup.swift` (+28/-6), `StoreOpenCoordinator+Preflight.swift` (one call site gains `keepingOlder: load == .unreadable`). Tests: new `PreMigrationBackupTests+KeepingOlder.swift` (2 tests), `StoreOpenCoordinatorFailureTests+Resume.swift` (`unreadableState_storePresent_keepsTheOlderBackup`). Docs: architecture.md (safety net step 7), DEVLOG entry 2026-12-19 22:45.
- **Callers checked:** `ensureBackup` has one production caller (`prepareMigration`). Every other call is in tests with the default `keepingOlder: false`, so the unchanged readable-state behaviour is still covered by the existing `PreMigrationBackupTests`.
- **Test evidence (owner-reported; not re-run by this verifier):**
  - Three new tests failed first for the expected reason (folder replaced or removed), then passed: `unreadableState_storePresent_keepsTheOlderBackup`, `keepingOlder_sameFolderNameTaken_usesANewFolder_andKeepsTheOld`, `keepingOlder_unchangedStore_reusesTheIdenticalBackup`.
  - Scoped run on the final code: 106 passed, 0 failed (PreMigrationBackup, StoreOpenCoordinator and its Failure and EndToEnd suites, StoreDiskUsage, StoreState, StoreBootstrap). Build log: 0 warnings.
  - The full unit run (1542 functions) was measured BEFORE all round 2 and round 3 fixes and was not repeated. The full suite, including all UI tests, was not run (owner's choice). The pass is established for the touched persistence areas only. Because `Domain/Persistence` is shared store code, a full-suite run is recommended before release; the owner decides.
  - Owner UAT (`14-UAT.md`, 30 of 30 pass) is unchanged by round 3 and is not repeated here.
- **This verifier ran no build or test and edited no source.** The only file written is this report.

## Round 3 Judgment: Store-Present Unreadable State

### What the fix does (code read)

- `ensureBackup(..., keepingOlder: true)` is passed only when `load == .unreadable` (`prepareMigration`). A readable state keeps the old path unchanged.
- Keeping-older mode:
  1. Reuses a finished backup folder whose files are identical to the live set (`identicalBackup`; names starting with `.` are skipped). Nothing is written.
  2. Otherwise takes folder name `fromSchema` only when that name is free; when taken, it uses `"<fromSchema>-<shortID>"`. The copy is verified and swapped in with the same `swap`. The swap moves an existing target aside only when the name collides, which the suffix makes practically impossible.
  3. Skips `removeOtherFolders`. No existing backup folder is removed in this mode.
- The unreadable state never reaches a delete. The `.incoming-*` folder is removed only on failure, as before.

### Does it close the blocker?

Yes, for the path the blocker named. The deterministic deletion (`removeOtherFolders(keeping: "unknown")` after a fresh `unknown` copy) can no longer run while the state is unreadable. The three tests pin the three behaviours: the old folder is byte-identical after the open, a taken name gets a new folder, and an unchanged store is reused. The store-present test also asserts that the state file is written after the open, which matches `finishSuccess`.

I checked the recovery path after the open. `finishSuccess` saves the state when it differs from the in-memory state. The in-memory state is a fresh `StoreState()` with a schema marker set, so the first successful open rewrites a readable state file. The next launch takes the readable path, and keep-older mode does not recur unless that save fails. The extra disk use is therefore bounded to about one extra copy, plus one more per launch only while saves keep failing.

### Must-have check

- **14-02 truth "an unreadable state file is never permission to delete or move a file":** now holds for backup folders on the store-present path. Nothing is deleted or moved there except a new `.incoming` folder and a suffixed name. VERIFIED (owner-reported tests plus code reading).
- **REC-06 (every migration has a restorable backup):** holds. The copy of the current store is verified before the migration. The older complete copy is kept too.
- **SC3 ("a recovery event on disk survives a killed process"):** the old backup now survives the store-present path. The recovery marker and journal lived in the unreadable state file and are still lost with it. That is state-file corruption, not a process kill, and it is outside SC3's kill scenario. The owner chose to open the app and accepted the loss of the newest entries after a half-finished restore with no warning. SC3 is VERIFIED with that owner-accepted consequence.
- **Round 2 blocker gate:** the flagged file `StoreOpenCoordinator+Preflight.swift` changed in dfe9c975, and the blocker is now resolved in code with tests. Its gap is closed.

### Owner-accepted consequences (not re-listed as decisions)

1. After a half-finished restore the app can open without the newest entries and without a warning. The complete copy stays on disk. The owner accepted this on 2026-12-19. It is a visible-data limit, not a deletion by this launch, and the app deletes nothing it did not replace with a verified copy.
2. Extra disk use for the additional copy. Accepted.

### New residual: older complete copy removed at the next readable migration (WARNING, human decision)

This consequence was **not** part of the question the owner decided. It is written in architecture.md and the DEVLOG, not in the question.

- Mechanism: a later migration with a readable state calls `ensureBackup` with `keepingOlder: false` and `existing` nil. It makes a verified copy of the current store, swaps it into `fromSchema`, and calls `removeOtherFolders(keeping: fromSchema)`. The older complete copy, kept under the unreadable state, is deleted there.
- When it happens: only with a readable state, a real schema migration (the next is Phase 17 `SchemaV6`), and a store that was left partly restored under an earlier unreadable state. The new copy is made from the store as it is at that time, so a partly restored store becomes the only backup.
- Why not a BLOCKER: the removal follows the approved D-18 single-latest-copy rule. It never deletes without a verified replacement of the live store. It needs several faults in sequence. The owner can change the rule, but it is a data-retention decision that the code cannot settle on its own.
- Why not a pass: the phase goal says "can never silently lose data", the owner did not decide this part, and the loss is silent. I will not mark it resolved on the owner's decision for item 1.

## Goal Achievement

### Roadmap Success Criteria

| # | Success criterion | Status | Evidence |
|---|-------------------|--------|----------|
| SC1 | No move-aside; corrupt store shows blocking screen with Save a copy; newer store says update the app; locked and low-space leave files untouched | VERIFIED | `recoverStore` is called only from `StoreRollback.run` (journal-active, live set differs from backup). Classify and early exits perform no file action. WR-01 fix keeps and reports the save action. UAT 1, 2, 14, 21, 25, 26. |
| SC2 | Pre-migration copy; no migration if copy fails; on failed migration the backup is restored at the latest on the next launch, failed files kept as evidence, same build blocked, new build retries (as amended 2026-12-19) | VERIFIED | `ensureBackup` and `prepareMigration` (throws before open). Evidence and marker in `StoreRollback`. Same-build block in `checkBlocks`. Restore in `resumeRollback` before any open. Kill points tested (UAT 17). H1 decided by owner. |
| SC3 | A recovery event on disk survives a killed process and a failed second open; a snapshot with data is never deleted automatically; retention documented | VERIFIED, with one residual decision | Journal saved before open; atomic state file; five kill points tested; retention in `RecoveryRetention`, ADR-0017, architecture.md. Store-present unreadable-state path: the older backup now survives (round 3 fix). Residual: next readable migration removes that older copy (human_verification item 1). |
| SC4 | Check for update (openURL), Email developer (mailto, no personal or health data), Share Diagnostic Details; no network request (as amended 2026-12-19) | VERIFIED with owner amendment | Check for update hidden while `appStoreID` is nil (REC-15 amendment 2026-12-11; ROADMAP SC4). Placeholder address (W6). No network request in `drinkpulse/`. |
| SC5 | Documented retry policy per class; test proves peak extra disk within 4.5 x S and persistent within 3 x S | VERIFIED against the owner-amended bounds | `StoragePreflight` (4.5 x S, saturating). `StoreDiskUsageTests` (peak 4.5, persistent 3.0). UAT 10, 20, 21, 22. The keep-older mode adds one copy under an unreadable state; that extra copy is outside the measured bound and is accepted by the owner (see Warnings). |

**Roadmap score:** 5 VERIFIED (SC3 with a residual decision), 0 FAILED, 0 UNCERTAIN.

### Must-have truths

64 truths across five plans. 64 VERIFIED on code reading and owner-reported test evidence. The round 2 FAILED truth (14-02, unreadable state, store present) is VERIFIED by the round 3 fix. Behaviour-dependent truths have named tests. `behavior_unverified: 0`.

### Requirements Coverage

- REC-01, REC-02, REC-03, REC-04, REC-11, REC-15, REC-16: unchanged from round 1 and 2 (SATISFIED).
- REC-05: SATISFIED. The next-launch restore is the owner-approved timing (H1).
- REC-06: SATISFIED. Every migration has a verified backup, and the unreadable-state path no longer removes the older copy. The residual in human_verification item 1 is a retention question, not a missing backup.
- REC-14: deferred to Phase 15 (unchecked in REQUIREMENTS.md, ROADMAP Phase 15 SC5).
- All nine phase IDs are declared by at least one plan; no orphans.

### Artifacts and Key Links

Artifacts: 34 of 34 present and substantive. The new test file `PreMigrationBackupTests+KeepingOlder.swift` is added to the covered list. Key links: 14 of 16 literal, with the two plan-01 links relocated to `StoreOpenCoordinator.swift` and `StoreOpenEnvironment.swift` by plan 14-04 (wiring confirmed).

### Behavioral Spot-Checks and Probes

Spot-checks: SKIPPED (no test or build run by this verifier). Probes: none declared or present (`scripts/*/tests/probe-*.sh` absent).

### Anti-Patterns

- `StartupErrorView.swift` (saveCopy button): business branch on `StoreCopyExport.prepare` (warning).
- `StoreBootstrap.swift` lines 102 and 114: `try?` without a reason comment (IN-02, open).
- `StoreBootstrapTests.swift` (`makeContainer_opensCleanStore`): no assertion (IN-01, open).
- `StoreCopyExport.prepare` and the copy path run on the main actor (informational).
- `PreMigrationBackup.ensureBackup` keeping-older mode: the backup folder is not bounded in count while the state stays unreadable (see keep-older disk growth warning).
- Compliance: no `print`, no network request, log lines use constant text, no Swift file over 300 lines (the scan matched only the `wc` total line).
- UIKit in `ProtectedDataService.swift` and `PasteboardService.swift`: owner-approved use behind Services protocols (ADR-0017 item 7).

## Warnings (no status change beyond human_needed)

- **Keep-older residual.** Human decision (item 1 below).
- **Business branch in the view (14-03 wording).** Move `prepare` into the loader as a save-copy event.
- **W4 checkbox.** `.planning/ROADMAP.md` line 75 still shows Phase 14 as `[ ]`.
- **W5.** Check for update is hidden in the shipped build (`appStoreID` nil). Enable before release.
- **W6.** Placeholder support address. Release blocker; owner input pending.
- **IN-01, IN-02.** Open in the review disposition.
- **Full suite.** Not run. The unit run predates the round 2 and round 3 fixes. Recommended before release (shared persistence code); owner decides.

## Human Verification Required

### 1. Keep-older residual: older complete backup removed at the next readable migration

**Test:** Decide whether the D-18 single-latest-copy rule may remove an older backup that was kept under an unreadable state, at the next real migration with a readable state (Phase 17 `SchemaV6` is the next one).
**Expected:** Owner accepts the rule as it stands (recorded in a DEVLOG entry, since ADR-0017 is frozen), or asks for a change: keep a backup made under an unreadable state until the owner or a later migration confirms it, with a test pinning it.
**Why human:** A retention decision with no deterministic answer. The code follows the approved rule. The owner did not decide this consequence on 2026-12-19.

No other human verification items. The UAT items the owner checked in `14-UAT.md` are not repeated.

## Gaps Summary

No BLOCKER remains. Closed in round 3: the store-present unreadable-state path (the older backup is no longer replaced or removed while the state is unreadable; tests pin it). The status is human_needed, not passed, because one new residual (the older complete copy removed at the next readable migration) needs an explicit owner decision that the owner has not yet taken. The other warnings (W4 checkbox, W5, W6, IN-01, IN-02, view branch) are unchanged, and the full suite has not been run.

---

_Verified: 2026-12-19 (re-verification round 3 after HEAD dfe9c975)_
_Verifier: Claude (gsd-verifier)_
