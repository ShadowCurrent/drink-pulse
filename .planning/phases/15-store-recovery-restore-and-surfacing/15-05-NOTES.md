# Phase 15 Plan 05: executor notes for Tasks 1 to 3

Record of the executor, input for `15-05-SUMMARY.md`. The plan is **not** complete: the independent review, Task 4 (rehearsal with real
data) and Task 5 (owner's acceptance) are open. REC-13 and REC-14 are not ticked.

- Work: 2026-12-23, 07:59 to about 09:15 UTC. Tasks 1, 2 and 3 of 5.
- `plan_head_before`: `3644a865d6727c30e9842ae9b67573667ae16692` (ledger file `gsd-plan-head-before-15-05` in the git folder).
- Realized diff before this file: 145 261 characters, about 36 300 tokens (characters / 4). Estimate for all five tasks: 80 000.

## Commits

| Commit | Content |
|--------|---------|
| `b9aac7af` test(15-05) | Task 1, failing tests with the new signatures and the old behaviour |
| `5aae42c6` test(15-05) | Task 2, failing UI tests, and unit tests for a deleted profile |
| `924ae925` feat(15-05) | Tasks 1 and 2 together: with Task 1 alone the app would show no onboarding after a delete |
| `e4bfcb15` docs(15-05) | Task 3, ADR 0018 accepted, living docs |
| docs(15-05), this commit | These notes, two more entries for the owner |

## Red evidence

All xcresult bundles named here are temporary files in the scratchpad of the session (`xcr/`), not in the repo.

| Run | Result | Bundle |
|-----|--------|--------|
| Task 1 | 140 tests, 117 passed, **23 failed**, all on assertions. Xcode counts each parameter value: 169, 140 passed, 29 failed | `task1-red` |
| Task 2, unit | 5 tests, 2 passed, **3 failed** on assertions (`isRemoved`, Today, Insights) | `task2-unit-red` |
| Task 2, UI (with 10 unit tests) | 20 tests, 12 passed, **8 failed**, all UI and all on assertions: 5 x "Setup should start again", the new confirmation text, "Some Copies Remain", "Some Data Remains" | `task2-ui-red` |

- Failed in Task 1: `run_removesEverything_onRealFiles` (the tracer), `run_deletesEveryProfile`, `run_commitsTheDelete_visibleToASecondContext`,
  `run_clearsCopies_backups_andFlag_onlyAfterTheSave`, `run_callsTheFlagBeforeTheFolders`, `run_succeeds_withoutAnyData`,
  `run_reportsCopiesRemain_whenAFolderCannotBeRemoved`, `run_reportsHealthAndCopies_whenBothRemain`, `run_removesTheRest_onTheSecondRun`,
  `run_waitsForARunningRead`, `run_waitsForARunningRestore`, `run_leavesNoSample_ofAHealthWriteThatWasRunning`,
  `model_startsNoReadOrRestore_whileSuspended`, `model_isUsableAgain_afterAFailedDelete`, `start_waitsForTheEndOfASuspension`,
  `resume_afterADelete_knowsOnlyTheCopiesThatRemain`, `suspend_endsAHealthWriteAtTheNextDrink_andKeepsTheRestForTryAgain`,
  `clear_removesTheFolder`, `clear_neverTouchesTheParentFolder`, `clear_reportsFailure_whenAFileCannotBeRemoved`,
  `clear_reportsFailure_withoutALocation`, `open_succeeds_afterTheBackupsWereCleared`, `sweep_goesOn_whenOneFolderCannotBeRemoved`.
- **Weaker red:** `amounts_areShownAsWithoutAProfile_onceItIsDeleted` and
  `settingsBinding_keepsTheLastValue_andWritesNothing_onceTheProfileIsDeleted` failed by a trap of SwiftData and not on an assertion. The trap
  is the bug they pin, and there is no other way to see it.
- The UI red ran with the guards for a deleted profile already in the working tree. Without them the app ended and hid the assertions.
- Tests that were green from the start, because the old code already did it: `run_restoresProfile_whenSaveThrows`,
  `run_doesNotTouchFlag_orCopies_whenSaveThrows`, `clear_isSuccess_forAMissingFolder`, `test_deleteAll_storeFailure_showsErrorAlert_andKeepsHistory`,
  `test_deleteAll_usesTheRedOfTheApp`.

## Verification

iPhone 18 Pro simulator, iOS 27.3. One UI class per run. No full suite, no iPhone.

| Check | Result | Bundle |
|-------|--------|--------|
| Gate Task 1 (4 suites) | exit 0, 122 tests, 0 failed | `task1-gate` |
| Gate Task 2, `DeleteAllDataUITests` | exit 0, 10 tests, 0 failed | `task2-ui-green1` |
| Gate Task 2, `OnboardingAuthorityUITests` | exit 0, 1 test, 0 failed; the file is unchanged | `ui-OnboardingAuthorityUITests` |
| `SettingsUITests` | exit 0, 9 tests, 0 failed | `ui-SettingsUITests` |
| `RecoveredDataUITests` | exit 0, 12 tests: 10 passed, 2 expected failures (the strict ones of 15-03, not new) | `ui-RecoveredDataUITests` |
| 13 more unit suites (Today, Insights, History, profile, loader, detached drink) | exit 0, 290 tests, 0 failed | `task2-units` |
| Gate Task 3, first run | **exit 1**. Not a failure, see below | none |
| Gate Task 3, two more runs without a change | exit 0, exit 0 | none |
| Gate Task 3 after touching one source file | **exit 1**, one match | none |
| Build of all targets into an empty folder | exit 0. No warning in the app and the unit tests | none |
| Swift files over 300 lines | 0 (`RootShellView.swift`: 276) | none |

- The only match of the gate: `appintentsmetadataprocessor[...] warning: Metadata extraction skipped, no AppIntents.framework dependency found`.
  It appears whenever something is compiled. The output of the first run was not kept; the run after the touch shows this line and no other.
- The build into an empty folder also shows the 13 known warnings in `HistorySegmentBarFitUITests.swift` (deferred since 15-02).

### Coverage

| File | Lines | Target |
|------|-------|--------|
| `DeleteAllData.swift` | 100 % (47/47) | 90 % |
| `StoreBootstrap`: `clearRecoveredStores`, `clearPreMigrationBackups`, `removeFolder` | 100 % | 100 % |
| `RecoveredDataModel.swift`; `suspend()`, `resume(dataWasDeleted:)` | 94.74 %; 100 % | 90 % |
| `+Actions`, `+Health`, `+Files` | 100 %, 100 %, 98.65 % | 90 % |
| `UserProfile+Removed`, `AlcoholDisplay`, `UserProfile+TouchingBinding` | 100 % | 100 % |

`RecoveredScratch.swift` shows 93.10 % in the Task 1 gate, because the test of its last branch is in `RecoveredCopyLoaderTests`, which ran in the
other run. The two numbers were not merged.

### Checks with temporary code (removed again)

- **Store on disk.** The UI tests use a store in memory. For one run `UITestSeed` used a new store file in the temporary folder, the dataset
  with 60 drinks, and every tab was opened first. 3 tests passed (`task2-ondisk`): second onboarding, Health failure, store failure. No trap.
- **AX5.** Screenshots at the largest size of the confirmation, "Couldn't Delete All Data", "Some Copies Remain" and "Some Data Remains"
  (`ax5`): every text can be scrolled to its last word, nothing is cut, the buttons stay on screen and can be tapped. The Health alert
  (unchanged text) was not photographed. No accessibility audit ran on the alerts.

## Acceptance criteria

| Criterion | Result |
|-----------|--------|
| Task 1: `biologicalSex = .male` in `DeleteAllData.swift` == 0 | 0 |
| Task 1: `clearPreMigrationBackups` in `StoreBootstrap.swift` >= 1 | 1 |
| Task 1: all tests of the behavior list exist and pass, also `isDetached_isTrue_afterDeleteAllData` | yes |
| Task 2: all UI tests of the behavior list exist and pass | yes |
| Task 2: `Setup starts again` in the catalog >= 1 | 1 |
| Task 2: `restartOnboarding` in `ShellEnvironment.swift` >= 1 | 2 |
| Task 2: `test_midSessionProfileDeletion_staysOnRootShell_doesNotResetToOnboarding` passes unchanged | yes |
| Task 2: `SettingsUITests` passes in its own run | yes, no test changed |
| Task 3: `Accepted` in ADR 0018 >= 1 | 1 |
| Task 3: `in the future` in `docs/architecture.md` == 0 | 0 |
| Task 3: coverage | met, table above |
| Task 3: review findings in the SUMMARY | **open**, the orchestrator runs the review |

## Must-have truths

| Truth | Proof |
|-------|-------|
| Removes drinks, templates, every profile, copies and backups | `run_removesEverything_onRealFiles`, `run_deletesEveryProfile`, `test_deleteAll_removesARecoveredCopy` |
| Onboarding from the start, new profile in the same session | `test_secondOnboarding_startsFresh_andLeadsToAnEmptyToday` |
| Never resets the profile to assumed values | `run_deletesEveryProfile`; the second setup has no sex chosen in advance |
| Flag and folders only after the save; a failed delete changes no app data and shows no onboarding | `run_clearsCopies_backups_andFlag_onlyAfterTheSave`, `run_doesNotTouchFlag_orCopies_whenSaveThrows`, `run_restoresProfile_whenSaveThrows`, `test_deleteAll_storeFailure_...` |
| Exactly one alert when something remains, none otherwise, then onboarding | the UI tests for Health, copies and both, and `test_deleteAll_confirm_startsOnboarding_withoutAnotherAlert` |
| Rehearsal and deletion of the container copy (D-21, D-22) | **open**, Tasks 4 and 5 |
| E10 loading: the button is disabled while the delete runs | code only (`.disabled(isDeleting)`, unchanged); **no test** |
| E10 error text | seen in the AX5 screenshot; the UI test checks the title of the alert, not the text |
| E10 partial: one alert names what remains | the three UI tests |
| REC-14/empty | `run_succeeds_withoutAnyData` (unit). No UI test without a profile |
| REC-14/idempotency | `run_removesTheRest_onTheSecondRun`, `clear_isSuccess_forAMissingFolder` |
| REC-14/ordering | `run_callsTheFlagBeforeTheFolders`, `run_clearsCopies_...`, the two "waits" tests |
| REC-14/concurrency | `run_waitsForARunningRead`, `run_waitsForARunningRestore`, `model_startsNoReadOrRestore_whileSuspended`, `start_waitsForTheEndOfASuspension` |
| REC-14/adjacency | `clear_neverTouchesTheParentFolder`, `run_removesEverything_onRealFiles` (store and state file stay), `open_succeeds_afterTheBackupsWereCleared` |
| E10 overflow at AX5 (backstop) | screenshots above |
| E10 long text: audit and AX5 (backstop) | AX5 by screenshots; **no audit of the alerts** |

## Prohibitions

- **Never say that everything was deleted when something remains.** The outcome carries both facts and each combination has its own text. A
  temporary recovery folder that cannot be removed also counts as "copies remain", and so does an unknown folder location. **One gap:** a
  backup file that an older build left in the temporary folder is not removed and not named (question 1 below).
- **Never set the flag back from an empty query or a failed read.** The only writer is `didSave`, after the save.
  `OnboardingAuthorityUITests` is unchanged and green.

## Decisions made during the work

- **A Health write that still runs.** After the restore (15-04) it goes on when its screen is closed. Delete All Data asks it to stop at the next
  drink and waits for that drink, and only then removes the samples. So no sample is written after the removal
  (`run_leavesNoSample_ofAHealthWriteThatWasRunning`). If the delete then fails, the rest stays available with Try Again, and nothing is announced.
- **What waits.** Every operation counts from its tap to its end, so a restore that was tapped and has not started to write is covered too.
- **Open screens after the delete.** Reachable today only through a tap on the weekly summary, because a pushed screen hides the tab bar. The open
  copy and the list under it close, and the Today card is gone (`test_deleteAll_closesTheOpenScreensOfTheCopies`). While the delete runs, the
  screen of a copy is disabled.
- **The cover from the alert's OK button appears reliably**, so the alternative in Task 2 step 6 was not needed.

## Deviations

1. **[Rule 1 - Bug, caused by this change] A deleted profile ended the app.** Views are rendered once more before their query has the new
   result, and SwiftData traps when they read the deleted profile. Seen on Today and in a Settings picker. New `UserProfile+Removed.swift`
   (`isRemoved`, `ifNotRemoved`), used where a view, a view model or a Settings binding reads the profile: 15 files in Today, Insights, History,
   Add Drink, Settings and `AlcoholDisplay`. None of them is in the plan's file list. No calculation changed; `AlcoholDisplay` treats a deleted
   profile like no profile. Commit `924ae925`.
2. **`resume(dataWasDeleted:)` instead of `resume()`.** After a delete the model must forget what it knew about a copy that could not be removed.
3. **`RecoveredScratch.sweep` and `remove` return a result**, so that "copies remain" is true for them as well.
4. **One UI test moved.** `test_deleteAllData_removesTheRowOfTheCopy` (`RecoveredDataUITests`) is replaced by the stronger
   `test_deleteAll_removesARecoveredCopy` in `DeleteAllDataUITests`.
5. **More tests than planned**, for the cases in "Decisions", and a new file `RecoveredDataModelTests+Suspend.swift` (file size).
6. **Download Container.** The plan wants its unverified location kept in `open-questions.md` "with the answer found in 15-01". That file has no
   such item, and `15-01-SUMMARY.md` records no location. Nothing was added.
7. **ADR index:** `docs/decisions/README.md` has no list of records, so it was not changed.
8. `REQUIREMENTS.md`, `STATE.md`, `ROADMAP.md`, `current-focus.md` and `DEVLOG.md` were not edited (instruction of the orchestrator).

## Threat mitigations

| Threat | State |
|--------|-------|
| T-15-19 copies left after the delete | mitigated for both folders and the temporary recovery folders, on real files; open: question 1 |
| T-15-20 data removed although the delete failed | mitigated and tested. Samples in Apple Health may already be gone, as before |
| T-15-21 a running restore writes after the delete | mitigated and tested, also for a Health write |
| T-15-22 real data in the rehearsal | not part of Tasks 1 to 3. Only synthetic data was used |
| T-15-23 wrong folder deleted | mitigated: no default values for the folders, temporary folders under `-dp_uitest`, the parent is tested |
| T-15-SC package installs | none |

No new network call, no new log with personal data (counts, flags and error types only), no schema change.

## Not verified

- Anything on an iPhone, with real data, with VoiceOver or with the Accessibility Inspector.
- Real Apple Health: tests use the UI-test store and fakes.
- Edit Drink left open in History while the delete runs (only reachable through a weekly summary tap).
- The button being disabled during a slow delete.

## Findings outside of this plan

In `deferred-items.md`: the backfill that the Health switch in Settings starts is not stopped by the delete, and a drink logged during the Health
removal could leave its sample. Both were read in the code and not reproduced.

## Questions for the owner

1. Should Delete All Data also remove `drinkpulse-backup-*.json` files that an older build left in the temporary folder? They hold the full
   history. One was seen on the owner's iPhone on 2026-12-19. Recommended: yes, before Task 5.
2. Should the Health backfill of the Settings switch get the same stop as the recovery model?
3. Full suite: recommended, because the change touches `Domain/`, more than three test classes and all four tabs. Not started.

## Apple sources

Xcode MCP DocumentationSearch, 2026-12-23, iOS 27: `alert(_:isPresented:presenting:actions:message:)`, `alert(_:isPresented:actions:message:)`,
`alert(_:item:actions:)` (changes of the data after the presentation are ignored), `fullScreenCover(isPresented:onDismiss:content:)`,
`fileExporter(isPresented:document:...)`, `withCheckedContinuation`, `FileManager.removeItem(at:)`, `CocoaError`, `ModelContext.delete(_:)`,
`ModelContext.rollback()`, `autosaveEnabled`, `PersistentModel.modelContext`, `PersistentIdentifier.isTemporary` (temporary until the first `save()`).
From the plan (2026-12-22): `UserDefaults.argumentDomain`, HIG Alerts. The trap when a deleted profile is read is measured on iOS 27.3 and not
documented.

## Independent review of the whole phase (2026-12-23, after Task 3)

One fresh reviewer, `330b86d0..417b1131`. No critical finding, and no way found to lose or change current drinks or to change an original copy.

| Finding | Severity | Result |
|---------|----------|--------|
| I1 The Settings Health backfill goes on after Delete All Data and leaves samples | Important, reproduced | Fixed: `HealthService.suspendWrites()` (owner's choice) |
| I2 A drink logged during the Health removal leaves its sample | Important, reproduced | Fixed: writes are paused, `DeletingDataCover` covers the app (owner's choice) |
| I3 A copy whose rows share one `uuid` shows and restores one drink | Important, reproduced | Fixed: ADR 0019 (owner's choice) |
| I4 A tap on the weekly summary removes the Apple Health question | Important, reproduced | Fixed: the question stays until a new screen of the copy opens |
| I5 Old `drinkpulse-backup-*.json` files survive | Important, read | Fixed: both name patterns are removed or reported (owner's choice) |
| M1 The alert of the delete late or on another screen | Minor, reproduced | Fixed by the cover |
| M2 A second profile after M1 | Minor, reproduced | Not changed: the cover closes the only known way to it |
| M3 The texts of the delete do not name Apple Health | Minor | Fixed: one sentence in the confirmation and in the failure alert |
| M4 Migration backups after a crash between two steps; M5 low space looks like a damaged copy | Minor, read | Open, `deferred-items.md` |
| Live store with one shared `uuid` and `RecordDeduplicator` | Read | Open, `deferred-items.md`: check before the phase closes |

The two questions for the reviewer: a change of the tab did count as leaving (I4). The card on Today after a restart behaves correctly; the missing
test exists now (`RecoveredDataModelTests+Restart.swift`, green from the start).

**Red:** 163 tests, 12 failed, all on assertions. The UI test of the cover had no separate red run: it needs the launch argument of the fix.
**Green:** the 12 red tests; `DeleteAllDataUITests` 11, `RecoveredHealthUITests` 5, `UIKitTabShellUITests` 7; 137 tests in the last run of the
related unit suites. On the way:
- The first version of the fix resumed the recovery model one step too late, and an open copy stayed on Today. The existing UI test found it.
- `test_deleteAll_usesTheRedOfTheApp` failed once and passed before and after: no pixel on the tested line had the color of the letters. Likely
  cause: the frame was read while the list still scrolled. The test now waits until the frame stops. The rest of the class did not run again
  after this change of the test.

Questions 1 and 2 above are answered (yes to both). Question 3, the full suite, stays open.

## Delete with a choice of scope (2026-12-23, after the review above)

Plan and design: `15-05-DELETE-SCOPE.md`, accepted by the owner on 2026-12-23. Commits after `3d3f2888`.

**D-19 changes (owner, 2026-12-23).** The delete of the profile and the new setup now belong to "Delete Drinks and Profile" only. "Delete Drinks
Only" keeps the profile, the settings and `onboardingDone`, and the user stays in Settings. Both options remove the copies, the backups and the
samples in Apple Health. ADR 0020 records this and is **Proposed**; ADR 0018 is accepted and was not edited.

**Weekly summary (accepted by the owner before the change).** Its text never names figures, so it cannot show old data. But the repeating
request was checked only when the app became active, so it could go on after a delete. `RootShellView` now checks it when a delete ends. No
automated test covers this call: a UI test cannot see pending notifications.

**Red, then green** (iPhone 18 Pro simulator, iOS 27.3, synthetic data):

| Step | Red | Green |
|------|-----|-------|
| Scope in `DeleteAllData` | 3 of 44, as planned | 124 of 124 with the recovery model and detached events; `DeleteAllData.swift` 100 % |
| Dialog and texts | 11 without the row; then 4 with both options deleting everything | `DeleteAllDataUITests` 16 of 16 |
| Findings of the review | 3 tests, two of them ended the app | see below |

**Dialog:** on the iPhone it is a popover without a Cancel button (checked in Light, Dark and at AX5 in both); a tap next to it cancels. At AX5 the
message scrolls to its last word and both options can be reached.

### Review of this change (one fresh reviewer, by reading only)

| Finding | Severity | Result |
|---------|----------|--------|
| History Calendar keeps an old month and day after the delete | Important; the test showed a crash | Fixed |
| Insights keeps an old period, so the next drink is not shown | Reported as minor, raised to important | Fixed |

**The crash is older than this work.** `DecoratedCalendar` set a day outside of `availableDateRange`, and UIKit raised an exception. Deleting the
oldest drink from History > Calendar also ended the app when the range got shorter, with code that is on `main` as well. A second test proves it
(`HistorySwipeActionsUITests+Calendar.swift`). Apple's documentation asks for this limit in `setVisibleDateComponents(_:animated:)`.

**After the fixes:** `InsightsViewModelTests`, `HistoryViewModelTests` and the new History test 138 of 138; `DeleteAllDataUITests` 17 of 17;
`HistoryInteractionUITests` 18 of 18; `HistorySwipeActionsUITests` 6 of 6. Before them: `SettingsUITests` 8 of 8, `AppVersionUITests` 1 of 1.
No new build warnings, no file over 300 lines.

**Red, not from this work:** `NoProfileUITests` 8 of 9. The AX5 audit reports the contrast of "Calories" and "Drinks" on Today. It is also red on
`3d3f2888`, there with "Calories" only. Entry in `15-05-HANDOFF.md`, section 4.

**Full suite:** not run. Recommended; the owner decides.

### The question is an alert now (owner, 2026-12-23, after the review)

The owner wants a panel in the middle of the screen with Cancel at the bottom. `confirmationDialog` cannot show that on the iPhone, so
`DeleteAllDataSection` uses `.alert` with the same texts and options. This replaces the paragraph "Dialog" above and the dialog in
`15-05-DELETE-SCOPE.md`. The logic of the delete did not change.

- **Source:** the HIG prefers an action sheet for such a choice (Alerts, iOS), and also asks for a visible Cancel button in an alert with a
  destructive action (Alerts, Buttons). The owner decided for the visible Cancel.
- **Red, then green:** 2 of 2 tests red ("The question is an alert"); then `DeleteAllDataUITests` 17 of 17.
- **Seen in screenshots, Light and Dark:** title, whole text, both options and Cancel. At AX5 the text and the buttons scroll separately. When the
  alert opens, "Delete Drinks and Profile" is cut after "Delete Drinks and", and Cancel is below it. Scrolling the buttons shows both.

### Success message, ADR 0020 accepted (owner, 2026-12-23)

- The owner accepted ADR 0020 and wants a message after "Delete Drinks Only". It is an alert like the one after an export: "Drinks Deleted", "Your
  profile and settings have not changed." It comes after the app is uncovered. It does not come when something remains (that alert says it) or
  after "Delete Drinks and Profile" (setup starts). The text is also true without a profile.
- **Red:** 1 test ("The app confirms the delete"). **Green:** `DeleteAllDataUITests` 17 of 17 (iPhone 18 Pro simulator, iOS 27.3,
  2026-12-23). No new build warnings.
- **Full suite:** the owner decided that this change does not need it. The decision for the close of the phase is separate.

## Task 4, practice with synthetic data (2026-12-23)

Simulator "DrinkPulse Rehearsal" (iPhone 18 Pro, iOS 27.3), Debug build, no launch arguments, empty store. A copy of the UI-test seed (6 drinks,
one with an invalid volume, and a profile) was placed in `Library/Application Support/RecoveredStores/2026-11-09T10-00-00Z-0000000a/` with
`default.store`, `-wal` and `-shm`, and without a manifest. The folder name and format work.

| Step | Result |
|------|--------|
| Today | Card with 6 drinks |
| First visit | New 5, Already in the App 0, Can't Be Restored 1 |
| Restore | Added 5, Skipped 0, Profile Restored; the card is gone |
| 2 drinks deleted in History, copy opened from Settings | New 2, Already in the App 3 |
| Restore again | Added 2, Skipped 3 |
| Next visit | New 0, Already in the App 5, no Restore button |

After the restores `default.store` and `-wal` of the copy were byte-equal to the source; only `manifest.json` was added. The app was then
installed again with an empty store. Not covered: a copy of an older schema (unit tests only) and the real copy.

### Manual checks, done by the agent at the owner's request (2026-12-23)

iPhone 18 Pro simulator, iOS 27.3, synthetic data. The owner has not looked at these screens yet and has not confirmed the hand calculation.

- **No profile:** Today and Insights show 19.7 g for one 500 ml 5 % beer; Settings offers Set Up Profile.
- **Readable copy:** 6 drinks: New 3, Already 2, Can't Be Restored 1. Restore: Added 3, Skipped 2. The Apple Health question appears, then "Added
  to Apple Health."
- **Unreadable copy:** "Can't Read This Copy" with Save a Copy to Files, Try Again, Dismiss and Delete. The buttons were not used.
- **Today with the card:** seen in Light (readable, several, unreadable) and Dark (readable, several). No layout problem. Whether the hero is still
  the focal point is for the owner to say.
- **Delete Data…:** seen in Light and Dark. Cancel keeps the drinks. Delete Drinks Only: "Drinks Deleted", History empty, no card, profile kept.
  Delete Drinks and Profile: setup starts. Not repeated here: the largest text size, progress, failure and the alerts about what remains.
- **Seen on the way:** a change of the text size while the question is open closes it, and nothing is deleted. Likely cause, not checked: the
  row that owns the alert scrolls off the screen.

`-dp_uitest` must not be used in the owner's real app on the iPhone: `UITestSeed` removes stored settings (reminder, weekly summary, Health switch,
appearance).

## Task 4, real copy: prepared on the owner's iPhone (2026-12-23)

The owner agreed to use the physical iPhone for this rehearsal, with a separate test app.

- The test app is named "DP TEST" (`com.haniewicz.drinkpulse.rehearsal`). It has its own container. The real app was not changed or launched.
- It is built without the HealthKit entitlement, so the rehearsal cannot write duplicates to Apple Health. The Health question is therefore not part of this rehearsal.
- The pre-migration backup was read from the real app and put in the test app as a recovered copy. It has 218 drinks and passes the integrity check. The files in the test app are byte-equal to the source. The copy on the Mac was deleted.
- `-dp_uitest` must not run in the real app: the seed removes its settings.

Open: the owner does the rehearsal and gives the numbers. After that, delete the test app from the iPhone and the "DrinkPulse Rehearsal" simulator.

## Task 4, real copy: PASS (2026-12-23)

The owner did the rehearsal in "DP TEST" and confirmed that all numbers and screens are as expected.

| Step | Expected, and confirmed by the owner |
|---|---|
| First visit | Drinks 218, New 218, Already in the App 0 |
| Restore | Added 218, Skipped 0; the card is gone; History and profile look right |
| 2 drinks deleted in History, copy opened from Settings | New 2, Already in the App 216 |
| Second Restore | Added 2, Skipped 216 |

- Counted by the agent in the store of the test app: 216 drinks after the deletion, 218 at the end. The copy's `default.store` and `-wal` were still byte-equal to the source.
- A handled copy does not bring the card on Today back, also not after drinks are deleted. That is the design (D-07); it stays in Settings.
- The owner also confirmed the open manual checks: the hero is still the focal point on Today with the card, and the three amounts match the hand calculation (19.7 g, 13.0 g, 12.6 g).
- Removed: the test app with its data, the "DrinkPulse Rehearsal" simulator and all working copies. The App ID of the test app may still exist in the developer account.
- The container on the Mac was not needed. Its deletion is still part of Task 5.

## Task 5: accepted (2026-12-23)

New build installed over the existing app: 219 drinks and 1 profile before and after. The owner confirmed that the app works. The container copy on
the Mac is deleted and the path is gone. Result in `15-05-SUMMARY.md`; the open points of the handoff are in `deferred-items.md`.
