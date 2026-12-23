---
phase: 15-store-recovery-restore-and-surfacing
plan: 03
subsystem: ui
tags: [swiftui, swiftdata, recovery, restore, merge, export, accessibility]

requires:
  - phase: 15-store-recovery-restore-and-surfacing
    provides: RecoveredRecords, RecoveredCopyCatalog, RecoveredCopyReader, RecoveredCopyLoader, RecoveredScratch (15-01); the app without a profile (15-02)
  - phase: 14-store-recovery-hardening-safety-net
    provides: RecoveryManifest, RecoveryRetention, StoreCopyExport
provides:
  - MergePlan.make, the one pure function behind the preview and the restore
  - RestoreMerge.apply, an additive restore with one save and a rollback
  - RecoveredDataModel in the shell, available as the environment value recoveredData
  - RecoveredDataView, one screen for preview, summary, loading and the unreadable copy
  - Recovered Data section and quiet row in Settings
  - Launch argument -dp_uitest_recovery (readable, unreadable, several, handled, empty)
affects: [15-04, 15-05, 15.1]

actuals:
  tokens: 55018
  tasks: 4
  commits: 11

plan_head_before: 7994283eda9f9743d41daca7dc1a6a3fb219a5f7
plan_head_after: 00df49629aee4a48bd4e10224593dd5415ffb4a5

tech-stack:
  added: []
  patterns:
    - "Preview and write share one plan function; the write makes the plan again on fresh data"
    - "A long operation belongs to a model above the screens, so leaving the screen does not stop it"
    - "navigationDestination on the Form, outside the rows, so the screen survives the end of its row"

key-files:
  created:
    - drinkpulse/Domain/DataTransfer/MergePlan.swift
    - drinkpulse/Domain/DataTransfer/CurrentData.swift
    - drinkpulse/Domain/DataTransfer/RestoreMerge.swift
    - drinkpulse/Features/Recovery/RecoveredDataModel.swift
    - drinkpulse/Features/Recovery/RecoveredDataView.swift
    - drinkpulse/Features/Recovery/RecoveredDataText.swift
    - drinkpulse/Features/Settings/Components/RecoveredDataSection.swift
    - drinkpulse/UITestSeed+Recovery.swift
    - drinkpulseUITests/Features/Recovery/RecoveredDataUITests.swift
  modified:
    - drinkpulse/Domain/DataTransfer/BackupExport.swift
    - drinkpulse/Features/Settings/SettingsView.swift
    - drinkpulse/Features/Settings/Components/DataSection.swift
    - drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift
    - drinkpulse/Features/Shell/ShellEnvironment.swift
    - docs/architecture.md
    - docs/domain.md

key-decisions:
  - "The content match runs only for uuids in RecoveredRecords.assignedIdentity; it covers drinks and templates of the first schema"
  - "Only a saved restore, a complete export or Dismiss marks a copy as handled; for an unreadable copy every store file must be saved"
  - "The recovery model lives in the shell and owns a running restore"
  - "Delete Recovered Data uses dpDeniedText, because the red of the system fails the contrast audit"

requirements-completed: [REC-08, REC-10]

coverage:
  - id: D1
    description: "Restore adds only missing drinks, templates and a missing profile, changes nothing in the app, and a second restore adds nothing"
    requirement: "REC-09"
    verification:
      - kind: unit
        ref: "MergePlanTests, RestoreMergeTests"
        status: pass
      - kind: automated_ui
        ref: "RecoveredDataUITests.test_settings_restoreFromACopy_showsSummary_andLeavesAQuietRow, test_secondRestore_offersNothingNew"
        status: pass
    human_judgment: false
  - id: D2
    description: "Preview with drinks, dates, profile, new, existing and rejected counts before anything is changed"
    requirement: "REC-08"
    verification:
      - kind: unit
        ref: "RecoveredDataModelTests, RecoveredDataTextTests"
        status: pass
    human_judgment: false
  - id: D3
    description: "Export as a backup file the app can import; a cancelled, failed or incomplete export changes nothing"
    requirement: "REC-10"
    verification:
      - kind: unit
        ref: "DataBackupExportTests.recoveredExport_canBeImported_andKeepsEveryDrink, RecoveredDataModelTests (export_, saveFiles_)"
        status: pass
      - kind: automated_ui
        ref: "RecoveredDataUITests.test_export_savedFile_marksTheCopyHandled, test_export_showsTheSavePanel_andCancelChangesNothing"
        status: pass
    human_judgment: false
  - id: D4
    description: "The profile of the copy is restored only when the app has none"
    requirement: "REC-13"
    verification:
      - kind: unit
        ref: "RestoreMergeTests.apply_checksTheProfileAgain_onFreshData, MergePlanTests.plan_profile_onlyWhenTheAppHasNone"
        status: pass
      - kind: automated_ui
        ref: "RecoveredDataUITests.test_withoutAProfile_restoreBringsTheProfileOfTheCopy"
        status: pass
    human_judgment: false
  - id: D5
    description: "Look of the preview, summary and unreadable screens"
    verification: []
    human_judgment: true
    rationale: "The plan asks the owner to look at the three screens"

duration: 126min
completed: 2026-12-23
status: complete
---

# Phase 15 Plan 03: Restore From Settings Summary

**A recovered copy can be compared, restored by adding only what is missing, exported, dismissed and deleted from Settings. Preview and restore
use one plan function, and the summary shows the numbers of the saved merge.**

## Performance

- **Duration:** 126 min (2026-12-22T22:19:29Z to 2026-12-23T00:26:07Z), without this close-out
- **Tasks:** 4 of 4
- **Files changed:** 53 (4617 insertions, 9 deletions), without the bookkeeping commits
- **Estimate and actual:** 130 000 tokens estimated, 55 018 in the realized diff (characters / 4)

## Task Commits

1. **Task 1, merge:** `55c49f30` (test), `2e93aa58` (feat), `52cf02a6` (refactor)
2. **Task 2, model, screen, Settings:** `99b9f3b3` (test), `b5a346f4` (feat)
3. **Task 3, export, dismiss, delete, unreadable copy:** `b2fb769a` (test), `98212061` (feat)
4. **Task 4, docs and gate:** `710e8df3` (test), `1ad69bee` (fix), `5594d393` (docs), `00df4962` (fix)

## Red-Phase Evidence

Assessed by hand from the xcresult files (decision of 12-01).

| Task | Run | Result |
|------|-----|--------|
| 1, first run | 42 cases | All failed. `RestoreMergeTests` failed partly by a crash of the host, a wrong reason, so it was repeated |
| 1, second run | `RestoreMergeTests`, 11 cases | 11 failed, all on assertions |
| 2, unit | 34 tests | 32 failed on assertions. The 2 that passed test that nothing happens (no root, unreadable copy) |
| 2, UI | 2 tests | 2 failed: "Settings shows the copy" |
| 3, unit | 49 tests, with those of Task 2 | 20 failed. `export_thatNeverEnded_doesNotBlockTheNextScreen` passed on the stub |
| 3, UI | 4 tests | 4 failed: the elements did not exist |

- In the Task 3 red run the host also crashed, in `CurrentData.fetch`. The stub let `delete_isDisabled_whileRestoring_orExporting` start a second
  restore that nobody awaited, so its container was gone. With the implementation this cannot happen; the green runs have no crash.
- **Written after the code, no red phase:** the 4 tests in `RecoveredDataUITests+Outcomes`, `dismissMessage_...`, `deleteMessage_...` and one
  more case of `saveFiles_removesTheTemporaryCopies`. The audit tests were seen red with real findings.

## Verification Results

| Check | Result |
|-------|--------|
| Task 1 gate, and the tracer re-run | Exit 0: 24 tests, twice |
| Task 2 gate | Exit 0: 34 unit and 2 UI tests |
| Task 3 gate | Exit 0: 49 unit and 6 UI tests |
| **Final unit run** (10 classes) | Exit 0: 160 of 160 passed, 0 skipped |
| **Final `RecoveredDataUITests`** | Exit 0: 13 tests, 11 passed, 2 strict expected failures (audits), 0 failed |
| `DeleteAllDataUITests` | Exit 0: 3 of 3 |
| `NoProfileUITests` (in Task 2) | Exit 0: 9 tests, 7 passed, 2 expected failures from 15-02. Not repeated after Tasks 3 and 4 |
| **Task 4 gate line** | **Exit 1.** The known toolchain line "appintentsmetadataprocessor ... warning: Metadata extraction skipped" matches `warning:` and is the only match. Swift files over 300 lines: 0 |
| Clean build of `00df4962`, with test targets | Exit 0. Compiler warnings only in `HistorySegmentBarFitUITests.swift`, not touched here, already in `deferred-items.md` |

Result bundles are in `/private/tmp/claude-501/s/134418404862/scratchpad/xcr/`: `t4unit2.xcresult` (final unit), `t4final3.xcresult` (final UI),
`t4deleteall.xcresult`, `t2noprofile.xcresult`. That folder is temporary.

**One failed run on the way:** in the UI run before the last one (`t4final2`), `test_export_savedFile_marksTheCopyHandled` failed. The log shows that
the test read the buttons of the save panel before all of them existed and tapped another button instead of Save. Nothing was saved and the
copy was not marked. The test now waits until the panel is complete (`00df4962`); after that the two save tests passed in three runs.

After the final unit run only view code changed (`RecoveredConfirmButton`, `RecoveredActionsSection`, `RecoveredLoadingView`). The final UI run
has these changes.

**Coverage** (final unit run): `MergePlan` 110/110, `CurrentData` 24/24, `RestoreMerge` 80/80, all 100 %. `RecoveredDataModel` 97.5 %,
`+Actions` 100 %, `+Files` 98.6 %, `+Live` 70 % (the production reader closure, wiring), `RecoveredDataText`, `RecoveredPreview` and
`RecoveredCopyState` 100 %. `BackupExport` 86.3 % in this scoped run: only `transferRepresentation`, older framework glue, is not run; the new
initializer is covered. Overall project coverage was not measured, because that needs the full suite.

**Acceptance criteria**

| Criterion | Result |
|-----------|--------|
| `rollback()` in `RestoreMerge`, no `await` | 1; none |
| `DataImporter`, `Schemas`, `MigrationPlan.swift` unchanged since `376ad2a7` | No diff |
| `navigationDestination` in `SettingsView` | 1 |
| No user text says store, snapshot, database | Test `noText_namesAStore_aSnapshot_orADatabase` passes |
| `drinkpulse-recovered-` in `BackupExport`; ignored by git | 1; `git check-ignore` exit 0 |
| `RestoreMerge` in `docs/architecture.md` | 2 or more |
| `RecoveryRetentionTests` | Pass |
| `RecoveredDataUITests` with the audit | Passes, with the records below |

**Must-have truths:** each has at least one passing test, with two exceptions. The loading texts ("Reading recovered data…", "Restoring…") are
too short-lived for a UI test: the states behind them are unit tested, and I looked at both in previews. The two truths that the plan marks as
backstop (overflow, long text) rest on the audit and the screens I looked at: preview, summary, handled and unreadable at AX5, and the top part of the 12,345-drink preview
at AX5. No text was cut there. The rest of the 12,345-drink preview was not looked at.

**Manual look on the simulator:** screenshots of `readable` (Light, Dark, AX5), `unreadable` (Light, Dark, AX5), `several`, `handled` and `empty`.
`empty` shows no row anywhere.

### Accessibility audit

All audit types ran on the preview, the summary and the unreadable screen, in Light, Dark and at AX5. Real defects found and fixed in
`1ad69bee` and `00df4962`:

- The message of the unreadable screen used the secondary color of the system, below the target.
- "Delete Recovered Data" used the red of the system, below the target. It now uses `dpDeniedText`. My first version did not dim while
  disabled; a preview showed it, and it is fixed.
- The value rows swapped their views when the text size changed, so they reported `dynamicType` and `textClipped`.
- The disabled "Export as Backup File" row looked enabled during a restore, and the loading text used the secondary color of the system.
  Both were found by looking at the previews, not by the audit.
- The export icon took width from large text. It goes at accessibility sizes, as in the drink type rows.

Recorded, not fixed (owner decides, `open-questions.md`):

| Finding | Measured or seen |
|---------|------------------|
| "Try Again", "Dismiss Recovered Data" bordered on the unreadable screen | 3.64:1 Light, 3.95:1 Dark; target 4.5:1 |
| Accent pairs in Dark ("Save a Copy to Files" 3.63:1 and others) | Known app-wide limitation |
| `dynamicType` on two footers and "Dismiss Recovered Data", standard size | Strict expected failure. Likely the texts leave the viewport during the audit |
| `contrast` and `textClipped` without an element, scrolled AX5 pages only | Differed between two runs of the same page; no clipped text in the screenshots |
| Contrast of a text under the navigation bar, or of a button that is off screen because the audit scrolled back | Exempted by position; the same row passes at rest |

## Prohibitions

| Prohibition | How it is held |
|-------------|----------------|
| No change to a record in the app; no number that is not the saved merge | `RestoreMerge` only inserts. Tests with a newer copy, a failed save and a failed fetch. The summary takes the result of `apply` |
| No cause for an unreadable copy; no exact deletion day | All texts say "after" a date; tests on the texts |
| No handled date after a cancelled, failed or incomplete export | Tests for nil, failure, `userCancelled` and 0, 1 of 2 files; UI test for Cancel |

## Deviations from Plan

### Changed with the owner

1. Executed by a gsd-executor subagent, not inline.
2. Content match only for rows in `assignedIdentity`; no rule uses a version number.

### Auto-fixed Issues

**3. [Rule 2] A backup of a copy also leaves out templates and normalizes a profile that JSON cannot hold,** so the export cannot fail on a value
the app does not need. **Commit:** `98212061`

**4. [Rule 1] The audit defects above.** **Commits:** `1ad69bee`, `00df4962`

### Other differences

- **More files than planned:** `CurrentData`, `RecoveredCopyState`, `RecoveredDataModel+Files`, `+Live`, `+Environment`, seven more view
  components and the test files `+Restore`, `+Outcomes`, `+Audit` and the harness. Reason: one concept per file and the 300-line limit.
- The state of a copy has an `activity` and a `result` instead of one phase, so an export can start from the summary.
- When the app's own data cannot be read, the screen shows a failure text and no comparison. The UI-SPEC does not name this case.
- When the handled date cannot be written after a restore, the summary leaves out the sentence about the deletion (named in the plan).
- An exporter that closed together with its screen is reset at the next opening of the copy.
- `RestoreMerge` does not roll back after a failed fetch, because nothing is pending then.
- The buttons of the unreadable screen use the large control size.

## Threat Mitigations

T-15-10 to T-15-15 are implemented. T-15-13 (logs hold counts, case names and error types only) was checked by reading, the others by tests.
No new surface outside the threat model.

## Apple Sources

Xcode MCP DocumentationSearch, 2026-12-22, for iOS 27: `fileExporter(isPresented:document:contentTypes:defaultFilename:onCompletion:onCancellation:)`
and the `items` variant (`isPresented` is false before `onCompletion`; a cancel calls `onCancellation`); "Understanding the navigation stack";
`navigationDestination(item:destination:)` (not inside a lazy container); `AccessibilityFocusState`; `accessibilitySpeechAnnouncementPriority`.
The view fixes of Task 4 (`AnyLayout`, `isEnabled`, `ShapeStyle.primary`) were checked by the compiler and previews, not looked up again.

## Known Stubs

None.

## Not Verified

- A copy with real data, and a migration of real data from an older schema. Everything here used synthetic copies (15-05 rehearses it).
- VoiceOver on a device: focus on the summary, the spoken announcement and the reading order. Only the announcement text is tested.
- Haptics.
- Anything on a physical iPhone.
- The full suite, and the audit of the Settings screen while it shows the new section.

## Left for the Owner

1. Look at the preview, summary and unreadable screens (`-dp_uitest YES -dp_onboarding_done YES -dp_uitest_recovery readable` or `unreadable`).
2. Decide the audit records and the two reds (`open-questions.md`).
3. The content match also covers templates of the first schema, as plan Task 1 says. The decision named only drinks. Please confirm.
4. The footer says that rejected drinks have "an amount or strength that isn't valid". A drink can also be rejected for its date, quantity or
   an unknown category. Keep the short text or change it?
5. For first-schema copies only: a drink that matched by content and is edited in the app afterwards counts as new in a later restore.
6. **Full suite: recommended.** More than three test classes and shared code (`BackupExport`, `ShellEnvironment`, Settings) changed. Not run.

## Next Phase Readiness

15-04 can read `\.recoveredData` for the card on Today and use `RecoveredDataRoute` and the `several` scenario. REC-07 and REC-09 stay open
for 15-04, REC-13 for 15-05.

## Self-Check: PASSED

The created files exist, all commits are in the history, and the test counts were read from the xcresult files.
