---
phase: 14-store-recovery-hardening-safety-net
verified: 2026-12-19T20:25:43Z
status: human_needed
score: 4/5 roadmap success criteria verified (SC2 UNCERTAIN, owner decision); 0 must-have truths FAILED; 34/34 plan artifacts present and substantive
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
  - "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorFailureTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreOpenFailureTests.swift"
  - "drinkpulseTests/Domain/Persistence/StoreStateTests.swift"
  - "drinkpulseTests/Features/Shell/ContainerLoaderTests.swift"
  - "drinkpulseTests/Features/Shell/StartupErrorScreenModelTests.swift"
  - "drinkpulseTests/Services/FakePasteboard.swift"
  - "drinkpulseTests/Services/FakeProtectedData.swift"
  - "drinkpulseTests/Services/FakeStorageCapacity.swift"
  - "drinkpulseUITests/Features/Shell/StartupErrorUITests.swift"
  - "drinkpulseUITests/Features/Shell/StartupErrorVariantsUITests.swift"
covered_digest: "v4:sha256:d874ae1f15af521ed8e1d69bb8f14a8d881fa35bc034bff7cef74bbbdf6eebca"
behavior_unverified: 0
overrides_applied: 0
deferred:
  - truth: "Delete All Data also removes recovery snapshots and pre-migration backups (REC-14). Today it clears RecoveredStores only; the single pre-migration backup, a full copy of the store, stays after Delete All Data until Phase 15."
    addressed_in: "Phase 15"
    evidence: "ROADMAP Phase 15 success criterion 5: 'Delete All Data also removes recovery snapshots and pre-migration backups'; REQUIREMENTS REC-14 is unchecked; DeleteAllData.swift calls StoreBootstrap.clearRecoveredStores only."
human_verification:
  - test: "Decide the SC2 timing for a failed migration. Options: (a) accept the current behaviour (the backup is restored on the next launch, before any container opens) as meeting SC2, and amend ROADMAP SC2 to say so; (b) require the restore in the launch whose open failed, accepting the lingering-handle risk recorded in the 14-04 final review I2; (c) defer the decision to Phase 15 planning."
    expected: "Owner records one of (a), (b) or (c) in ADR-0017 and in the ROADMAP SC2 wording. No code change before the choice."
    why_human: "This is a contract-wording and data-safety trade-off. The current behaviour is documented in ADR-0017 (line 79) and in the 14-04 deviation list. The 14-05 reviewer explicitly left 'the deferred-restore wording' for owner judgment. UAT item 19 passed the automated next-process assertion, but its expectation text does not state timing, so this decision is not recorded there."
---

# Phase 14: Store recovery hardening: safety net, Verification Report

**Phase Goal:** Opening or migrating the store can never silently lose data: nothing moves the store aside automatically, every migration has a restorable backup, every recovery event survives a killed process, and the user sees a blocking screen with a clear next step.
**Verified:** 2026-12-19T20:25:43Z
**Status:** human_needed
**Re-verification:** No (no previous VERIFICATION.md; initial verification)
**HEAD at verification:** 87126cbc (working tree clean; the commits since the measured 544bda31 are docs-only)

## Verification Scope and Evidence Basis

- **Test evidence (orchestrator, measured today, 2026-12-19, iPhone 18 Pro simulator, iOS 27.3):** all drinkpulseTests unit suites, 1542 test functions (1960 cases), 0 failed, 0 skipped. BuildProject succeeded with no errors; warnings were not measured. No Swift file exceeds 300 lines (the one scan line that matched was the `wc` total).
- **Not run today:** UI tests (drinkpulseUITests), the full suite, xcodebuild, coverage. UI test results cited below come from the plan SUMMARY files and the owner's UAT, not from this session.
- **This verifier ran no build or test.** Behavioural evidence comes from (1) the orchestrator's unit run, (2) the existence of named tests (checked by grep), (3) code reading, and (4) owner device and simulator checks in 14-UAT.md (29 of 29 passed). Items 1 to 29 of 14-UAT.md are not repeated as human verification.
- **Apple API sources (AGENTS.md):** `fileExporter` completion semantics checked with Xcode DocumentationSearch on 2026-12-19. The other Apple API sources are recorded in ADR-0017 and were cited in the plans, not re-searched here.

## Goal Achievement

### Roadmap Success Criteria (Phase 14)

| # | Success criterion | Status | Evidence |
|---|-------------------|--------|----------|
| SC1 | Never moves the store aside; corrupt store shows blocking screen with Save a copy; newer store says update the app; locked and low-space leave every file untouched | VERIFIED | `StoreBootstrap.recoverStore` has one production caller, `StoreRollback.run`, which runs only on the journal-active failure path when the live set differs from the verified backup (`StoreOpenCoordinator+Failure.swift`). The classify path (`StoreOpenCoordinator.classify`) and the early exits (`checkBlocks`, `prepareMigration`, locked guard in `open()`) perform no file action. `StoreDiagnosis.classify` checks the version error first, then protected data, then corruption evidence. The screen actions (`StartupErrorScreenModel`) contain no set-aside or start-fresh action. Owner device checks: UAT 1, 2, 14, 21, 25, 26. |
| SC2 | Pre-migration copy of `.sqlite`, `-wal`, `-shm`; no migration if the copy fails; on failed migration the backup is put back, failed files kept as evidence, same build does not retry, new build retries on first launch | UNCERTAIN (human decision H1) | Copy, verify, swap and "no migration if copy fails" are verified (`PreMigrationBackup.ensureBackup`, `prepareMigration` throws before `open`; UAT 15, 23). Evidence folder, marker, same-build block and new-build retry are verified (`checkBlocks`, `StoreRollback`; UAT 16, 19, 24). Kill points finish once (`killDuringRollback_nextLaunchFinishesItExactlyOnce`, UAT 17). The backup is put back in the next process, before any container opens, not in the failing launch (`journalFailure` calls `StoreRollback.run(restoreNow: false)`; the restore runs in `resumeRollback` at the next launch). In the failing launch the live store is absent and the screen is the blocked `migrationFailed` screen. No data is lost: backup and evidence both stay on disk. The timing is documented (ADR-0017 line 79; 14-04 deviation 4), but it is not the literal SC2 wording, so the owner decides (see H1). |
| SC3 | Recovery event survives a killed process and a failed second open; snapshot with data never deleted automatically; retention rule documented | VERIFIED (see W9) | Journal is saved before `env.open()`, and rollback saves `rollingBack` before the evidence move (`StoreRollback.run`). State file is written atomically (`StoreStateFile`, `data.write(options: .atomic)`). Five kill points are tested (UAT 17). `RecoveryRetention.isDeletable`: evidence goes only after a successful open on a different build; a snapshot only when `handledAt + 30 days` has passed; a missing or undecodable manifest reads as a snapshot and is kept. Trim removed (`recoverStore` never deletes older folders). Retention rule documented in ADR-0017 and `docs/architecture.md`. |
| SC4 | Blocking screen offers Check for update (openURL), Email the developer (mailto with no personal or health data), and Share Diagnostic Details; app makes no network request | VERIFIED with owner amendment (W5, W6) | `SupportLinks.updateURL` is nil while `appStoreID` is nil, and the shipped `SupportLinks.production` has `appStoreID: nil`, so the button is hidden in the shipped build. This is the owner's REC-15 amendment of 2026-12-11 (REQUIREMENTS.md line 38); ROADMAP SC4 still carries the original wording (W4). `mailURL` is built with `URLComponents`; the address is a placeholder (W6). Diagnostics text uses enum names and buckets only (`StartupDiagnostics+Text.swift`). No `URLSession`, `URLRequest` or socket in `drinkpulse/`; the only `URL(string:)` hits are the pre-existing Settings links. UAT 24 to 28. |
| SC5 | Each failure class has a retry policy; test proves peak extra disk within 4.5 x S and persistent within 3 x S | VERIFIED against the owner-amended bounds | `StoragePreflight.requiredBytes` = max(4.5 x S, 50 MB), saturating. `StoreDiskUsageTests`: `peakBound = 4.5`, `persistentBound = 3.0`, with successful, unchanged-failed, changed-failed and three-retry cases. Unit run passed today. Owner accepted the amended bounds and the sampled measurement (UAT 10, 20). Retry policy per class: `StartupError` (`allowsManualRetry`, `autoRetryTrigger`), `ContainerLoader`, and the screen action table (UAT 21, 22). The measurement counts store-directory files only (ADR-0017 item 6, I2). |

**Roadmap score:** 4 VERIFIED, 1 UNCERTAIN (SC2), 0 FAILED.

### Must-have truths by plan (64 truths across five plans)

No truth is FAILED. Truths are grouped by plan with the evidence used.

| Plan | Truths | Evidence basis | Status |
|------|--------|----------------|--------|
| 14-01 (diagnose, never move) | 13 | Classifier order and D-02 preconditions read in `StoreDiagnosis.classify`; probe path opens read-only through `StoreMetadataReader` with a `.plain` target (`StoreProbe.run` passes no target, default `.plain(url)`); trim removed; typed `StartupError` with retry policy; named tests in `StoreDiagnosisTests`, `StartupErrorTests`, `StoreOpenFailureTests`; UAT 1 to 4. | VERIFIED. Deviation: `QuiescentStoreReader` (digest and backup `quick_check`, not the classifier probe) uses `immutable=1` with `SQLITE_OPEN_URI` only when `-wal` is absent or empty, so no WAL content is skipped. The literal D-01 wording ("never with the URI flag") does not describe that reader; the intent holds. Info I1. |
| 14-02 (state, backup, retention, preflight) | 17 | `StoreState`/`StoreStateFile` atomic; `ensureBackup` copy, verify, swap, reuse, remove older folders only after success; `isIdentical` compares main and `-wal` only (`-shm` ignored, reason in code comment; the plan says every file); manifest and retention rules; preflight 4.5 x S after the owner's 2026-12-13 amendment (the plan text still says 3 x S); export via temp copies only (`StoreCopyExport`); named tests in `PreMigrationBackupTests`, `StoragePreflightTests`, `RecoveryRetentionTests`, `StoreStateTests`; UAT 6 to 10. | VERIFIED with two documented deviations (see I2 and I3). |
| 14-03 (blocking screen, loader, wiring) | 13 | D-09 action table (`StartupErrorScreenModel`, lines 81 to 85); `ContainerLoader` single-flight, locked waiter cancelled on manual retry, foreground retry for low space, Retry disabled in flight; `StartupErrorView` takes model and `onEvent` only; named tests `overlappingLoads_openOnce`, `locked_manualRetry_cancelsWaiter_laterSignalDoesNotOpen`, `lowSpace_reopensOnlyOnReturnToActive`, `retryWhileRetrying_isIgnored`, `automaticAttempt_marksRetrying_andIgnoresManualRetry`; per-variant UI test files exist; UAT 13, 21, 22, 27, 28. | VERIFIED. Check for update conditional on App Store ID (W5). |
| 14-04 (open coordinator, rollback) | 14 | Pipeline order in `StoreOpenCoordinator.open()`: protected data, state load, rollback resume, block checks, pending check, preflight, backup, journal save, open; success writes marker and clears journal in one save; completed-migration guard; `RollbackGate` allows one restructuring per process; kill points tested; `StoreBootstrap.makeContainer` routes through the coordinator. Restore deferred to the next process (I2 of the final review; H1). | VERIFIED except the SC2 timing (H1). Two plan key links name `StoreBootstrap` for logic that 14-04 moved to the coordinator (I4). |
| 14-05 (real-file e2e, disk proof, docs) | 7 | `StoreOpenCoordinatorEndToEndTests` (real V1 migration, rollback, same-build block, new-build retry); `StoreDiskUsageTests` (bounds 4.5 and 3.0); ADR-0017 exists with status Accepted; `docs/architecture.md` describes the safety net as built (lines 539 to 590); REQUIREMENTS.md amendments recorded; ROADMAP SC5 amended. The plan-level "backup restored" truth predates the deferred restore (14-05 ruling 1). | VERIFIED. ROADMAP SC4 and the Phase 14 checkbox are not updated (W4). The sampled-measurement limit is a `backstop` truth, disclosed in ADR-0017 item 6 and accepted through UAT 20 (I2). |

**Must-have score:** 64 truths, 0 FAILED, 0 PRESENT_BEHAVIOR_UNVERIFIED. Every behaviour-dependent truth I checked has a named test (`ContainerLoaderTests`, `StoreOpenCoordinatorFailureTests+Resume`, `StoreOpenCoordinatorEndToEndTests`, `PreMigrationBackupTests`, `StoreDiskUsageTests`). Those tests are part of the orchestrator's passing unit run. They were not run individually by this verifier.

### Deferred Items

Items not yet met, addressed in a later milestone phase. These do not change the status.

| # | Item | Addressed In | Evidence |
|---|------|--------------|----------|
| 1 | Delete All Data also clears pre-migration backups (REC-14). Interim: a full store copy stays in `PreMigrationBackups` after Delete All Data until Phase 15 ships. Phase 14 `clearRecoveredStores` covers `RecoveredStores` only. | Phase 15 | ROADMAP Phase 15 SC5; REQUIREMENTS REC-14 unchecked; `DeleteAllData.swift` line 67. |

The owner should know about the interim exposure: it exists only after a pending migration has created a backup.

### Requirements Coverage

Every ID declared in the plan frontmatter (union of the five plans) is in the Phase 14 traceability rows. No orphaned requirement: the nine IDs in the phase requirement list are all declared by at least one plan.

| Requirement | Source Plans | Description (short) | Status | Evidence |
|-------------|--------------|---------------------|--------|----------|
| REC-01 | 14-01, 14-05 | Never move the store aside; corrupt screen with Save a copy | SATISFIED | SC1 evidence; REQUIREMENTS line 22 (amended per D-14). |
| REC-02 | 14-01 | Newer-store file untouched; update message | SATISFIED | `StoreDiagnosis.classify` first branch; UAT 1. |
| REC-03 | 14-01, 14-03, 14-04 | Locked or low-space never modifies the store | SATISFIED | Locked guard before any read or write; `StartupErrorScreenModel` locked and low-space variants; UAT 14, 25. |
| REC-04 | 14-02, 14-04, 14-05 | Full file-set backup before migration; no migration if copy fails | SATISFIED | `ensureBackup` and `prepareMigration`; UAT 15, 23; E2E tests. |
| REC-05 | 14-02, 14-04, 14-05 | Failed migration: backup back, evidence kept, same build blocked, new build retries | SATISFIED with H1 (timing) | `journalFailure`, `StoreRollback`, `checkBlocks`; UAT 16, 19, 24. |
| REC-06 | 14-02, 14-04, 14-05 | Recovery state on disk survives killed process | SATISFIED | Atomic `StoreState`; journal before open; UAT 17. Edge W3 noted. |
| REC-11 | 14-01, 14-02, 14-05 | Data-bearing snapshot never auto-deleted; retention documented | SATISFIED | `RecoveryRetention`, manifest rules, ADR-0017, architecture.md; UAT 5, 9. |
| REC-15 | 14-03, 14-05 | Check for update, Email developer (mailto), Share diagnostics; no network | SATISFIED per owner amendment 2026-12-11 | Update hidden while App Store ID is nil (W5); placeholder address (W6); UAT 21, 26 to 28. |
| REC-16 | 14-02, 14-03, 14-04, 14-05 | Retry policy per class; disk bounds proven | SATISFIED per owner-amended bounds (2026-12-13) | Preflight 4.5 x S; `StoreDiskUsageTests` (3 x S persistent); UAT 10, 20, 21. REQUIREMENTS line 40 records the amendment. |

### Required Artifacts (verify.artifacts, all five plans)

| Plan | Result | Notes |
|------|--------|-------|
| 14-01 | 8 of 8 exist, no issues | `StartupError.swift`, `StartupDiagnostics.swift`, `StoreDiagnosis.swift`, `StoreProbe.swift`, `StoreMetadataReader.swift`, `ProtectedDataService.swift`, two test files. |
| 14-02 | 10 of 10 exist, no issues | State, backup, manifest, retention, preflight, export, capacity service. |
| 14-03 | 7 of 7 exist, no issues | Screen model, loader, diagnostics text, support links, view, debug hooks, variant UI tests. |
| 14-04 | 5 of 5 exist, no issues | Coordinator, environment, preflight, failure, rollback. |
| 14-05 | 4 of 4 exist, no issues | E2E tests, throwing fixture, disk test, ADR-0017. |

Level 3 (wired) and Level 4 (data flows) were checked by reading the code. The loader is created in `drinkpulseApp.swift`, its `open` closure calls `StoreBootstrap.makeContainer` with `SystemProtectedData`, and `SystemStorageCapacity` and `StoreProbe` supply real values. The UI-test seed (`UITestSeed`, `UITestSeed+StoreFailure`) is gated by `#if DEBUG` and `-dp_uitest`; the non-DEBUG branch sets `isActive = false`.

### Key Link Verification (verify.key-links, literal result)

| Plan | Result | Detail |
|------|--------|--------|
| 14-01 | 1 of 3 literal | Two links name `StoreBootstrap.swift` for `StoreDiagnosis.classify` and `protectedData.isAvailable`. Plan 14-04 moved both: `StoreOpenCoordinator.swift:97` calls `StoreDiagnosis.classify`; `StoreOpenEnvironment.swift:62` reads `protectedData.isAvailable`. Wiring confirmed, path changed. |
| 14-02 | 3 of 3 | Backup to file set, retention to manifest, preflight to capacity service. |
| 14-03 | 4 of 4 | App to loader, app to view, loader to protected-data waiter, screen model to diagnostics text. |
| 14-04 | 4 of 4 | Bootstrap to coordinator, preflight to backup, rollback to recover-store, coordinator to state-file save. |
| 14-05 | 2 of 2 | E2E tests to coordinator; disk test to file-set operations. |

### Behavioral Spot-Checks

SKIPPED. The task forbids any test run or build in this session. Behavioural evidence is the orchestrator's unit run today plus the named tests listed above, and UAT for device behaviour.

### Probe Execution

No probe scripts. `find scripts -path '*/tests/probe-*.sh'` returned nothing, and no probe is declared in the phase plans.

### Anti-Patterns and Findings

| Location | Finding | Severity | Notes |
|----------|---------|----------|-------|
| `drinkpulse/Features/Shell/StartupErrorView.swift` (`.fileExporter` closure) | WR-01: the `Result` of the export is discarded (`{ _ in onEvent(.exportFinished) }`). A failed copy gives no feedback. | WARNING | Judgment below. |
| `drinkpulse/Domain/Persistence/StoreBootstrap.swift:114` | `try?` in `clearRecoveredStores` has no reason comment. `DeleteAllData` reports `.deleted` even if the folder removal fails (review IN-02; Phase 15 owns the behaviour). | INFO | AGENTS.md requires a reason comment. |
| `drinkpulse/Domain/Persistence/StoreBootstrap.swift:102` | `try?` in `recoverStore` rollback has a nearby comment about when to remove, not why failure is harmless (review IN-02). | INFO | |
| `drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift` (`makeContainer_opensCleanStore`) | No assertion; uses the test seam (review IN-01). | INFO | Low value, not a coverage hole. |
| `drinkpulse/Features/Shell/SupportLinks.swift` | Placeholder address `support@example.invalid` in `SupportLinks.production` (intentional, owner input pending). | WARNING (release blocker) | W6. |
| `drinkpulse/Domain/Persistence/StoreStateFile.swift` and `StoreOpenCoordinator.open()` | Undecodable state file is treated as fresh state, which can ignore a `rollingBack` journal (W3). | WARNING | Reading only; no test covers it. |
| `drinkpulse/Features/Shell/RootShellView.swift:257` | `try!` inside `#Preview`. | none | Allowed (previews only). |

Compliance checks that passed: no `print` in the phase files; no `URLSession`, `URLRequest` or socket in `drinkpulse/`; log lines carry constant text, enum case names or booleans (`StoreOpenCoordinator.classify` logs `kind.caseName` and `diagnosis.caseName` only); no Swift file over 300 lines. UIKit: `ProtectedDataService.swift` and `PasteboardService.swift` import UIKit outside the three ADR areas. The owner accepted the API use behind a Services protocol (RESEARCH A8, 2026-12-11; 14-03 Task 1 for `UIPasteboard`) and ADR-0017 item 7 records the rationale. The approval is on record, so this is not a finding.

**WR-01 judgment (requested by orchestrator).** WR-01 does not break a must-have or SC1 as written, but it weakens the "clear next step" for one failure case. Reasoning:

1. The must-have for `corruptFile` requires that "Save a copy to Files" is present and wired. It is: the `fileExporter` modifier, `StoreCopyExport` temp copies and `exportFinished` cleanup. The happy path was device-verified (UAT 26).
2. SC1 requires that the user is "let[] to save a copy to Files". The capability exists and works on the happy path. The defect is the missing failure feedback.
3. Apple's documentation (fileExporter, checked 2026-12-19) says `onCompletion` is invoked "when the operation has succeeded or failed". It does not say the system shows a failure alert. The review's concern is therefore real, and the code cannot assume the system reports the failure.
4. No data-loss path: the export never touches the live store or the backup. It writes temp copies in one folder, and `exportFinished` (and the cancellation path) still runs `StoreCopyExport.cleanUp`. No store file is moved or deleted by this path.
5. Verdict: WARNING, not BLOCKER. Fix per the review (add an `exportFailed` event and a message, with a `ContainerLoaderTests` case) before release.

## Requirement and Must-Have Gaps

None are BLOCKER.

## Human Verification Required

### 1. SC2 timing for a failed migration (H1)

**Test:** Decide the SC2 timing. Options: (a) accept the next-launch restore (current behaviour, ADR-0017 line 79) as meeting SC2, and amend ROADMAP SC2 to say so; (b) require the restore in the launch whose open failed, accepting the lingering-handle risk recorded in the 14-04 final review I2 (a SQLite handle may delete the restored `-wal` by name on close); (c) defer to Phase 15 planning.
**Expected:** The owner records (a), (b) or (c) in ADR-0017 and the ROADMAP SC2 wording. No code change before the choice.
**Why human:** A contract-wording and data-safety trade-off. The 14-05 reviewer left "the deferred-restore wording" for owner judgment. UAT item 19 passed the automated next-process assertion, but its expectation text does not state timing, so the decision is not recorded there.

## Warnings (no status change; resolve before release)

- **W1 (WR-01), silent export failure.** See judgment above.
- **W3, unreadable state file with an absent store can drop a rollback.** `StoreStateFile.load` returns `.unreadable` for an undecodable file (`StoreStateFile.swift` lines 29 to 37). `open()` then starts from `StoreState()`, so a `rollingBack` journal in that file is never resumed. `prepareMigration` returns early when the store file is absent (`guard env.ops.exists(env.storeURL) else { return false }`), so the app opens a fresh empty store, and `finishSuccess` overwrites the unreadable state file. The backup and evidence folders stay on disk, so no data is deleted, but the user sees an empty app and the record is gone. Trigger: an undecodable state file plus an absent live store, which is narrow. No coordinator test covers it (the only unreadable-state test is `StoreStateTests.pending_stateUnreadable_isStateUnreadable`). This comes from code reading and was not executed. Suggested fix: treat unreadable state with an absent store as blocked (`unknown`), and add a test.
- **W4, living-doc drift.** ROADMAP SC4 still says the screen "offers Check for update", while REQUIREMENTS REC-15 carries the owner amendment. ROADMAP SC2 needs the H1 outcome. The Phase 14 checkbox at ROADMAP.md line 75 is still `[ ]` although all five plans are checked and REC-01 to REC-16 are marked Complete. Update after H1 is decided.
- **W5, Check for update is hidden in the shipped build.** `SupportLinks.production` has `appStoreID: nil`. This is the owner's amendment, but the button must be enabled before release, or the screen offers no update path.
- **W6, placeholder support address.** `support@example.invalid` (reserved `.invalid` TLD) cannot receive mail. "Email the developer" must not ship with it. Owner input pending (RESEARCH open question (a)).
- **W9, latest-only evidence.** `StoreRollback.removeOlderEvidence` deletes an earlier evidence folder when a later rollback creates a new one. REC-16 mandates "only the latest failed copy kept", so this follows the requirement. It does mean the first failure's evidence does not survive a later failed open; the marker and journal do.

## Informational

- **I1.** The `immutable=1` URI path in `QuiescentStoreReader` (digest and backup `quick_check`) is guarded to empty or absent `-wal`. The classifier probes (`StoreProbe`) use the plain read-only target. The literal D-01 wording is therefore met for the classifier and intent-met for the digest reader.
- **I2.** `PreMigrationBackup.isIdentical` ignores `-shm` (code comment: it holds no data and SQLite rewrites it). The plan says every file is compared. The effect is that a differing `-shm` alone is treated as identical; data is still byte-equal in the files that carry it.
- **I3.** Preflight and disk bounds are 4.5 x S and 3 x S (owner amendment 2026-12-13). The plan frontmatter still says 3 x S and 2 x S in places. Plans are frozen; the amendment is recorded in REQUIREMENTS line 40 and ADR-0017.
- **I4.** Plan 14-01 key links name `StoreBootstrap` for logic moved to the coordinator in 14-04 (see Key Link table).
- **I5.** The disk-usage proof samples the store directory only and does not count SQLite-internal temp files (ADR-0017 item 6). The owner accepted the sampled measurement through UAT 20.
- **I6.** Device checks used a forced `migrationFailed` marker (UAT 24) and a debug hook for corrupt, locked and cannot-open variants. A real failed migration on a device was not exercised; the rollback path is covered by simulator tests on real files (E2E).

## Gaps Summary

No BLOCKER. Phase 14 delivers the safety net as the goal describes: no automatic move-aside (SC1, verified), a pre-migration backup that blocks migration when it fails (SC2, partly), recovery state on disk (SC3, verified), the blocking screen with its actions (SC4, verified under the owner's App Store ID amendment), and disk and retry policy with tests (SC5, verified under the owner's amended bounds).

Status is `human_needed` because of one decision: whether the next-launch restore meets SC2's wording (H1). Warnings W1, W3, W4, W5 and W6 must be handled before release. Deferred item: REC-14 (Phase 15).

---

_Verified: 2026-12-19T20:25:43Z_
_Verifier: Claude (gsd-verifier)_
