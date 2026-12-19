---
phase: 14-store-recovery-hardening-safety-net
reviewed: 2026-12-19T00:00:00Z
depth: quick
files_reviewed: 75
files_reviewed_list:
  - drinkpulse/Domain/Persistence/BuildIdentity.swift
  - drinkpulse/Domain/Persistence/CurrentSchemaDigest.swift
  - drinkpulse/Domain/Persistence/FileProtection.swift
  - drinkpulse/Domain/Persistence/MigrationPlan.swift
  - drinkpulse/Domain/Persistence/PreMigrationBackup.swift
  - drinkpulse/Domain/Persistence/QuiescentStoreReader.swift
  - drinkpulse/Domain/Persistence/RecoveryManifest.swift
  - drinkpulse/Domain/Persistence/RecoveryRetention.swift
  - drinkpulse/Domain/Persistence/StartupDiagnostics.swift
  - drinkpulse/Domain/Persistence/StartupDiagnostics+Text.swift
  - drinkpulse/Domain/Persistence/StartupError.swift
  - drinkpulse/Domain/Persistence/StoragePreflight.swift
  - drinkpulse/Domain/Persistence/StoreBootstrap.swift
  - drinkpulse/Domain/Persistence/StoreCopyExport.swift
  - drinkpulse/Domain/Persistence/StoreDiagnosis.swift
  - drinkpulse/Domain/Persistence/StoreFileSet.swift
  - drinkpulse/Domain/Persistence/StoreMetadataReader.swift
  - drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift
  - drinkpulse/Domain/Persistence/StoreOpenCoordinator+Failure.swift
  - drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift
  - drinkpulse/Domain/Persistence/StoreOpenEnvironment.swift
  - drinkpulse/Domain/Persistence/StoreProbe.swift
  - drinkpulse/Domain/Persistence/StoreRollback.swift
  - drinkpulse/Domain/Persistence/StoreState.swift
  - drinkpulse/Domain/Persistence/StoreStateFile.swift
  - drinkpulse/drinkpulseApp.swift
  - drinkpulse/Features/Shell/ContainerLoader.swift
  - drinkpulse/Features/Shell/StartupErrorScreenModel.swift
  - drinkpulse/Features/Shell/StartupErrorView.swift
  - drinkpulse/Features/Shell/StartupErrorView+Previews.swift
  - drinkpulse/Features/Shell/SupportLinks.swift
  - drinkpulse/Services/PasteboardService.swift
  - drinkpulse/Services/ProtectedDataService.swift
  - drinkpulse/Services/StorageCapacityService.swift
  - drinkpulse/UITestSeed.swift
  - drinkpulse/UITestSeed+StoreFailure.swift
  - drinkpulseTests/Domain/Persistence/ (all 34 phase-14 test files, pattern-scanned only)
  - drinkpulseTests/Features/Shell/ContainerLoaderTests.swift
  - drinkpulseTests/Features/Shell/ContainerLoaderTests+ScreenEvents.swift
  - drinkpulseTests/Features/Shell/StartupErrorScreenModelTests.swift
  - drinkpulseTests/Services/FakePasteboard.swift
  - drinkpulseTests/Services/FakeProtectedData.swift
  - drinkpulseTests/Services/FakeStorageCapacity.swift
  - drinkpulseUITests/Features/Shell/StartupErrorUITests.swift
  - drinkpulseUITests/Features/Shell/StartupErrorVariantsUITests.swift
findings:
  critical: 0
  warning: 1
  info: 2
  total: 3
status: issues_found
---

# Phase 14: Code Review Report

**Reviewed:** 2026-12-19
**Depth:** quick (pattern scan plus a full read of the 35 production files, because the phase is safety-critical)
**Files Reviewed:** 75 (the list above groups the test files)
**Status:** issues_found

## Summary

All 35 production files were read in full. The test files were pattern-scanned only (assertion-free tests, sleeps, `print`). The rules from AGENTS.md hold in production code:

- No `print`, `try!` or force-unwrap.
- No network call. `SupportLinks` builds `mailto:` and App Store URLs and hands them to `openURL`.
- Every log line carries constant text, enum case names or booleans. No path, size, date or error description reaches a log, a diagnostics string or the mail body.
- Every typed error is caught or surfaced.
- No file is over 300 lines (largest: `UITestSeed.swift`, 298).
- All `startup.error.*` localization keys exist in `Localizable.xcstrings`.

I traced these paths and found no data-loss path:

- Rollback resume after a kill at each step.
- The deferred restore, with the `RollbackGate` blocking a second restructure in the same process.
- Backup reuse and swap.
- The completed-migration guard.
- The out-of-space retry accounting.
- The locked and unlock waiter in `ContainerLoader`.

Deferred minors and owner decisions from the 14-0x SUMMARY files were not re-reported. These include:

- The unreadable state file case.
- The weak locked-retry test.
- `retryFailedAgain` never clearing.
- The `QuiescentStoreReader` read while a container is open.
- The one-retry-per-build block, which still blocks after the user frees space (D-07).
- The placeholder support address.

## Warnings

### WR-01: "Save a copy" ignores the export result, so a failed rescue export is silent

**File:** `drinkpulse/Features/Shell/StartupErrorView.swift:36`
**Issue:** `.fileExporter(isPresented:items:) { _ in onEvent(.exportFinished) }` discards the `Result<[URL], Error>` (the closure parameter is `_`). `exportFinished` then deletes the temp copies in `ContainerLoader.handle`. "Save a copy" is the primary and only data-rescue action on the `corruptFile` screen. If `makeCopy()` throws (disk full, file vanished) or the write to the chosen destination fails, the app does nothing visible. It does not log, does not announce and does not show `retryFailedAgain`-style feedback. The user can believe the file was saved. I cannot confirm whether the system exporter shows its own alert for every failure, so the app cannot rely on it.
**Fix:**
```swift
.fileExporter(isPresented: $isExporting, items: model.exportItems) { result in
    if case .failure = result { onEvent(.exportFailed) }   // new event: announce and show a message
    onEvent(.exportFinished)
} onCancellation: {
    onEvent(.exportFinished)
}
```
Add `exportFailed` to `StartupErrorEvent` and a `StartupErrorScreenState.exportFailed` flag. Render a line from `StartupErrorScreenModel`, announce it like `stillCouldntOpenText`, and cover it with a `ContainerLoaderTests` case. Log the case name only, never the error description.

## Info

### IN-01: `makeContainer_opensCleanStore` has no assertion and uses the test seam

**File:** `drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift:24-31`
**Issue:** The test only asserts that nothing throws, and touches `mainContext` with `_ =`. It calls `StoreBootstrap.makeTestContainer`, not the production `makeContainer` path. It proves no behaviour of the coordinator pipeline: no marker written, no journal left, no backup for a fresh store. The pipeline is covered by `StoreOpenCoordinatorTests` and the E2E tests, so this is a low-value test, not a coverage hole.
**Fix:** Either delete it, or assert the outcome that matters:
```swift
#expect(FileManager.default.fileExists(atPath: StoreStateFile.url(forStore: url).path))
```
Run it through the real pipeline (see the existing `StoreBootstrap+TestRoots` helper).

### IN-02: Two `try?` in `StoreBootstrap` lack the required reason comment

**File:** `drinkpulse/Domain/Persistence/StoreBootstrap.swift:102` and `:114`
**Issue:** AGENTS.md says a `try?` is allowed only when a comment says why the failure is ignorable. Line 102 (`try? fm.removeItem(at: destination)`) has a nearby comment about when to remove, but not why a failed removal is harmless. Line 114 (`clearRecoveredStores`) has none. Both lines predate phase 14 (git blame: 2026-06-03 and 2026-11-10), but phase 14 touched the file and calls `recoverStore` from `StoreRollback`. Line 114 also means `DeleteAllData` reports `.deleted` even if the recovery folder could not be removed. Phase 15 owns that cleanup, so this is only a comment and logging gap here.
**Fix:** Add a one-line reason at each site, for example: `// Best effort: an empty folder left behind is harmless and removed by the next prune.` For line 114, log failure with a constant message or return a Bool, so Phase 15's Delete All Data can report an incomplete wipe.

---

_Reviewed: 2026-12-19_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: quick_
