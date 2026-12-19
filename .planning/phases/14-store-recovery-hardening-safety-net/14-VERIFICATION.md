---
phase: 14-store-recovery-hardening-safety-net
verified: 2026-12-19T20:53:34Z
status: gaps_found
score: 4/5 roadmap success criteria verified (SC3 FAILED on one path); 63/64 must-have truths verified, 1 FAILED; 34/34 plan artifacts present and substantive
re_verification:
  previous_status: human_needed
  previous_score: "4/5 roadmap success criteria verified (SC2 UNCERTAIN); 0 must-have truths FAILED"
  gaps_closed:
    - "H1 (SC2 timing): owner chose option (a) on 2026-12-19; the backup is restored on the next launch, before any container opens. ROADMAP SC2 amended (59bdbcf7); UAT test 30 records it; ADR-0017 is frozen and already documents the timing."
    - "W3: unreadable state file with no live store and copies on disk is blocked as unknown (StoreOpenCoordinator.open, losesTrackOfCopies). Store-absent variant only."
    - "WR-01: failed or partial Save a copy is reported on screen and announced (StoreCopyExport.prepare, StartupErrorScreenModel.exportEvent, ContainerLoader.endExport, StartupErrorView)."
    - "W4 (SC2 and SC4 wording): ROADMAP SC2 and SC4 amended; architecture.md updated. The Phase 14 checkbox at ROADMAP.md line 75 is still unchecked (see W4 below)."
  gaps_remaining:
    - "SC3 / 14-02 unreadable-state truth, store-present variant: a previous backup is removed under an unreadable state (BLOCKER, see gaps)."
    - "W4 checkbox, W5, W6, IN-01, IN-02 (see Warnings)."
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
covered_digest: "v4:sha256:3e42aeab5eb7a9de64cc4b2176912a5eaad08c0e109a825c134a2a6d46f1c39d"
behavior_unverified: 0
overrides_applied: 0
gaps:
  - truth: "An unreadable state file is never permission to delete or move a file (14-02 must-have, REC-06); a recovery event recorded on disk survives a killed process (roadmap SC3); the app never silently loses data (phase goal)"
    status: failed
    reason: "When the state file is unreadable and the live store EXISTS (for example a half-restored store or a failed-migration store left by a kill), the open treats the state as fresh, and the pre-migration backup step creates a new backup named 'unknown' and then removes every other backup folder. The previous verified pre-migration backup, the only complete pre-migration copy, is deleted without any message. Not covered by the W3 guard (store-absent only) and not covered by any test. Deterministic by code reading; not executed."
    artifacts:
      - path: "drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift"
        issue: "prepareMigration (lines 84-85) calls ensureBackup with fromSchema 'unknown' (no schema marker when the state is unreadable) and existing nil (no lastBackup), so the backup is not reused and is not checked against the old one."
      - path: "drinkpulse/Domain/Persistence/PreMigrationBackup.swift"
        issue: "ensureBackup swaps the new folder in and calls removeOtherFolders(keeping: fromSchema) (line 58, function at line 147), which deletes the previous backup folder with no check that the state was readable."
      - path: "drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift"
        issue: "open() turns an unreadable state into StoreState() (fresh) when a live store exists; losesTrackOfCopies blocks only when the store is absent."
    missing:
      - "While the state file is unreadable, never delete an existing backup or recovery folder: keep the previous backup, add the new one under its own name, and prune only after a readable state confirms it. Alternatively, block as unknown whenever an unreadable state coexists with any backup or recovery folder (the same rule as W3, which is safer but less available). Owner chooses the trade-off."
      - "A test: store present, state file garbage, a previous backup folder present; after the open attempt the previous folder is byte-identical and nothing else is removed."
      - "Precondition for a real failure: a kill during the restore or migration window plus an undecodable state file. Likelihood is low, but the goal says 'can never'."
warnings:
  - "14-03 must-have (StartupErrorView holds no business branching): the view now calls StoreCopyExport.prepare and branches on it (StartupErrorView.swift, saveCopy button). No forbidden type is referenced and the branch only routes an event, so this is a wording drift, not a break. Move the preparation into ContainerLoader (a save-copy event) to restore the wording."
  - "W4 remainder: ROADMAP.md line 75 still shows the Phase 14 checkbox as '[ ]' although all five plans are executed and REC-01 to REC-16 are Complete."
  - "W5: SupportLinks.production has appStoreID nil, so Check for update is hidden in the shipped build (owner amendment 2026-12-11). Enable before release."
  - "W6: placeholder support address support@example.invalid cannot receive mail. Owner input pending. Release blocker."
  - "IN-01 and IN-02 remain open in 14-REVIEW-DISPOSITION.md (test without assertion; try? in StoreBootstrap.swift lines 102 and 114 without a reason comment)."
deferred:
  - truth: "Delete All Data also removes recovery snapshots and pre-migration backups (REC-14). Interim: a full store copy stays in PreMigrationBackups after Delete All Data until Phase 15."
    addressed_in: "Phase 15"
    evidence: "ROADMAP Phase 15 success criterion 5; REQUIREMENTS REC-14 unchecked; DeleteAllData.swift calls StoreBootstrap.clearRecoveredStores only."
human_verification: []
---

# Phase 14: Store recovery hardening: safety net, Re-verification Report

**Phase Goal:** Opening or migrating the store can never silently lose data: nothing moves the store aside automatically, every migration has a restorable backup, every recovery event survives a killed process, and the user sees a blocking screen with a clear next step.
**Verified:** 2026-12-19T20:53:34Z (after HEAD 59bdbcf7)
**Status:** gaps_found
**Re-verification:** Yes. Previous status human_needed (VERIFICATION of 87126cbc).

## Scope and Evidence Basis

- **Diff reviewed:** 87126cbc..59bdbcf7 (commits d08c0a0e, dfb90b57, 59bdbcf7). Code changes: `StoreOpenCoordinator.swift`, `StoreOpenCoordinator+Preflight.swift`, `StoreCopyExport.swift`, `ContainerLoader.swift`, `StartupErrorScreenModel.swift`, `StartupErrorView.swift`, `StartupErrorView+Previews.swift`, `UITestSeed+StoreFailure.swift` (DEBUG only), `Localizable.xcstrings`, and the matching tests. Docs: ROADMAP SC2 and SC4, UAT test 30, review disposition, architecture.md.
- **Test evidence (reported by the coordinator; not re-run by this verifier):**
  - New tests were run to fail first for the expected reason, then to pass.
  - Final coordinator code, iPhone 18 Pro simulator, iOS 27.3: `StoreOpenCoordinator*`, `StoreDiskUsage`, `StoreState`, `StoreBootstrap`, `StoreOpenFailure` suites passed.
  - Final screen and export code: `StoreCopyExportTests`, `ContainerLoaderTests`, `StartupErrorScreenModelTests`, and UI class `StartupErrorVariantsUITests` passed.
  - The 1542-function unit run was measured BEFORE the fixes and was not repeated. The full suite, including all UI tests, was not run (owner's choice). The unit pass is therefore established for the touched areas only.
  - `StartupErrorUITests` (the other UI class) was not re-run after the fixes. Its tests do not exercise Save a copy, so the change does not reach them.
  - Last Xcode build succeeded, 0 warnings in the log.
- **This verifier ran no build or test and edited no source.**
- **Diff reading:** I read every code hunk in the range. Test names were checked by grep. The blocking finding was traced by reading the code path; it was not executed.

## Verdicts on the Requested Items

### H1 (SC2 timing): RESOLVED

The owner chose option (a) on 2026-12-19: the backup is restored on the next launch, before any container opens. Code agrees: a `rollingBack` journal is finished first in `StoreOpenCoordinator.open()`, before any block check or open. ROADMAP SC2 is amended. UAT test 30 records the decision. ADR-0017 line 79 documents the timing. This item is no longer a human verification item.

### W3 (unreadable state file, store absent): CLOSED

- Fix: `losesTrackOfCopies(load)` runs in `open()` after the protected-data guard and before the state fallback. It blocks with `.unknown` (`failure(.unknown, state: nil)`) only when the state is unreadable, the live store is absent, and the backup root or the recovery root is non-empty (or cannot be listed). No file is touched.
- Tests: `unreadableState_absentStore_withBackup_isBlocked_andTouchesNothing` (asserts `.unknown`, no open call, identical snapshot) and `unreadableState_absentStore_withoutAnyCopy_opensAFreshStore`.
- Must-haves: the 14-02 truth (unreadable is pending-unknown, never permission to delete) is satisfied on this branch. The guard deletes nothing. The 14-04 edge "no store file, fresh store" still holds when no copy exists. The change to the case with copies on disk is deliberate policy and is recorded in architecture.md.
- Effect for the user: the blocking screen shows `unknown` with Retry, Email, Check for update (if an ID is set) and Share. Retry cannot change the file, so it blocks until the owner acts. This is a clear next step (contact the developer), not silent loss.

### WR-01 (silent failed export): CLOSED

- Fix path: the Save button calls `StoreCopyExport.prepare(items)`, which makes every temporary copy before the exporter opens. Failure sends `.exportFailed` (cleanup, message, announcement). The exporter result goes through `exportEvent(for:)`: `.success` with URLs and a count at least equal to the item count is `.exportFinished`; empty, short or `.failure` is `.exportFailed`. Cancellation still sends `.exportFinished` with no message, which is correct.
- Every failure path that the review named is now visible: copy creation failure, write failure, partial result and empty result. Temporary copies are removed on every path (`endExport` calls `cleanUp`). The live store and the backup are never touched on this path.
- Must-haves: the 14-03 truth "corruptFile -> Save a copy to Files" is unchanged in behaviour. The screen action table is unchanged.
- Tests: `prepare_copiesEveryItem`, `prepare_unreadableSource_isFalse`, `prepare_nothingToCopy_isFalse`, `exportFailed_showsAndAnnouncesTheFailure`, `exportFinished_afterAFailure_clearsTheMessage`, `exportFailed_isShownOnlyWhenTheStateSaysSo`, `exportEvent_finishedOnlyWhenEveryFileWasSaved`, and UI test `test_corrupt_failedSaveCopy_showsThatNothingWasSaved` (reported passing).
- Residual, informational: `prepare` copies on the main actor. Store files on a corrupt-store screen are small enough that this is acceptable.

### Does the diff break a must-have?

No must-have is broken by the W3 or WR-01 fixes. One literal wording drift (warning, below): the 14-03 view truth says the view "holds no business branching". The view now calls `StoreCopyExport.prepare` and branches on the result. I did not classify this as FAILED: the view references none of the forbidden types, and the branch only routes an event to the loader.

### Known deferred minor: unreadable state with the store PRESENT: BLOCKER

The owner asked for a judgment and warned against passing this item because it is listed as deferred. My judgment: it blocks the phase goal as written. Reasons:

1. **The code path is deterministic and reachable.** The W3 guard covers only the store-absent case. With the store present, `open()` builds a fresh `StoreState()` (`StoreOpenCoordinator.swift`). `prepareMigration` then takes `pendingReason == .stateUnreadable` and calls `ensureBackup(of:, fromSchema: "unknown", fromDigest:, existing: nil)` (`StoreOpenCoordinator+Preflight.swift` lines 84-85). The new copy is verified and swapped into `unknown`. Then `removeOtherFolders(keeping: "unknown")` (`PreMigrationBackup.swift` lines 58 and 147) deletes the previous backup folder. The previous backup is the only complete pre-migration copy.
2. **It needs two faults, but they are not exotic.** The state file must be undecodable (no shipped format change exists; this is corruption), and a kill must land in the restore window (main copied, `-wal` not yet) or the migration window (journal written, live store changed). Under that double fault the replacement is silent. Restore copies the main file before the `-wal`, so a kill in the window leaves a main-only store, and the new backup records that partial state as the pre-migration copy.
3. **Consequence:** pre-migration `-wal` content in the old backup is lost, the journal and failure marker are lost with the unreadable file, and the user sees nothing. This breaks SC3 ("a recovery event recorded on disk survives a killed process") on that path, and the 14-02 must-have that an unreadable state is never permission to delete a file.
4. **The goal is absolute.** "Can never silently lose data" does not allow a deterministic silent-loss path, however narrow. The phase already applied this rule to the sibling case (W3), so leaving the store-present case open is inconsistent.
5. **No later phase covers it.** The Phase 15 success criteria cover the recovery card, snapshot view, merge, onboarding consistency and Delete All Data. None mentions the state file or the backup swap.
6. **Gate (re-verification evidence rule):** this predates the fixes, but the flagged file `StoreOpenCoordinator+Preflight.swift` was git-modified after the prior verified timestamp (commit dfb90b57, 21:50 +01:00, after 21:25:43 +01:00). The blocker therefore blocks unconditionally, and the path is reproducible by reading.

Fix options for the owner to choose between: (a) never delete an existing backup folder while the state is unreadable (keep the previous folder, prune only after a readable state), which keeps the app openable; or (b) extend `losesTrackOfCopies` to any unreadable state with a backup or recovery folder present, which blocks as `unknown` and is safer but less available. Either needs a test with the store present, an unreadable state and a previous backup folder, asserting that the previous folder is byte-identical afterwards.

## Goal Achievement

### Roadmap Success Criteria

| # | Success criterion | Status | Evidence |
|---|-------------------|--------|----------|
| SC1 | No move-aside; corrupt store shows blocking screen with Save a copy; newer store says update the app; locked and low-space leave files untouched | VERIFIED | `recoverStore` is called only from `StoreRollback.run` (journal-active, live set differs from backup). Classify and the early exits perform no file action. WR-01 fix keeps and reports the save action. UAT 1, 2, 14, 21, 25, 26. |
| SC2 | Pre-migration copy; no migration if copy fails; on failed migration the backup is restored at the latest on the next launch, failed files kept as evidence, same build blocked, new build retries (as amended 2026-12-19) | VERIFIED on readable-state paths (H1 decided) | `ensureBackup` and `prepareMigration` (throws before open). Evidence and marker in `StoreRollback`. Same-build block in `checkBlocks`. Restore in `resumeRollback` before any open. Kill points tested (UAT 17). The double-fault path above also damages the backup; it is charged to SC3. |
| SC3 | A recovery event on disk survives a killed process and a failed second open; a snapshot with data is never deleted automatically; retention documented | FAILED on the store-present unreadable-state path (BLOCKER); VERIFIED on all readable-state paths | Journal saved before open; atomic state file; five kill points tested; retention rule in `RecoveryRetention`, ADR-0017 and architecture.md. The gap is the unreadable state with the store present (see gaps). |
| SC4 | Check for update (openURL), Email developer (mailto, no personal or health data), Share Diagnostic Details; no network request (as amended 2026-12-19) | VERIFIED with owner amendment | Check for update is hidden while `appStoreID` is nil (REC-15 amendment 2026-12-11; ROADMAP SC4 now says so). The address is a placeholder (W6). No network request in `drinkpulse/`. |
| SC5 | Documented retry policy per class; test proves peak extra disk within 4.5 x S and persistent within 3 x S | VERIFIED against the owner-amended bounds | `StoragePreflight` (4.5 x S, saturating). `StoreDiskUsageTests` (peak 4.5, persistent 3.0). UAT 10, 20, 21, 22. |

**Roadmap score:** 4 VERIFIED, 1 FAILED (SC3, one path), 0 UNCERTAIN.

### Must-have truths

64 truths across five plans. 63 VERIFIED. 1 FAILED: the 14-02 truth that an unreadable state file is never permission to delete or move a file (store-present variant). The 14-04 edge "no store file, fresh store" is unchanged for the case without copies on disk. The W3 fix is a deliberate policy change for the copies-on-disk case; it does not contradict any truth as written.

`behavior_unverified: 0`. Behaviour-dependent truths have named tests (`ContainerLoaderTests`, `StoreOpenCoordinatorFailureTests+Resume`, `StoreOpenCoordinatorEndToEndTests`, `PreMigrationBackupTests`, `StoreDiskUsageTests`), reported as passing in the scoped runs, except the FAILED path, which has no test.

### Requirements Coverage

Unchanged from the prior verification except REC-05 (H1 decided: SATISFIED with the owner-approved next-launch restore) and REC-06 (SATISFIED for readable state; the store-present unreadable-state path is the open gap). REC-01, REC-02, REC-03, REC-04, REC-11, REC-15, REC-16 unchanged. All nine phase IDs are declared by at least one plan; no orphans.

### Artifacts and Key Links

Artifacts: 34 of 34 present, unchanged (the three new files in the covered list are test or preview additions). Key links: 14 of 16 literal, with the two plan-01 links relocated to `StoreOpenCoordinator.swift` and `StoreOpenEnvironment.swift` by plan 14-04 (wiring confirmed).

### Behavioral Spot-Checks and Probes

Spot-checks: SKIPPED (no test or build run by this verifier). Probes: none declared or present (`scripts/*/tests/probe-*.sh` absent).

### Anti-Patterns

- `StartupErrorView.swift` (saveCopy button): business branch on `StoreCopyExport.prepare` (warning, above).
- `StoreBootstrap.swift` lines 102 and 114: `try?` without a reason comment (IN-02, open).
- `StoreBootstrapTests.swift` (`makeContainer_opensCleanStore`): no assertion (IN-01, open).
- `StoreCopyExport.prepare` and the copy path run on the main actor (informational).
- Compliance: no `print`, no network request, log lines use constant text or case names, no Swift file over 300 lines (only the `wc` total line matched the scan).
- UIKit in `ProtectedDataService.swift` and `PasteboardService.swift`: owner-approved use behind Services protocols (unchanged; recorded in ADR-0017 item 7).

## Warnings (no status change)

- **Business branch in the view (14-03 wording).** Move `prepare` into the loader as a save-copy event.
- **W4 checkbox.** `.planning/ROADMAP.md` line 75 still shows Phase 14 as `[ ]`.
- **W5.** Check for update is hidden in the shipped build (`appStoreID` nil). Enable before release.
- **W6.** Placeholder support address. Release blocker; owner input pending.
- **IN-01, IN-02.** Open in the review disposition.

## Human Verification Required

None. H1 is decided by the owner. The remaining items are a fix decision for the blocker and the pre-release items above.

## Gaps Summary

One BLOCKER: when the state file is unreadable and the live store exists, the open replaces the previous pre-migration backup with a new one and deletes the old folder, silently. Fix: the owner chooses option (a) or (b) above, then a test pins the previous backup. Until then the phase goal "can never silently lose data" is not achieved on that path.

Closed since the prior verification: W3 (store-absent variant), WR-01, H1 (owner decision), W4 for SC2 and SC4 wording.

---

_Verified: 2026-12-19 (re-verification after HEAD 59bdbcf7)_
_Verifier: Claude (gsd-verifier)_
