---
phase: quick-261205-fjy
plan: 01
subsystem: settings / health
tags: [delete-all-data, healthkit, swiftdata, audit-m1]
status: complete
requirements: [QUICK-261205-fjy]
key-files:
  created:
    - drinkpulse/Services/HealthBulkRemoval.swift
    - drinkpulse/Features/Settings/DeleteAllData.swift
    - drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift
    - drinkpulseTests/Features/Settings/DeleteAllDataTests.swift
    - drinkpulseTests/Features/Settings/DeleteAllDataTests+Failures.swift
    - drinkpulseTests/Services/HealthServiceBulkRemoveTests.swift
    - drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift
  modified:
    - drinkpulse/Services/HealthService.swift
    - drinkpulse/Features/Settings/Components/DataSection.swift
    - drinkpulse/Localizable.xcstrings
    - drinkpulseTests/Services/FakeHealthStore.swift
    - docs/architecture.md
    - docs/DEVLOG.md
    - .planning/AUDIT-BACKLOG-2026-11-30.md
    - .claude/context/current-focus.md
plan_head_before: dbec0ecd0a748a8c2b8d590cc42840df44823a8e
plan_head_after: d6b4fc29
actuals:
  commits: 4
  tasks: 3
---

# Quick 261205-fjy: Audit M1, Delete All Data

Delete All Data now removes Apple Health samples first, deletes per object and saves once in one do/catch (rollback on failure), clears the recovery snapshots only after the save, and tells the user about a store failure or about Health samples that could not be removed.

## Commits (local, nothing pushed)

| Hash | Content |
|------|---------|
| 7480181a | Task 1 tracer: `HealthBulkRemoval`, `HealthService.removeAllSamples(of:)`, `DeleteAllData`, `DeleteAllDataSection`, catalog keys, happy-path tests |
| 1fa06886 | Task 2: Health failure and store-failure tests, `FakeHealthStore` additions, per-object delete fix |
| c990cd66 | Task 3: `DeleteAllDataUITests` |
| d6b4fc29 | Docs: architecture, DEVLOG, audit backlog M1 done, current-focus |

The plan named two commits (code, docs); I made four (tracer, expansion, UI test, docs) to keep each task atomic. No attribution lines (AGENTS.md rule).

## Deviations

**1. [Rule 1 - Bug in the plan's design] `ModelContext.delete(model:where:)` is not pending.**
The plan assumed it stays pending until `save()` (the Apple doc says "during the next save operation"). Evidence (RunCodeSnippet on iOS 27.2 simulator): right after the call `hasChanges` is false and a second context already sees 0 rows, so `rollback()` cannot undo it. The first save-failure test failed on exactly this (second context saw 0 events). Per-object `delete(_:)` stays pending (`hasChanges` true, second context still sees rows, rollback restores them). `DeleteAllData` now fetches and deletes events and templates per object inside the same do/catch, still with no await before the save. Fixed in 1fa06886, documented in DEVLOG and a code comment. The doc/behaviour mismatch is worth knowing for any future `delete(model:)` use in the app.

**2. Tracer RED state not observed separately.** I wrote the tracer tests first but implemented the production types before the first build, so the "build fails on missing types" RED step was not run as its own build. Task 2 RED/GREEN cycle was real (the first run failed for the reason above).

**3. Commit count** (see above).

## Apple sources (AGENTS.md rule 5)

Read through Xcode MCP DocumentationSearch 2026-12-05: `ModelContext` overview, `save()`, `delete(_:)`, `delete(model:where:includeSubclasses:)`, `autosaveEnabled`, `hasChanges`, `rollback()`, `insert(_:)` (SwiftData); HealthKit `HKHealthStore.deleteObjects(of:predicate:)` semantics from the plan (HealthKitAdapter unchanged, no HealthKit API added). MCP gave no availability line for `rollback()` / `hasChanges`, so the developer.apple.com documentation JSON was read: both iOS 17.0+ (macOS 14.0, watchOS 10.0, visionOS 1.0), below the iOS 27.0 minimum, no `#available` gate. Skills were not used as a source.

## Build and tests (Xcode MCP, workspace for drinkpulse.xcodeproj)

- Destination: iPhone 18 Pro simulator, iOS 27.2 (active destination checked before running; device name read from the xcresult for both unit and UI runs).
- `BuildProject` (build-for-testing): succeeded, `GetBuildLog` severity warning: 0 entries.
- Final scoped unit run: 90 passed, 0 failed. Classes: `DeleteAllDataTests` (16, includes the Failures extension), `HealthServiceBulkRemoveTests` (12), `HealthServiceTests`, `HealthServiceRemoveSampleTests`, `HealthServiceOrderingTests`, `HealthServiceConcurrencyTests`, `HealthServiceUpdateTargetTests`, `HealthWriteHooksTests`, `StoreBootstrapTests`. xcresult: `/var/folders/7w/lfb0284j7w184q25rds409880000gn/T/ActionArtifacts/default/RunSomeTests/Test-drinkpulse-2026.12.05_11-29-51-+0100.xcresult`
- One UI class in its own run: `DeleteAllDataUITests` 1 passed. xcresult: `/var/folders/7w/lfb0284j7w184q25rds409880000gn/T/ActionArtifacts/default/RunSomeTests/Test-drinkpulse-2026.12.05_11-28-18-+0100.xcresult`. Production code did not change after this run (only docs afterwards), so it was not repeated.
- `RunAllTests` never started.

## Gates

- Optional-try: 0 in `DeleteAllData.swift` and `DeleteAllDataSection.swift`; `DataSection.swift` 4 to 2 (the two import readers, out of scope). `clearRecoveredStores` in DataSection 1 to 0; exactly 1 call in `DeleteAllData.swift`.
- Catalog `settings.data.deleteAll.` keys 2 to 6, JSON valid.
- 300-line find command: nothing. `DataSection.swift` 224 lines, `HealthService.swift` 218.
- Privacy: no network API, no `print`, logs carry counts and error type names only.
- `git diff` against the batch base: `HealthKitAdapter`, `HealthWriting`, `UITestSeed`, and everything under `Domain/` unchanged. No schema change.

## Coverage (not measured)

Coverage was not measured with xccov. Branch to test mapping:

- `removeAllSamples`: unavailable (BulkRemove unavailable test), notDetermined (neverPrompts), denied with linked (warnsWithoutDeleting), denied without link (isSilent), authorized all-success, partial failure, total failure, no sample, lookup fallback, lookup throws with no link, empty list, no event mutation.
- `deleteSample`: lookup ok, lookup throws with fallback (also `HealthServiceConcurrencyTests`), lookup throws without fallback (rethrow), delete throws.
- `DeleteAllData.run`: happy path, nil service, nil profile, hasChanges flush failure, save failure with rollback, Health denied, Health partial failure, notDetermined, store failure outranks warning, retry. The fetch-failure branch before the flush (catch of `context.fetch`) is not separately injected; it shares the do/catch exercised by the flush-failure test.
- `HealthBulkRemoval.needsUserWarning`: both disjuncts hit.

## Known stubs

None.

## Threat flags

None new. T-fjy-01..06 mitigated as planned (snapshots kept on failure, rollback, no prompt, counts-only logs, in-flight guard). T-fjy-07 accepted as planned.

## Residual risk and owner decisions

1. Under `-dp_uitest` the Health store is always authorized, so the error alert and the Health-warning alert are not driven through the real screen; their logic is pinned by unit tests only. Proposal: a hook-driven second UI test (launch argument forcing a failing save or a denied Health store). Not added unasked.
2. Known gap (accepted in the plan): a denied user whose events lost their cached `healthKitUUID` gets no warning.
3. Full suite: PROPOSED, RECOMMENDED. 3+ test classes affected, and the moved Settings section is also exercised by `SettingsUITests` and `AppVersionUITests`, which were deliberately not run. Owner decides: full suite, unit-only `drinkpulseTests`, or just `SettingsUITests` and `AppVersionUITests` in two separate single-UI-class runs.

## Living docs audit

Updated: `docs/architecture.md` (Services bulk removal, Settings Delete All Data row, `clearRecoveredStores(root:)` bullet), `docs/DEVLOG.md`, `.planning/AUDIT-BACKLOG-2026-11-30.md` (M1 row and Group 2 bullet), `.claude/context/current-focus.md`. No change needed: `README.md` (line 49 "delete all data" still accurate), `.planning/PROJECT.md`, `.planning/ROADMAP.md`, `docs/domain.md`, `.claude/context/open-questions.md` (Delete All Data is still the only code besides recovery touching RecoveredStores). `STATE.md` untouched.

## Self-Check: PASSED

Files created exist; commits 7480181a, 1fa06886, c990cd66, d6b4fc29 are on `main` in `git log`.
