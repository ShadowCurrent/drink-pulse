# Delete Data with a choice of scope: design and implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans, inline, with superpowers:test-driven-development.
> No subagents, except one fresh reviewer in Task 4. Steps use checkbox (`- [ ]`) syntax.

**Goal:** One button in Settings lets the user delete only the drinks and keep the profile, or delete everything and start setup again.

**Architecture:** `DeleteAllData.run` gets a `Scope`. The order of the steps, the rollback and the outcomes stay as in ADR-0018. The view asks with a
`confirmationDialog` and passes the chosen scope on. Only `.everything` deletes the profile, clears the onboarding flag and restarts onboarding.

**Tech stack:** SwiftUI, SwiftData, Swift Testing (unit), XCTest (UI). No migration, no UIKit.

**Spec:** the "Design" section below, approved by the owner on 2026-12-23. The file name does not end in `-PLAN.md`, so that GSD does not count it as a plan.

## Design

| | `.drinks` | `.everything` |
|---|---|---|
| Drinks, templates, samples of the app in Apple Health | deleted | deleted |
| Recovered copies, migration backups, temporary files | deleted | deleted |
| Profile | stays | deleted |
| Settings and `onboardingDone` | stay | settings stay, the flag becomes false |
| Afterwards | the user stays in Settings | onboarding |

- Copies and backups go in both scopes. Otherwise the card on Today could offer to restore the drinks that were just deleted.
- Rejected by the owner: two rows in Settings (easy to confuse) and a separate screen like "Transfer or Reset iPhone" (too much).

### Texts

The keys stay, except where a new one is named.

| Key (`settings.data.` ...) | Text |
|---|---|
| `deleteAll` (row) | Delete Data… |
| `deleteAll.title` | Delete Data? |
| `deleteAll.drinks` (new) | Delete Drinks Only |
| `deleteAll.everything` (new, replaces `action.deleteAll`) | Delete Drinks and Profile |
| `deleteAll.message` | Both options permanently delete all drinks, templates, and recovered and backup copies kept in the app. Drinks that DrinkPulse added to Apple Health are removed too. Your profile is deleted only with Delete Drinks and Profile, and setup then starts again. This cannot be undone. |
| `deleteAll.progress` | Deleting Data… |
| `deleteAll.error.title` | Couldn't Delete Data |
| `deleteAll.error.message` | Nothing in the app was deleted. Some drinks may already be gone from Apple Health. Please try again. |
| `deleteAll.healthWarning.title` | Some Health Data Remains (unchanged) |
| `deleteAll.healthWarning.message` | The data you chose was deleted from this app, but some drinks could not be removed from Apple Health. Open the Health app to delete them there. |
| `deleteAll.copiesRemain.title` | Some Copies Remain (unchanged) |
| `deleteAll.copiesRemain.message` | The data you chose was deleted, but some recovered or backup copies could not be removed. Choose Delete Data again to remove them. |
| `deleteAll.bothRemain.title` | Some Data Remains (unchanged) |
| `deleteAll.bothRemain.message` | The data you chose was deleted from this app, but some drinks could not be removed from Apple Health, and some recovered or backup copies remain. Open the Health app to delete the drinks there. Choose Delete Data again to remove the copies. |

### Facts checked before the plan

- **Cancel.** The dialog gets a button with the role `cancel`. The system decides how it looks. In this app an anchored dialog on the iPhone is a
  popover, and a tap outside cancels it (`EditDeleteConfirmationUITests`, decision D-02 of 261220-o00). So a visible Cancel button is not certain. The
  Cancel test taps outside. Task 2 records what the simulator shows.
- **Weekly summary.** The pending notification cannot show old data: its body is always "Your weekly summary is ready." (plan 0049). But the
  request repeats every week and is checked again only when the app becomes active. If the user deletes the drinks and does not open the app again, the
  notification still comes and leads to empty Insights. `.everything` has the same gap today. **Task 3 closes it and needs the owner's decision.**
- **Apple sources** (Xcode MCP DocumentationSearch, 2026-12-23): `confirmationDialog(_:isPresented:titleVisibility:actions:message:)`: every action
  dismisses the dialog, the system may reorder buttons by role, a `cancel` button replaces the default one, and labels must be `Text`.
  HIG Action sheets: "Use an action sheet — not an alert — to offer choices related to an intentional action", destructive choices at the top.
  HIG says "Provide a message only if necessary". It is necessary here, because the copies and Apple Health are not visible in the button titles.

## Global constraints

- iOS 27.0, Swift 6 strict concurrency, zero new warnings, Swift files at most 300 lines (`RootShellView.swift` has 285).
- Texts only in `Localizable.xcstrings`, English, exactly as in the table.
- Tests run through Xcode MCP on the iPhone 18 Pro simulator, never on an iPhone. Use the workspace entry whose active destination is that
  simulator. Scoped tests, one UI class per run. The full suite is only proposed.
- Local commits on `gsd/v1.5-reliability-hardening`, no AI attribution, no push. No new log with user data.

## Review focus

1. After `.drinks` with a remainder, OK must uncover the app and leave the user in Settings (Task 2, `test_drinksOnly_copiesFailure_...`).
2. The next launch after `.drinks` must not start setup. A launch argument hides the stored flag, so the test uses the stored one (Task 2, `test_drinksOnly_relaunch_...`).
3. A failed save with `.drinks` keeps everything (Task 1, `run_keepsEverything_whenSaveThrows`).
4. `.drinks` without a profile works and creates none (Task 1, `run_drinks_createsNoProfile_whenNoneExists`).
5. `.drinks` keeps the values and the `modifiedDate` of the profile, so a later sync sees no edit (Task 1, `run_drinks_keepsTheProfile`).

---

### Task 1: scope in `DeleteAllData`

**Files:**
- Modify: `drinkpulse/Features/Settings/DeleteAllData.swift`, `drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift` (call only)
- Modify: `drinkpulseTests/Features/Settings/DeleteAllDataTests.swift`, `+Copies`, `+Health` (calls)
- Create: `drinkpulseTests/Features/Settings/DeleteAllDataTests+Scope.swift`

**Interfaces, produces:**

```swift
enum Scope: CaseIterable, Sendable { case drinks, everything }

static func run(
    _ scope: Scope, in context: ModelContext, healthService: HealthService?,
    recoveryRoot: URL?, backupRoot: URL?, tempRoot: URL,
    suspendRecovery: () async -> Void,
    resetOnboarding: () -> Void,      // only for .everything, first step after the save
    didSave: () -> Void = {},         // both scopes, after resetOnboarding and before the folders
    save: (ModelContext) throws -> Void = { try $0.save() }
) async -> Outcome
```

Two closures instead of one, so that a unit test can prove that `.drinks` leaves the flag alone. `scope` has no default value: each caller says what it deletes.

- [ ] **Step 1: Signature without behavior.** Add `Scope` and the parameters, but let both scopes do what `.everything` does. The view passes
  `.everything`, clears the flag in `resetOnboarding` and calls `UITestSeed.deleteAllDidSave()` in `didSave`. `Fixture.run` gets
  `_ scope: DeleteAllData.Scope = .everything`; `Flag.set` moves to `resetOnboarding`, and `Fixture` counts `didSave` calls (`saved.count`).
- [ ] **Step 2: Write the tests.**

| Test | Asserts |
|---|---|
| `run_drinks_keepsTheProfile` | `.complete`; counts `events 0, templates 0, profiles 1` in a second context; weight 95, female, US, EUR, `modifiedDate` 1 000 s |
| `run_drinks_neverResetsOnboarding` | `flag.count == 0`, `saved.count == 1` |
| `run_drinks_removesSamples_copies_andBackups` | `store.samplesByEvent.isEmpty`; recovery and backup folders gone; `temporaryNames` empty |
| `run_callsDidSave_beforeTheFolders(scope)`, both scopes | both folders exist when `didSave` runs, and are gone at the end |
| `run_keepsEverything_whenSaveThrows(scope)`, both scopes | `.storeFailed`; counts `2, 1, 1`; copies kept; `flag.count == 0`, `saved.count == 0` |
| `run_drinks_reportsWhatRemains` | Health denied and a locked recovery folder: `.deleted(healthRemovalIncomplete: true, copiesRemain: true)`, one profile stays |
| `run_drinks_createsNoProfile_whenNoneExists` | profile deleted before: `.complete`, `profiles == 0` |

- [ ] **Step 3: Run `DeleteAllDataTests`.** Expected: only `run_drinks_keepsTheProfile`, `run_drinks_neverResetsOnboarding` and
  `run_drinks_reportsWhatRemains` fail, on assertions. The other new tests pin behavior that both scopes share.
- [ ] **Step 4: Commit** `test(15-05): failing tests for a delete that keeps the profile`.
- [ ] **Step 5: Implement.** Delete profiles and call `resetOnboarding` only for `.everything`. Update the type comment (scopes, step 4 and 5).
- [ ] **Step 6: Run `DeleteAllDataTests`.** Expected: all pass. `DeleteAllData.swift` has 100 % coverage.
- [ ] **Step 7: Commit** `feat(15-05): a delete can keep the profile`.

### Task 2: the choice in Settings

**Files:**
- Modify: `DeleteAllDataSection.swift`, `drinkpulse/Localizable.xcstrings`, `drinkpulse/DesignSystem/DestructiveLabel.swift` (preview title)
- Modify: `drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift`, `+Onboarding`, `AppVersionUITests.swift`, `drinkpulseUITests/Features/ProfileSetup/NoProfileUITests.swift` (row label)
- Modify: `SettingsUITests.swift`: remove `test_deleteAll_cancel_keepsData`, which moves to the new file
- Create: `drinkpulseUITests/Features/Settings/DeleteAllDataUITests+Scope.swift`

**Interfaces:** consumes `DeleteAllData.Scope`. Accessibility identifiers: `deleteAll.drinks`, `deleteAll.everything`. The cover keeps
`deleteAll.progress`. The test helper becomes `confirmDelete(_ scope: String = "deleteAll.everything")`.

- [ ] **Step 1: Write the UI tests** and move the existing ones to the new row, dialog and texts.

| Test | Asserts |
|---|---|
| `test_drinksOnly_staysInSettings_withTheProfile_andAnEmptyHistory` | the seeded drink is in History first; then no alert, no "Get Started", Settings bar visible; the Sex row still says Male; History shows "No Drinks Yet"; Today has no `profile.setUp` |
| `test_drinksOnly_copiesFailure_saysWhatRemains_andASecondDeleteFinishes` | "Some Copies Remain" once; after OK Settings can be used and no setup starts; a second Delete Drinks Only shows no alert |
| `test_drinksOnly_relaunch_staysInTheApp` | flag stored by a real onboarding, as in `test_relaunchAfterDeleteAll_showsOnboarding`; after the delete and a new launch Today shows and "Get Started" does not |
| `test_drinksOnly_removesARecoveredCopy` | with `-dp_uitest_recovery readable` the card on Today is gone |
| `test_cancel_deletesNothing` | a tap outside closes the dialog; the profile row and the "500 ml" drink are still there |
| `test_deleteAll_confirm_startsOnboarding_withoutAnotherAlert` (existing) | both options and the exact message are shown; Delete Drinks and Profile leads to setup |

- [ ] **Step 2: Run `DeleteAllDataUITests`.** Expected: the tests fail because the row "Delete Data…" does not exist.
- [ ] **Step 3: Commit** `test(15-05): failing UI tests for the choice of what to delete`.
- [ ] **Step 4: Implement.** Replace the confirmation alert with `confirmationDialog(..., titleVisibility: .visible)` on the row: two destructive buttons,
  Cancel, message. Keep the chosen scope in `@State` until the end. Replace `startAgain()` with `finish(_ scope:)`: `.everything` calls `restartOnboarding`
  and then `resume(dataWasDeleted: true)` in one turn, as today; `.drinks` only calls `resume(dataWasDeleted: true)`. Both the path without an alert and
  the OK button of the remainder alert use it. Change the texts and delete `action.deleteAll` if nothing else uses it.
- [ ] **Step 5: Run, one class per run:** `DeleteAllDataUITests`, `SettingsUITests`, `AppVersionUITests`, `NoProfileUITests`. Expected: all pass.
- [ ] **Step 6: Look at the dialog** on screenshots with synthetic data at the standard size and at AX5, in Light and Dark. The message can be read to its end,
  both options can be reached, and the result for Cancel is written down. If AX5 cuts something off, stop and ask the owner.
- [ ] **Step 7: Commit** `feat(15-05): choose between deleting drinks and deleting everything`.

### Task 3: weekly summary after a delete (only if the owner agrees)

**Files:** Modify `drinkpulse/Features/Shell/RootShellView.swift` (about 3 lines)

- [ ] **Step 1:** In the existing `.onChange(of: recoveredData.isSuspended)`, when the value becomes false, also call
  `weeklySummaryService.scheduleIfEnabled(context: modelContext)`. Without earlier drinks it cancels the pending request; after a failed delete it
  schedules the same request again. It works for both scopes and uses the service instance of the shell.
- [ ] **Step 2:** Run `WeeklySummaryServiceScheduleTests` (`scheduleIfEnabled_cancelsPending_whenNoPriorWeekDataAtAll` covers the rule) and
  `DeleteAllDataUITests`. The call itself has no automated test: pending notifications are not visible to a UI test. Say so in the notes.
- [ ] **Step 3: Commit** `fix(15-05): no weekly summary after the drinks are deleted`.

### Task 4: checks and review

- [ ] **Step 1:** Build with zero new warnings. File-size command of AGENTS.md reports nothing. Coverage of `DeleteAllData.swift` is 100 %.
- [ ] **Step 2:** One fresh reviewer checks the whole diff from `3d3f2888`, without real data. Verify each finding before a change.
- [ ] **Step 3:** Fix the important findings, each with a failing test first, and run the affected classes again.

### Task 5: documentation

- [ ] **Step 1:** ADR-0018 is Accepted, so it is not edited. Write `docs/decisions/0020-delete-data-scope.md` as **Proposed**. It amends decision 4 of
  ADR-0018 and says how ADR-0012 decision 3 applies: only the scope that deletes the profile clears the flag. The owner accepts it.
- [ ] **Step 2:** Update `README.md`, `docs/architecture.md`, `docs/domain.md`, `.planning/PROJECT.md` and the wording of REC-14 if it is no longer true.
  In `15-05-NOTES.md` add a dated section: D-19 now applies to `.everything` only. In `15-05-HANDOFF.md` change point 1.5 (new texts) and point 3.3 (do
  not use either option on the iPhone). Update `.planning/STATE.md` and `current-focus.md`, and append to `docs/DEVLOG.md`.
- [ ] **Step 3: Commit** `docs(15-05): delete data with a choice of scope`.
- [ ] **Step 4:** Propose the full suite (recommended: shared shell code and several test classes). Stop before Task 4 of 15-05 and give the owner the list of
  manual checks.
