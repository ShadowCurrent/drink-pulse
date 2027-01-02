# Current Focus

_Update this file at the end of every session._

## Plan 0059: code finished, waiting for the owner (2027-01-02)

The store moves into the App Group by itself, and the configurable widget Drinks by Day counts in it. Everything is in `gsd/v1.5-reliability-hardening`, pushed on 2027-01-02 before the checks on the iPhone are finished. Installed on the owner's iPhone on 2027-01-02, 14:31: moved, comparison `equal`, all drinks. The checks A1 to B5 are running.
Structure in `docs/architecture.md` ("Store in the App Group", "Home Screen widgets"), decision in ADR 0025, log and known limits in `docs/plans/0059-store-in-app-group/execution.md`.

**Next, for the owner, in this order:**
1. Decide about the full suite. The owner said "not for now" on 2027-01-02; it stays recommended, because shared persistence code changed.
2. Check the numbers of the widget by hand. The rules are in `docs/domain.md` ("Drinks by Day widget").
3. Go on with the checks on the iPhone, with the checklist in `plan.md` and its changes in `execution.md` ("Review of the whole branch"), which win. Start the app from the Home Screen, not from Xcode.  Add the new widget only after check A5. Never install an older build as a repair.
   A4 and B3 also have to show "save ok, delete ok", because ADR 0025 requires saving on a locked iPhone; the frozen checklist names only the read (`open-questions.md`).

4. Install the build with ADR 0026 (the widgets keep their content; before, they were empty for half a second after each return from the app), and look at the return and at Today View on the locked iPhone.

After the checks: `retrospective.md`, and the plan becomes completed. If a check fails that cannot be fixed, the owner decides about the retreat in ADR 0025. Push and installation each need the owner's approval.

## Plan 0060: Lock Screen widget, waiting for the iPhone (2027-01-02)

Code finished on the same branch as plan 0059. Open: the checks on a locked iPhone in `docs/plans/0060-lock-screen-widget/execution.md`.

## Plan 0058 completed: Home Screen widgets (2027-01-01)

The Today widget in three sizes reads a summary file that the app writes to an App Group. Structure in `docs/architecture.md`, decision in ADR 0024, log and
`retrospective.md` in `docs/plans/0058-home-screen-widgets/`. Merged into
`gsd/v1.5-reliability-hardening` and pushed on 2027-01-01.

- All unit tests passed (2492). The full suite was recommended and has not been run; the owner asked for the merge without choosing.
- **No separate installation.** What is still unchecked is part of the one installation of plan 0059: A2 compares drinks and profile, B2 covers the locked screen and StandBy; look at the Today widget there too. Still open for the owner: review `927a2667` (`DashboardViewModel`).
- Open: `explicitFolders` in `project.pbxproj` keeps the UI tests in `Features/Templates` from running.

## Plan 0057 completed: drink list and drink templates (2026-12-31)

The user hides types on Add Drink and saves own drinks as templates: in Settings > Drink List, in Add Drink, from a History row and from Edit Drink. The final review is done and its
findings are fixed. Rules in `docs/domain.md`, structure in `docs/architecture.md`, decision in ADR 0023, log and `retrospective.md` in `docs/plans/0057-drink-templates/`. Merged into
`gsd/v1.5-reliability-hardening` and pushed on 2026-12-31.

- **`SchemaV7` is on the owner's iPhone since 2026-12-31** (Debug build of `9ff24c8e`, installed at the owner's request after they confirmed a backup). V7 is frozen: the next change of the
  model needs `SchemaV8`. An older build cannot open the store after the first launch.
- **Next, for the owner:** open the app and compare the number of drinks and the latest entries with before; not confirmed yet.
- Tests: all unit tests passed (2368 Swift Testing and 8 XCTest tests). The owner chose unit tests plus scoped UI tests, one class at a time, and no full suite; it is recommended before the next release build.
- Known limits: Recent looks at the 50 newest drinks only; two older, rare cases in which a rollback uses an outdated backup are in `.planning/codebase/CONCERNS.md`; a drink without a stored time
  zone can close an open template form when the zone changes.

## Plan 0056 completed: log a drink under a searched name (2026-12-29)

The Add Drink search offers its phrase as the name of a new drink: all types when nothing matches, an "Add" row when something matches
but nothing exactly. The final review is done and its findings are fixed. Rules in `docs/architecture.md`, log in
`docs/plans/0056-log-searched-drink/execution.md`. Local commits, not pushed.

- Full suite: the owner chose unit tests plus the UI classes of the changed area (2026-12-29); all 2128 unit test results passed.
- Fixed after the plan: a name, volume or strength picked on a type is no longer lost when the user then edits that of a past drink.
- Fixed after the plan: the Release build, broken since `b6bae987` (2026-12-23), compiles again.

## Plan 0055 completed: drinks keep their time zone (2026-12-25)

Screens follow a change of the time zone, and each drink stays on the day and at the time of the zone it was logged in. The final review is done
and its finding is fixed: the 7-day and 30-day amounts always cover exactly 7 and 30 days. Local commits, not pushed. Rules in `docs/domain.md`
("The day of a drink"), decision in ADR 0022 (Accepted), log and `retrospective.md` in `docs/plans/0055-drink-time-zone/`.

- **`SchemaV6` is on the owner's iPhone since 2026-12-25** (Debug build of `dc302027`, installed at the owner's request). The owner reports that the
  app works after the update. V6 is now frozen; plan 0057 took `SchemaV7`, so the next change of the model needs `SchemaV8`. An older build cannot open the store any more.
- A backup made before the update has no zones. Import it only while the phone is on Polish or German time, because its drinks get the zone of the
  phone. The owner was asked to export a new one after the update; not confirmed.
- Next, for the owner: check the cases in `plan.md` ("Owner hand-check") and row 12 in `execution.md` by hand.
- Tests: all unit tests passed before the last fix, and its four unit classes after it. The full suite was not run (owner decision); the UI classes
  that were not run are listed in `execution.md`.

## Insights refresh and calorie factor (2026-12-24)

Insights follows every change of the drinks at once; Today, Insights and the History calendar move to the new day at midnight;
calories use 7 kcal/g everywhere. Details in `docs/DEVLOG.md`. Open: full suite (recommended, owner decides). The stale Insights after
a time zone change is fixed by plan 0055.

## Phase 15 in progress: restore and surfacing (2026-12-23)

Five plans in four waves in `.planning/phases/15-store-recovery-restore-and-surfacing/`; decisions in `15-CONTEXT.md`, measured
facts in `15-RESEARCH.md`. Executed by gsd-executor subagents (owner, 2026-12-22).

- **Done: 15-02 (no profile).** Without a profile the app shows grams and no limits, and offers one short profile sheet. Rules in
  `docs/domain.md`, results in `15-02-SUMMARY.md`. Pushed on 2026-12-23.
- **Done: 15-01 (reading layer).** The app can list, read, mark as handled and delete a recovered copy; no screen uses it yet. ADR 0018 is
  Proposed. Results in `15-01-SUMMARY.md`. Pushed on 2026-12-23. **Wave 1 is complete.**
- **Done: 15-03 (restore from Settings).** Preview, additive restore, summary, export, dismiss and delete of a recovered copy, and the screen of
  a copy that cannot be read. Rules in `docs/domain.md` ("Restore rule"), results in `15-03-SUMMARY.md`. Pushed on 2026-12-23. **Wave 2 is
  complete.**
- **Done: 15-04 (card on Today).** The card, the list of several copies and the Apple Health question after a restore. Structure in
  `docs/architecture.md` ("Recovered data"), results in `15-04-SUMMARY.md`. Pushed on 2026-12-23. **Wave 3 is complete.**
- **Done: 15-05 (wave 4).** Complete delete, setup starts again, the independent review of the phase and its fixes, the rehearsal with the real
  pre-migration backup (218 drinks), and the new build on the owner's iPhone, accepted on 2026-12-23. The container copy is deleted. Results in
  `15-05-SUMMARY.md`. **Wave 4 is complete; the phase is not closed.** The local commits after the push of 2026-12-23 are not pushed.
- **Done after the review: Delete Data… with a choice** (Delete Drinks Only, or Delete Drinks and Profile). Plan `15-05-DELETE-SCOPE.md`, results in
  `15-05-NOTES.md`. ADR 0020 is Accepted. A crash of the History calendar, older than this work, is fixed too.
- **Next, before the phase closes** (list in `deferred-items.md` of the phase, "Before Phase 15 closes"): the causes of the accessibility
  exemptions with the red AX5 audit, the owner's decision on the full suite (recommended), then the closing steps.
- **Done: the live-store check (2026-12-23).** A process killed inside the first migration lost all drinks but one. Fixed in the coordinator and in
  the sweep, ADR 0021. Local commits, not pushed.
- The owner's manual checks are done: the three amounts, the screens without a profile, the copy screens and the hero with the card.

## Quick task 261222-iza done: stored bad values and negative price (2026-12-22)

Today, Insights, Your Drinks and History open with an unusable amount stored by an earlier import, and the drink can be deleted.
No form and no import stores a negative price. Rules in `docs/domain.md`, decisions in `docs/DEVLOG.md`. Local commits, not pushed.

- The backup leaves out a drink with an infinite volume and says so (quick 261222-o0p).
- Full suite: not needed (owner decision).
- A stored ABV precision other than 1 or 5 works as 5 (quick 261222-o5y).

## Earlier quick task: 261222-i7l, import validation (2026-12-22)

Both importers reject values the app cannot use; a drink with an infinite volume used to crash Today on every launch. Limits in
`docs/domain.md` ("Import limits"), decisions in `docs/DEVLOG.md`. Local commits, not pushed. The codebase map was redone the same day.

## Earlier quick task: 261220-umx, search matches spelled-out umlauts (2026-12-20)

Every name search and its bold part use `SearchTextMatcher`: "koest" finds "Köstritzer", "lomza" finds "Łomża". History matches the
text in memory after a scope-only fetch. Rules in `docs/architecture.md`, decisions in `docs/DEVLOG.md`. Local commit, not pushed.

- The full suite was not run (proposed, owner decides). All unit tests and the scoped UI classes are green.
- Open: search speed on a device with a large history (open-questions.md).

## Earlier quick task: 261220-o00 unsaved changes in Add and Edit Drink (2026-12-20)

Add Drink keeps a draft until the sheet closes, and closing it, or leaving Edit Drink, with unsaved changes asks first. A change
that is put back does not ask. Edit Drink stores untouched fields exactly as they were. Rules in `docs/architecture.md`, decisions
in `docs/DEVLOG.md`. Local commits, not pushed. Scoped tests green.

- Follow-up the same evening: in Dark Mode the Add Drink sheet takes a weaker tint, so its rows stand out (DEVLOG 21:05).
- The full suite was not run (recommended, owner decides). The Add and Edit Drink audits and `DrinkServingRowsUITests` are green.
- Open: VoiceOver escape gesture on a device (open-questions.md).

## Phase 14 complete: store recovery safety net (2026-12-20)

Code review, all unit tests (before the last fixes) and verification are done; UAT 31 of 31. Verification found three gaps,
fixed test-first on 2026-12-19: an empty open after a lost rollback, a silent failure of "Save a Copy to Files", and the
loss of an older backup while the state file is unreadable. Details in `docs/DEVLOG.md`. Local commits, not pushed.

- The full suite was not run (owner: unit tests only); recommended before the milestone closes.
- Release blockers: support address and App Store ID (open-questions.md).

## Earlier task: alcohol-free drinks merged locally (2026-12-19)

Plan 0054 is merged into the local `gsd/v1.5-reliability-hardening`, not pushed: strength from 0 %, "Low or No Alcohol"
capsules in Add and Edit Drink, a label in History, no Apple Health sample at 0 %, and alcohol-free drinks in Your Drinks.
Most Logged now groups by category, name and strength. Rules in `docs/domain.md`. The owner tried it on a real iPhone.

- The full suite was not run (owner: scoped only); recommended before the milestone closes.
- The local prototype branch `proto/alcohol-free-toggle` is no longer needed.

## Earlier task: Your Drinks built and accepted (2026-12-18)

Plan 0053: card and screen in Insights with tested calculations, and Guideline Comparison on the weekly limit with six
guidelines. Accepted on a real iPhone, merged and pushed the same day. The owner skipped the full suite.

## Earlier task: bold match in search results (2026-12-18)

Add Drink (types, "From your history") and the History search draw the matching part of a name in bold
(`AttributedString(_:emphasizing:)`). Scoped tests green, local commit, not pushed. Accessibility audits not run.

## Earlier task: exact stored strength, Edit Drink keeps all values on a type change (2026-12-18)

The stored ABV is never rounded: History, Recent, history search and the wheels show the full value (5.25 %), and an
untouched value is saved as it was. A type change in Edit Drink changes only the type and icon. All unit tests and
the Add / Edit Drink accessibility audits are green; pushed.

- **Open:** the full UI suite was not run.

## Earlier quick task: 261218-ifg Add Drink history search (2026-12-18)

The Add Drink search also lists past drinks by their own name ("From your history", whole history, at most 10).
The search field is always visible under an inline title. Step 2 keeps the strength of a history or Recent drink at
0.1 %, also at the 0.5 % step (replaced the same day by the exact value, see above). Scoped tests green, local commits, not pushed.


## Earlier fix: iPhone Duo "Today" button and tab bar on swipe back (2026-12-17)

"Today" in Insights and the History calendar is the shared `TodayToolbarItem`: the word in a horizontal bar,
today's date in a circle, such as "THU 24", in Duo's vertical bar (owner decision 2026-12-24). On Duo's vertical bar the tabs come in when the finger lifts, never during the drag. Checked by the owner on Duo. Full suite not run.

## Earlier fix: Settings option lists in brand colours (2026-12-16)

At accessibility text sizes the five Preferences pickers push `ServingOptionList` (brand page and rows, Light and
Dark) through the shared `PreferencePicker`. Standard sizes keep the Form menu. Full suite not run.

## Earlier fix: guideline list in brand colours (2026-12-16)

Settings > Guideline pushes `GuidelineSelectionView` (brand page and rows, Light and Dark) instead of the system
picker list. Replaces decision D0043-3.

## Earlier quick task: 261216-i0q reminder weekdays (2026-12-16)

Settings > Notifications: "Log Reminder" has a weekday picker under the time (`ReminderDaysRow`,
`ReminderWeekdays`, one request per weekday in `ReminderService`). Scoped tests green, local commits, not pushed.

- **Open:** full-suite decision (owner). Swift Testing UI tests (Xcode 27.3) are blocked by FB25692723; recheck on
  the next Xcode and then move UI tests off XCTest.

## Status: v1.5 Phase 14 built, all 5 plans done (2026-12-13)

**2026-12-13:** 14-05 done: the safety net is proven end to end on real files (backup, rollback with
evidence, per-build block, new-build retry) and the REC-16 disk use is measured (bounds amended by the owner to
peak 4.5 x / persistent 3 x, preflight 4.5 x). Fixes: locked during the backup copy -> `locked`; a failed custom
last stage is rolled back. ADR-0017, architecture, requirement and roadmap amendments written.

- **Done 2026-12-19:** UAT 29 of 29, device checks included.
- **Next:** the phase verifier (14-VERIFICATION.md), full-suite decision, then Phase 15 (recovered-data UI).
- **Open:** support address and App Store ID constant (release blockers).

## Historical: v1.5 Phase 14, 14-04 (2026-12-12)

**2026-12-12:** 14-04 (store-open coordinator) done. `makeContainer` runs `StoreOpenCoordinator`: backup and journal
before a migration, probe-decided failure handling, resumable `StoreRollback` (evidence kept, restore in the next
process, build blocked), one out-of-space retry per build counted after the preflight. New `QuiescentStoreReader`
and `CurrentSchemaDigest`. Final review by a fresh reviewer subagent: 4 Important fixed test-first, 7 minors deferred
(14-04-SUMMARY.md). Scoped tests green, 0 warnings, local commits.

- **Next:** execute 14-05 inline in a new session, plus the owner-assigned fix "locked during backup
  copy reported as unknown" (open-questions.md) (end-to-end failed migrations, REC-16 disk proof, ADR-0017, living
  docs, device checklist, full-suite proposal).
- **Open:** real App Store support address (release blocker, 14-05 records it); whether a custom last stage's
  `didMigrate` runs after the metadata commit (completed-migration guard); device checks; full-suite decision.

## Historical: v1.5 Phase 14, 14-03 (2026-12-12)

**2026-12-12:** 14-03 (functional blocking screen and retry policy) done. `ContainerLoader` owns the store open
(one-shot, single-flight) and the D-06 retries; `StartupErrorView` renders a `StartupErrorScreenModel` with every
D-09..D-14 action wired (Retry, Save a copy, Email, Share, Check for update, Copy address). Owner decisions: Copy
address = UIPasteboard behind `PasteboardWriting`; support address = later (placeholder stays). Final review by a
fresh reviewer subagent: 2 Important fixed test-first, 6 minors deferred (14-03-SUMMARY.md). Scoped tests green,
0 warnings, local commits.

- **Next:** execute 14-04 (open coordinator) inline in a new session; it must fill `StartupDiagnostics.marker` and keep
  `storeURL` set for corrupt stores.
- **Open:** real App Store support address (release blocker, 14-05 records it); device checks for the locked variant,
  Share/Save a copy sheets and protection class (14-05); full-suite decision.

## Historical: v1.5 Phase 14, 14-02 (2026-12-12)

**2026-12-12:** 14-02 (disk-side recovery mechanics) done: state file with journal and failure marker, build identity,
verified single-latest pre-migration backup with all-or-nothing restore, export copies, recovery manifest and
retention rule, free-space preflight. Units only, not wired yet (14-04). Scoped tests 59/59, 0 warnings, local commits.
Run as a one-off superpowers experiment (token comparison with 14-01).

- **Note for 14-04:** the production `verifyCopy` must handle a backup copy without `-wal`/`-shm`: a read-only
  `quick_check` fails on it.
- **Next:** execute 14-03 inline in a new session (superpowers executing-plans + TDD, fresh reviewer subagent at the end).
- **Open:** `SystemProtectedData` on a locked device; protection class on copies (device only, 14-05); full-suite
  decision (proposed: unit-only now, full at 14-05).

## Historical: v1.5 Phase 14, 14-01 (2026-12-12)

**2026-12-12:** 14-01 (diagnose-only store open) done. A failed open now throws a typed `StartupError` classified from
read-only probes (`StoreProbe` + `StoreDiagnosis`, D-02); no store file is moved, renamed or deleted; the automatic
move-aside and the count-based trim of `RecoveredStores` are gone. `ProtectedDataService` added. Scoped tests green,
0 warnings, local commits only. Note for 14-02/14-04: the `-shm` changes bytes on any open attempt (SQLite WAL index),
so "byte-identical" checks compare main + `-wal` by bytes and `-shm` by size.

- **Next:** execute 14-02 inline in a new session (GSD plan, no superpowers skills).
- **Open:** `SystemProtectedData` on a locked device; full-suite decision (proposed: unit-only now, full at 14-05).

## Historical: v1.5 Phase 13 complete; next Phase 14 (2026-12-11)

**2026-12-11:** Phase 13 (UI-test stabilization) closed. UAT 8/8 passed (owner decisions D13-07, D13-08, D13-02 known
gap). Incremental code review of 08fc201b: 0 critical, 0 warning, 2 info. Re-verification passed (UIT-01..03); ROADMAP,
STATE and REQUIREMENTS marked complete. Open review items stay in 13-REVIEW-DISPOSITION.md (WR-01 blank serving value,
WR-02 D13-04 page scope). The regression gate ran no tests (no test command configured; full suite was green earlier).

- **Next:** `/gsd-plan-phase 14` (store recovery safety net; 14-CONTEXT.md already exists).

## Historical: v1.5 Phase 13 executed, 15 of 15 plans; full suite green (2026-12-11)

**2026-12-11:** the owner-approved full suite passed in one run on the iPhone 18 Pro simulator (iOS 27.2): 1573 tests
(MCP count), 1557 passed, 0 failed, 16 skipped (the opt-in accessibility audit, D11-26). Recorded in 13-15-SUMMARY.md.

- **Next:** in a new session, `/gsd-execute-phase 13`: all 15 plans have a SUMMARY, so it routes straight to
  verification (`13-VERIFICATION.md`, then ROADMAP/STATE complete); `/gsd-verify-work 13` if `human_needed`. Ask the
  owner before the regression gate runs any tests (full suite already green). Then Phase 14 (store recovery safety net).

## Historical: v1.5 Phase 13, 13-15 (2026-12-10)

**2026-12-10:** 13-15 closed the phase work. The D1 harness tests in `SheetDismissTabSwitchUITests` passed 5 of 5
isolated runs per method without the old simulator crash, so their guard is gone and they run in the normal suite. The
closeout sweep ran 14 classes; all are green on their newest run. Two audit classes (Settings standard, History search
standard) failed on `dynamicType` before a simulator restart and passed after it. All Phase 13 todos are closed. Local
commits, nothing pushed.

- **Open:** audit `dynamicType` false positives after long simulator sessions, and the rare History search AX5 failure
  (open-questions).
- **Next:** the owner runs the full suite in a new session (decision 2026-12-10) and records it in 13-15-SUMMARY.md;
  then GSD verify Phase 13, then Phase 14 (store recovery safety net).

## Historical: v1.5 Phase 13, 13-14 (2026-12-10)

13-14 put the owner's audit exemptions in code (D13-01, D13-04, D13-05), counted every system-control exemption,
removed D11-31 from the History calendar and search audits (D13-06) and fixed the History search no-results title.

## Historical: v1.5 Phase 12 executed, pending verification (2026-12-07)

**2026-12-07:** milestone v1.5 (Reliability Hardening), branch `gsd/v1.5-reliability-hardening`.
Phase 12 (test foundation and error characterization) has all six plans executed; the GSD
verify/complete step is next. Everything is in `drinkpulseTests/Domain/Persistence/`; no production
file changed. Scoped Persistence set 100/100 and the unit target 1310/1310 green on the iPhone 18 Pro
simulator (iOS 27.2), 0 warnings. The owner chose the unit run instead of the full suite. Local
commits only, nothing pushed.

- **Next:** verify Phase 12, then Phase 13 (UI-test stabilization) or Phase 14 (store recovery
  safety net) in the order `.planning/ROADMAP.md` gives.
- **Phase 14 inputs from Phase 12:** `StoreFailureFixture` (eight categories, self-cleaning),
  `StoreMetadataReader` (read-only `SQLite3` probe, to move into `Domain/Persistence/`),
  `PinnedOutcome` and `StoreErrorShape.expect` for classifier tests, the reference table
  `.planning/phases/12-test-foundation-and-error-characterization/12-ERROR-SHAPES.md`, and the five
  golden digests in `GoldenSchemaTable` as the known-schemas list.
- **Phase 17 inputs:** freeze SchemaV5 without changing its golden row, add a V6 golden row, a
  `VersionCoverage.v6` registry entry and a V5 legacy migration test.
- **Open:** golden V5 digest versus the owner's device store (Phase 15 device acceptance);
  sidecar-dependent probe results unverified on a device (see open-questions).

## Historical: tab reselect + tab bar visibility on `main`, owner-approved on device (2026-11-29)

**2026-11-29 evening:** ad-hoc work on `main`, commits d940ba8..a7fc341f, owner-approved on device.
Formalized as quick task 261129-thz (local commits, nothing pushed): diff reviewed (rules, accessibility,
Apple documentation; findings in the SUMMARY and open-questions), unit-test gaps filled (reveal path,
scroller filters, foreground and appearance triggers), scoped Xcode MCP runs green on the iPhone 18 Pro
simulator, 0 warnings, no production code changed. Next: the owner's decisions in open-questions
("Tab reselect and tab bar visibility"); the full suite is still owed (owner decision).

- **Tab reselect** (`Features/Shell/TabReselect.swift`, `TabReselectScroller.swift`, called from
  `UIKitTabShell.Coordinator.tabBarController(_:shouldSelectTab:)`): tapping the selected tab pops a
  pushed screen to root, else scrolls to top with the large title expanded (no downward dip).
- **Tab bar visibility** (`Features/Shell/TabBarVisibility.swift`): hidden exactly while the selected
  tab has a pushed screen (History Edit Drink + type list, the Settings guideline picker at every size,
  the other Settings pickers at AX sizes; owner override of HIG Tab bars). Recomputed, never toggled:
  root `viewWillAppear`/`viewWillDisappear` (`HistoryHostingController`, `TabBarVisibilitySync` behind each SwiftUI tab root), tab selection,
  `viewIsAppearing`, `UIScene.willEnterForegroundNotification`. On pop the bar fades and slides in with
  the swipe progress (`animateAlongsideTransition(in:)`), tappable only after the pop; cancelled swipe
  hides it without a flash; Reduce Motion fades only. iPhone Duo's vertical bar stays hidden during the
  drag and comes in with the system animation when the finger lifts. `HistoryPushedHostingController` was removed.
- **Next (owner-agreed 2026-12-05): audit execution grouping** in `.planning/AUDIT-BACKLOG-2026-11-30.md`, section "Execution grouping". Groups 1 (M13, M2) and the runnable part of group 2 (M1 done, M10 tried and reverted) are complete and pushed. Remaining, in suggested order (full list in the backlog subsection "Remaining after 2026-12-05"):
  1. Group 2 rest: M7 done 2026-12-05 (quick 261205-twe: band "0%", "No drinks in previous <period>"; on 2026-12-06 the owner changed the running period to compare with the whole previous period; local commits, nothing pushed); M9 closed 2026-12-05 (quick 261205-twf, owner option C: the guideline alert card stays non-tappable, docs only). Group 2 is complete.
  2. Group 3: one phase "Search and suggestions" (M11 + M12).
  3. Outside groups: M3 done 2026-12-06 (quick 261206-jaa: `Calendar.days(in:)` normalises each step to the start of day, Insights `monthlyBuckets` uses it; local commit, nothing pushed). M6 done 2026-12-06 (quick 261206-k7q: raw-key regression on all periods and `value`, future slots hidden from VoiceOver and the Audio Graph, weekday chart labelled, one value formatter with a unit-aware Audio Graph axis; cause was already fixed by `3a885bae`; spoken proof stays with M5; local commits, nothing pushed; new TODO: app-wide locale-aware number formatting, owner decision). Remaining: M8 (own accessibility phase).
  4. Owner actions: M4 full suite + coverage (once, after the batch and the phase), M5 device session.
  5. Optional: retry M10 parallel UI tests now that the `DeleteAllDataUITests` parallel failure has a likely cause; `ReminderSettingsUITests` toggle still unexplained.
  S10 and S14 skipped (owner decision).
- **Audit S1-S3 done (quick 261130-e6p, local commits):** export fetch failure shows "Export Failed" and no empty backup is written, an unreadable DrinkControl CSV shows "Import Failed", and the Data section footer warns that exports contain health data. Remaining audit batch items S4-S9 are separate quick items (see `.planning/AUDIT-S-BATCH.md`).
- **2026-11-30, quick 261130-e6q, audit S4 done:** de-dup tie and clock-skew tests pinned for events, templates and the profile, fetch failures in the sweep, the insert-time guard and the profile de-dup are logged (`PersistenceFetch`), winner rule unchanged, nothing pushed, full suite still owed.
- **2026-12-05, quick 261205-9xc, audit S11 done:** one percent helper (`DPPercent`, round to nearest-even plus a guard on the shared limit rule) on every percent site, R13 acked, percent question closed, scoped tests green on the iPhone 18 Pro simulator, nothing pushed, full-suite proposal pending the owner.
- **2026-12-05, quick 261205-fjy, audit M1 done:** Delete All Data removes Apple Health samples first, deletes per object and saves once in one do/catch (rollback on failure), clears `RecoveredStores` only after the save, and shows an error alert or a Health-failure warning; scoped tests green on the iPhone 18 Pro simulator. Follow-up the same day: both alerts covered by UI tests, a History crash on detached events after Delete All Data fixed (`ConsumptionEvent.isDetached`), all unit tests 1176/1176 green (owner chose the unit run instead of the full suite). Pushed to `origin/main` (d1df8393) on owner approval.
- **Unknown:** the device-only cause of the bar once found hidden on a root screen after a long
  background (not reproduced); the foreground recompute repairs it; `Shell` log category records changes.
- **Consequence:** pop-to-root on reselect is now unreachable (no bar on pushed screens); the code stays as is by
  owner decision 2026-12-04 (S12). No ADR is written for hiding the bar: the DEVLOG entry of 2026-11-29 16:55 is the record.
- **Trial branch** `trial/swiftui-tabview` (03fc1fb, native SwiftUI TabView): owner found it the same, never merged,
  deleted locally on 2026-12-04 (owner decision, S13). Restore: `git branch trial/swiftui-tabview 03fc1fb6` (works while the commit object exists).
- **Scoped tests (all green on iPhone 18 Pro sim, quick 261129-thz):** unit `TabBarVisibilityTests`,
  `TabReselectTests`, `TabReselectScrollerTests` (28 tests); UI `UIKitTabShellUITests` (7),
  `EditDrinkPushUITests` (6), one UI class per run.

## Historical: UIKit-owned History header on `feature/history-uikit-header` (2026-11-29)

**2026-11-29:** quick task 261129-ggr on branch `feature/history-uikit-header` (local commits, nothing
pushed). The History bar is owned by UIKit (ADR-0015): a navigation controller rooted at a
`UIHostingController` subclass, a `UISegmentedControl` in the title view, a native `UISearchController`
with scope bar and results controller, and rows and Edit Drink pushing and popping through a UIKit
navigator. The 350 ms segment-swap delay is gone. Quick task 261129-ggs (done, local commits): the History
UI tests address the header by identifier (`history.segment`, `history.search.field` and so on), the
audit exemption is re-keyed, and three new tests guard the immediate swap, the results controller and
the result-row push. The History UI classes are green except two pre-existing audit findings (calendar
standard `dynamicType`, search AX5 empty-state contrast). Next: the owner device checks in
open-questions and the owed full suite (owner decision).

**2026-11-29:** quick task 261129-0u3: the shell tab bar is a UIKit `UITabBarController` with flattened
template bitmaps (outline icons, filled selected icon, ADR-0014). The earlier note that it sat on
unmerged branch `try/uikit-tab-lens` was stale: `git branch --contains eb9142e` lists `main`. Owner checks
pending: the hardened bar on the physical device and whether to amend AGENTS.md.

**2026-11-29:** quick task 261129-df8, equal-height MetricTile pairs on Today (one modifier change in
`MetricTile`, new `DashboardTilePairHeightUITests`); local commits, nothing pushed.

**Owner checks pending:** the hardened bar on the physical device (live fill under the pill, icon
size at larger text sizes, dark appearance, Large Content Viewer), whether to amend AGENTS.md, the
26 pt cap versus fixed-size icons, and whether to merge `try/uikit-tab-lens` into `main`.

## Historical: keyboard dismiss button added (2026-11-27)

**2026-11-27:** quick task 261127-phg on `main` — a Hide Keyboard button above the keyboard on
Add Drink step 2 (name, notes, price) and on Edit Drink (name), plus interactive
scroll-to-dismiss on both forms. New `keyboardDismissButton(_:)` modifier in `DesignSystem/`,
`keyboard.hide` = "Hide Keyboard". Four new UI tests plus the Custom Name, Currency and Edit
Drink push regression classes: 12 of 12 green on the iPhone 18 Pro simulator, 0 warnings. Scoped
run only; nothing pushed.

**Next:** remaining owner decisions — the onboarding audit contrast issues (open-questions, plan
0048 follow-ups) and when to run the full suite + coverage on `main`.

## Historical: date of birth removed (2026-11-27)

**2026-11-27:** quick task 261127-l7y on `main` — date of birth removed from the UI (onboarding
About You, Settings Profile), the model (`SchemaV4` frozen, new `SchemaV5` + lightweight
`v4ToV5`; stored dates are deleted on first launch) and the export (bundle version stays 2;
older backups with the key still import). Unit target 864/864 green, scoped Onboarding and
Settings UI tests green, 0 warnings.

**Next:** remaining owner decisions — the onboarding audit contrast issues (open-questions, plan
0048 follow-ups) and when to run the full suite + coverage on `main`.

## Historical: `ui-revamp` merged into `main` (2026-11-27)

**2026-11-27:** `ui-revamp` (native UI port, plans 0042–0052, onboarding no-swipe fix) merged
`--no-ff` into `main` without the planned checkpoint — owner decision. Still open, now on `main`:
full test suite, coverage report, accessibility audit classes (onboarding audit 3 of 4 red,
pre-existing).

**Next:** owner decisions — the onboarding audit contrast issues, and when to run the full
suite + coverage on `main`. (The `dateOfBirth` decision was settled: removed, see above.)

## Historical: onboarding no-swipe fix done (2026-11-27)

**2026-11-27:** About You flicker fixed on `ui-revamp` — onboarding steps are no longer paged
`TabView` pages; the step is shown directly with a direction-aware push and changes only
through the buttons (supersedes D0048-5, DEVLOG 2026-11-27 14:10). Owner-confirmed on device.

**Next:** owner decisions — `dateOfBirth`: require or remove (open-questions); the onboarding
audit contrast failures (pre-existing, open-questions plan 0048 follow-ups).

## Historical: Debug-only Developer menu (plan 0052) completed (2026-11-26)

**2026-11-26:** plan [0052](../../docs/plans/0052-developer-menu/plan.md) executed on
`dev/0052-developer-menu` (from `ui-revamp`): Settings "Developer" section (Debug only) with
"Replay Onboarding" as a rehearsal (no profile write, entrance replays); `UITestSeed` Debug only
with a Release stub. Scoped tests green; Release build clean.

**2026-11-27:** owner verified on device; pre-merge review fix (Health-step toggles stay local
in a rehearsal; `@Entry` closure warning fixed); merged `--no-ff` into `ui-revamp` and pushed
on the owner's word.

**Next:** plan the store-recovery restore path + profile robustness (open-questions, "Store
recovery …" and OBS-C), or the `ui-revamp` → `main` checkpoint — the owner's decision.

## Historical: native UI port, step 11 (cleanup, plan 0051) completed (2026-11-26)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.
All port steps (2–11) are done.

**2026-11-26:** plan [0051](../../docs/plans/0051-cleanup/plan.md) executed on
`port/0051-cleanup` and merged `--no-ff` into `ui-revamp`: deleted unused glass / colour / title
tokens, 10 unused view-model members and preview templates and 21 dead catalog keys; `Calendar.days(in:)` moved to
`Domain/`; plan 0050 minors 1, 3, 5; living docs. Scoped tests green, no full suite, no
coverage (D0051-7). Fresh review: 0 Critical / Important, 3 Minor deferred.

**Open:** push `ui-revamp` only on the owner's word; DST-at-midnight gap in
`Calendar.days(in:)` (open-questions, calculation change).

**Next:** the `ui-revamp` → `main` checkpoint (full suite, coverage, audit classes, device
pass) — the owner's decision.

## Historical: native UI port, step 10 (alcohol-free day rule, plan 0050) completed (2026-11-26)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-26:** plan [0050](../../docs/plans/0050-alcohol-free-day-rule/plan.md) executed on
`port/0050-alcohol-free-day-rule`: one Domain rule `AlcoholFreeDayRule` (counting starts on the
first log day, today counts only with alcohol, no future days, heavy day ≥ 60 g) used by
Insights ("Alcohol-Free Days", "Longest Alcohol-Free Streak", "Heavy Days") and Today
("Alcohol-Free Streak", "Alcohol-Free This Month"); a period with no counted day shows "–".
Rule documented in `docs/domain.md`. Full suite skipped by the owner; scoped runs green;
`AlcoholFreeDayRule.swift` 100 % covered.

**Open:** owner hand-verification of the seven spec examples (open-questions "Plan 0050
follow-ups"); push only on the owner's word.

**Next:** port step 11 per plan 0040.

## Historical: native UI port, step 9 (copy pass, plan 0049) completed (2026-11-25)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-25:** plan [0049](../../docs/plans/0049-copy-pass/plan.md) executed on
`port/0049-copy-pass`: Settings labels in Title Case ("Strength Step", "Daily Reminder", …),
section header "Health Guideline", "Weekly check-in" → "Weekly Summary", one neutral weekly
notification body ("Your weekly summary is ready."). Owner decisions: D0049-2 body only,
D0049-3 header (the footer was dropped after a `dynamicType` audit issue), D0049-4 Title Case
outside the VOICE table deferred, D0049-5 scoped tests only.

**Open:** owner copy decisions and device check (open-questions "Plan 0049 follow-ups"); merge
into `ui-revamp` after the final review; push only on the owner's word.

**Next:** port step 10 (streak calculation) per plan 0040.

## Historical: native UI port, step 9 planned and frozen (2026-11-25)

Plan 0049 written and frozen on `port/0049-copy-pass` (from `ui-revamp` at `e8cdfd9`).

## Historical: native UI port, step 8 (Onboarding and first run, plan 0048) completed (2026-11-25)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-25:** plan [0048](../../docs/plans/0048-onboarding-first-run/plan.md) executed on
`port/0048-onboarding`: sex required, only reachable pages, date of birth behind "Add", Frost
cards and VOICE copy; onboarding is a full-screen cover over the shell; Today's first-run
entrance, arc track draw and a success haptic on Done. Owner decisions in the session: D0048-18
(element-less contrast on onboarding recorded as warnings) and D0048-2 left to the device check.
Scoped `RunSomeTests` only (D0048-15), no coverage.

**Open:** owner device checks (open-questions "Plan 0048 follow-ups"). Plan 0048 is merged into
`ui-revamp` and pushed.

**Next:** port step 9 (copy pass, incl. the "Weekly Summary" rename) per plan 0040.

## Historical: native UI port, step 8 planned and frozen (2026-11-25)

Plan 0048 written, accepted and frozen on `port/0048-onboarding` (from `ui-revamp` at
`4ab843c`).

## Historical: native UI port, step 7 (Add / Edit Drink, plan 0047) completed (2026-11-25)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-25:** plan [0047](../../docs/plans/0047-add-edit-drink/plan.md) executed on
`port/0047-add-edit-drink`: Add Drink list with Recent and search, shared serving section and
Pure Alcohol row, Edit pushed inside History with Log Again / Delete Drink, Log Again writes to
Apple Health. Add and Edit audit classes green. Coverage skipped (owner).

**Open:** owner follow-ups and device checks (open-questions "Plan 0047 follow-ups", plan 0047
"Device check"); merge into `ui-revamp` after the final review; push only on the owner's word.

**Next:** port step 8 (onboarding and first run), with the full suite at its end.

## Historical: native UI port, step 6 (Today / Insights, plan 0046) completed (2026-11-21)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-21:** plan [0046](../../docs/plans/0046-today-insights/plan.md) executed on
`port/0046-today-insights` and merged into `ui-revamp` (not pushed): Today and Insights are card
screens on the Frost tint with system components (hero arc + cut-out glyph, tiles, `Gauge` limit
rows, charts with slot identity and a daily-limit rule, Insights empty state, period "Today"
button, VoiceOver announcement); the tab is called "Today". Audit classes for Today, Today over
limit and Insights are green; `ViewThatFits` / lazy adaptive grids are no longer used around text
(audit). Owner: Settings keeps no `+`.

**Owner, 2026-11-21:** built on "iPhone Dawid"; step 6 provisionally accepted, UI corrections
come later in a separate pass.

**Open:** owner device checks and the percent-rounding question (open-questions "Plan 0046 open
items"); coverage skipped (owner).

**2026-11-21 (evening):** final superpowers review of plan 0046 done; fixes on
`fix/0046-review` (UK chart rule captioned "Daily average", Review focus 3 pin corrected), merged
into `ui-revamp`, not pushed. Minors in plan 0046 `execution.md`.

**2026-11-23:** Add Drink step 1 redesign accepted in the prototype (round 22: Recent +
sectioned presets without servings + search); open details in open-questions "Plan 0047 input".

**Next (then):** port step 7 (Add / Edit Drink, plan 0047). Full suite at step 8.

## Historical: native UI port, step 5 (History, plan 0045) completed (2026-11-21)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-21:** plan [0045](../../docs/plans/0045-history/plan.md) executed on `port/0045-history`
and merged into `ui-revamp`, pushed to `origin` with the paging fix (`ec916f0`): picker in the bar, inset-grouped day sections with
totals, count-based list paging (50 events a page, fixed after the merge on
`fix/history-pagination`), native swipe / context-menu row actions, native `.searchable`
with scopes, `UICalendarView` calendar (`DecoratedCalendar`) with risk marks, Frost tint, empty
state with "Log a Drink".

**Owner decisions this step:** no full suite, scoped runs of the changed areas only; recorded audit
exemptions for system-owned History controls (`HistoryAuditSystemControls`). Coverage not measured.

**Open:** two History audit findings (open-questions); the two History edit UI tests (existing
entry); owner device checks for plans 0042–0045 (larger test pass).

**Next:** plan 0046 (port step 6, Today / Insights). Full suite at step 8.

## Historical: native UI port, step 4 (Shell, plan 0044) completed (2026-11-21)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-21:** plan [0044](../../docs/plans/0044-shell/plan.md) executed on `port/0044-shell` and
merged into `ui-revamp` (not pushed): `RootShellView` is a plain `TabView` that injects
`\.addDrink` and `\.drinkLogged`; Today, Insights and History own a `+` (`AddDrinkToolbarItem`,
`.primaryAction`, `.glassProminent`); Settings has none; one logging haptic in the shell
(`LogFeedback`: `.warning` when a drink crosses the daily limit, else `.success`); `withMotion`
is the single animated-mutation helper; `AuditBarControls` holds the round 21 bar-control
exemption. Built and launched on the owner's iPhone ("iPhone Dawid") for a later check.

**Owner deferred testing:** the plan 0044 scoped gate run (all Task 1–4 classes together plus
`DashboardUITests`, `InsightsUITests`, `HistoryInteractionUITests`) and the final whole-branch
review were not run; coverage not measured (owner said skip). In open-questions.

**Owner device checks deferred to a larger test pass:** plan 0042 (arc sweep, Reduce Motion,
Frost accent, risk tones), plan 0043 (VoiceOver on the guideline picker and denied footers, AX5
pickers), plan 0044 (logging haptic success / warning, no haptic on sheet open, `+` placement in
Light / Dark, none on Settings, Large Content Viewer on `+` at AX5, logging motion and Reduce
Motion).

**2026-11-21:** plan [0045](../../docs/plans/0045-history/plan.md) (port step 5, History)
written, owner accepted, frozen (`in-progress`) on `port/0045-history` (from `ui-revamp` at
`699c9d6`). Owner decisions: D0045-2 year only outside the current year, D0045-5 full-swipe
Delete without undo, D0045-6 Edit stays a sheet until step 7, D0045-10 History copy from
`VOICE.md` in this step.

**Next:** execute plan 0045 (Tasks 1–7, superpowers `executing-plans` inline) on
`port/0045-history`; full suite at its end (plan 0040 checkpoint).

## Historical: native UI port, step 3 (Settings → Form, plan 0043) completed (2026-11-20)

Active work is the native UI port (plan
[0040](../../docs/plans/0040-native-ui-port/plan.md)) on the integration branch `ui-revamp`.

**2026-11-20:** plan [0043](../../docs/plans/0043-settings-form/plan.md) executed and completed on
`port/0043-settings-form`: Settings is a system `Form` (section views in
`Features/Settings/Components/`, Notifications merged, guideline `.navigationLink` picker, Frost
tint, rounded large title); the glass Settings components are deleted. Settings audit class green
in standard, dark and AX5.

**2026-11-21:** merged into `ui-revamp` (`bb15e91`), not pushed. Denied footer text now uses
`Color.dpDeniedText` (asset `DeniedText`, Light #B3261E, Dark #FF6961, >= 4.5:1 on the Frost
page; owner choice). Device check on the owner's iPhone: Settings tint and large title pass.

**Owner decisions deferred:** the provisional AX5 exemption for the five Preferences picker labels
(`SettingsDynamicTypeUITests`); a design-system name for the contrast-safe secondary ink
(`dpSecondaryText`) before step 11. Both in open-questions.

**Owner device checks deferred to a larger test pass:** plan 0042 (arc sweep from 0, Reduce
Motion, Frost accent, risk tones) and plan 0043 (VoiceOver on the guideline picker and denied
footers, AX5 pickers).

**2026-11-21:** plan [0044](../../docs/plans/0044-shell/plan.md) (port step 4, Shell) written,
owner accepted, frozen (`in-progress`) on `port/0044-shell` (D0044-2 explicit `drinkLogged`
action, D0044-5 no accent wash until steps 5 / 6: both accepted).

## Historical: native UI port, step 2 (design tokens, plan 0042) completed (2026-11-20)

Plan 0042 completed on `port/0042-design-tokens` and merged into `ui-revamp`: `RiskLevel.tone`,
Frost `AccentColor` / `Brand`, tint and surface helpers, `BrandCardStyle` + `CardMetrics`,
rounded title helpers, animatable arc; design rules and audit policy in `docs/architecture.md`.

## Historical: Phase 11 (iOS 27 Release Verification) all 24 plans executed (2026-11-18)

Phase 11 finished its gap closure (plans 11-12 to 11-24). MOD-04, VER-01, VER-02 and VER-03 are recorded complete (with
named exceptions, limitations or open items below). Next step: re-run the phase verifier for Phase 11, then milestone
closure. Toolchain: Xcode 27.2 (build 27B52), Apple Swift 6.4.2, iphoneos and iphonesimulator 27.2 SDKs, deployment target
27.0, iPhone 18 Pro simulator on iOS 27.2. Everything is simulator evidence; no physical device was used. Source of every
figure: [11-EVIDENCE.md](../../.planning/phases/11-ios-27-release-verification/11-EVIDENCE.md), sections Gap closure
(plans 11-12 to 11-24) and Requirement outcome. Final build hash 3f70ff6.

- **MOD-04 complete:** Debug and Release device-SDK builds of the final tree have app-owned deprecation warnings 0 (the
  Release simulator-SDK build was not run, D11-20, L-07; the Release rebuild on the final tree was D11-32).
- **VER-01 complete with named exceptions:** final full run (plan 11-23) 888 tests, 866 passed, 4 failed (DL-T01 to
  DL-T04, all known), 18 skipped by gate. **Open: Domain coverage is 90.06 percent against its 100 percent target**
  (DL-W01, DL-W07, WINDOWS.md row 7). Coverage was not re-measured at the final tree; the historical 94.65 percent of plan
  11-05 is carried (owner accept-debt, D11-33).
- **VER-02 complete with named limitations:** L-01 to L-04 and L-09, plus L-05 to L-08.
- **VER-03 complete with open items (owner confirmation 2026-11-18):** the gated audit class passed 16 of 16 and no
  checklist item has the effective result fail. Open: CHK-00, CHK-01, CHK-02, CHK-10 (device), CHK-03, CHK-07 (DL-O19
  only), OBS-A and OBS-C (briefs pending), verifier items T06, T08, T09, T16, T17, T28.
- **New decision records:** ADR 0013 (accessibility motion seam and adaptive layout); D11-23 to D11-33 in 11-CONTEXT.md.

**Next:** re-run the Phase 11 verifier, then milestone closure. Also open: owner decisions on OBS-A and OBS-C, a device
pass for the VoiceOver items, DL-O19, the D1 flash and crash (todo `2026-09-18-...`), the phase-verifier re-runs for Phases
08, 09 and 10 (deferred by D11-01), and the Domain coverage gap.

**Side task done 2026-11-19:** plan 0039 (History List search by custom name, inline field with All / Named /
Unnamed scopes) completed on branch `plan-0039-history-search`, not pushed. It found 5 audit tests that already fail
on `main` (open-questions, "Five accessibility audit tests fail on main"); diagnose them before the Phase 11 verifier
re-run.

## Historical: native UI port planned (plan 0040, draft, 2026-11-20)

The native SwiftUI prototype (`~/Developer/drinkpulse-native-proto`, rounds 1–21) is
accepted by the owner up to round 20; round 21 (accessibility-size alternatives + audit
policy) awaits review. Plan [0040](../../docs/plans/0040-native-ui-port/plan.md) records every
decision, the step order (audit policy → tokens → Settings → Shell → History → Today/Insights
→ Add/Edit → Onboarding → copy → streak calculation → cleanup) and the rules. No app code
changed yet. Owner (2026-11-20): start the port as soon as possible, in parallel with Phase 11
closure on `main`. Workflow (plan 0040 "Workflow"): integration branch `ui-revamp`, one
`port/00NN-…` branch per step merged `--no-ff`, `ui-revamp` → `main` once after step 11,
main checkout (Xcode MCP), ask about push after each step. Round 21 accepted; plan 0038
superseded. Next session (owner: fresh session, superpowers skills inline, not GSD): plan
0041 (step 1, audit policy) on `port/0041-audit-policy` from `ui-revamp`. No ADRs for the port;
design rules go into `docs/architecture.md` in step 2.

## Historical: Phase 09 closed with D1 deferred; next was the Phase 09 re-verification run, then Phase 11 (2026-11-13)

Phase 10 (Data & Platform Integration Modernization) finished all code plans (10-01 to 10-11)
and the owner's device session (plan 10-12). Gates (plan 10-11): zero-warning build,
Thread Sanitizer clean over 21 suites, schema and CloudKit-off guards, full suite 678 unit
and 93 UI tests, 94.61 percent overall coverage.

Device session results on the owner's iPhone (counts and timings only, in
[10-DEVICE-SESSION.md](../../.planning/phases/10-data-platform-integration-modernization/10-DEVICE-SESSION.md)):
in-place upgrade of the real store, import round trip and Apple Health write, edit and delete
all PASS (214 events before and after, no duplicates, one sample per logged drink);
backgrounded reminder tap PASS; detached cold launch near container-load time (Dashboard
appeared in 104 to 118 ms), so the cold-launch todo is closed as not an app-code bug.

Quick task 261112-kvl (2026-11-12) added a version footer at the bottom of Settings; it does not change the Phase 11 focus.

**INT-01 cold-tap re-test passed (2026-11-10, plan 10-14).** The earlier finding was a daily-reminder
tap on a **killed** app opening Dashboard instead of the Add Drink sheet (pre-existing since commit
`ba4b326`, 2026-08-01). The owner decided `sync-assign` in
[10-DECISION-DEVICE-FINDING.md](../../.planning/phases/10-data-platform-integration-modernization/10-DECISION-DEVICE-FINDING.md)
and plan 10-13 assigned the delegate synchronously in `drinkpulseApp.init()`. The device re-test
in [10-DEVICE-RETEST.md](../../.planning/phases/10-data-platform-integration-modernization/10-DEVICE-RETEST.md)
recorded 3 killed-app taps with 3 correct, 1 backgrounded tap with 1 correct, detached launches
with delegate assignment at 5 to 7 ms and Dashboard appeared at 95 to 117 ms (D-17 verdict: near),
and the weekly cold tap as N/A (no natural delivery). The owner accepted residual risk R-03
(three taps are a finite sample). No startup change was made.

**Still open:** a natural weekly-summary delivery on a killed app is unobserved; the Xcode debugger
attach to the iPhone hangs (tooling); `InsightsUITests.test_heroCard_holdsHeight_whenSwitchingToAllTimeScope`
fails on the pre-10-13 baseline too (pre-existing, in open-questions). The plan 10-13 post-merge
run had 683 of 683 unit tests green and 93 UI tests with 2 failures (one a flake that passed on
re-run, one the pre-existing Insights failure), so the full suite was not fully green.
Next: Phase 10 re-verification, then Phase 11 (deprecation-diagnostics closure and release
verification, MOD-04, VER-01 to VER-03).

**Phase 09 closed with D1 deferred (2026-11-13, plan 09-10).** MOD-02 is complete with an explicit exception: the
whole-screen glass flicker and the intermittent iOS 27 simulator `glassEffect` crash (D1) are NOT fixed and NOT
device-confirmed. The owner's reply to the on-device checkpoint was the deferral, so no flicker counts were collected;
UAT test 7 is `skipped`. The D1 todo stays pending. Next: the orchestrator runs `phase complete` and the phase verifier
(regenerates `09-VERIFICATION.md`; do not hand-edit it). Open item: the scheme skip of the two crashing harness tests
(commit `830dcd6`) is confirmed only via `GetTestList`; a full `RunAllTests` run has not yet confirmed it end to end.

**Phase 09 gap-closure D1 deferred (2026-11-13, C013).** Owner decision C013 (`revert-container-only`) removed
the unauthorized Dashboard `GlassEffectContainer` from commit `553ea58` (plan 09-08). It fixes neither the
whole-screen glass flicker seen after Add Drink dismissal and a tab switch, nor the intermittent iOS 27 simulator
`glassEffect` crash; the owner deferred both (D1) to the pending todo
`.planning/todos/pending/2026-09-18-diagnose-dashboard-flash-after-sheet-dismissal.md`. Two harness tests in
`SheetDismissTabSwitchUITests` are skipped in the `drinkpulse` scheme (they crash the simulator); two
`HistoryInteractionUITests` edit tests fail on their own and have their own todo
(`2026-11-13-history-edit-uitests-failing.md`). Plan 09-09 (records and cleanup) is done; plan 09-10 closes Phase 09
with D1 marked deferred. The eight remaining Phase 09 review findings (WR-01 to WR-04, IN-01 to IN-04) are deferred
into `2026-11-13-triage-deferred-phase-09-review-findings.md`.

## Historical: Phase 09 complete (2026-09-19)

Plan 09-03 is complete. On Xcode 27.0 (27A266a),
the iPhone 18 Pro iOS 27 simulator completed the selected Dashboard, Add Drink,
History, Insights, Onboarding, and Settings UI suites: **49 tests passed, 0
failures** in 869.086 seconds. The persistent CLI command was used because the
Xcode MCP test backend has a fixed timeout that is not a valid test result.

The retain record is
[09-RETAIN-EVIDENCE.md](../../.planning/phases/09-swiftui-design-system-modernization/09-RETAIN-EVIDENCE.md).
No production source changed in Plan 09-03. Owner verification confirmed the
remaining human checks, including that the Insights callout does not slide in
either Reduce Motion state. Native Add Drink sheet presentation remains system
behavior and is documented separately. Next: Phase 10 planning.

## Historical: GSD Phase 08 — iOS 27 Baseline & API Inventory

The app and both test targets now require iOS 27.0 in Debug and Release under
Xcode 27.0 (27A266a) with the Apple Swift 6.4 compiler; `SWIFT_VERSION = 6.0`
remains the selected Swift language mode. The reproducible evidence, exact
commands, and named iPhone 18 Pro iOS 27 simulator are in
[08-BASELINE.md](../../.planning/phases/08-ios-27-baseline-api-inventory/08-BASELINE.md).

**Baseline result:** dependency resolution passed, but Debug and Release builds
and the unfiltered full suite each failed before tests began because of the
app-owned `DPArcProgress.swift:33` actor-isolation compiler error. The
`AddDrinkView.swift:5` `@Entry` closure warning is also recorded. Do not describe
this baseline as clean or infer test counts; remediation belongs to Phase 09.

**Historical Phase 07 verification (2026-08-04):** all five
`07-swiftui-list-performance-gesture-audit` plans were verified and signed off:
UAT 5/5 passed (`07-UAT.md`), the security threat register closed 26/26
(`07-SECURITY.md`, threats_open: 0), and `07-VERIFICATION.md` status was
`passed`. Its iPhone 17 Pro suite result is historical evidence, not the active
iOS 27 baseline.

**What landed.** Two blockers: History `ForEach` row identity moved to
`ConsumptionEvent.uuid` (the previous key flips when a duplicated event is
persisted — documented data-loss precedent), and context-menu Delete is now
confirmation-gated, sharing one flag with the new VoiceOver Delete action.
Then the per-render work: three pure value types (`RowUnitContext`,
`EventRowStrings`, `DaySection` + `daySections(_:now:calendar:)`) replaced
per-row profile observation, double formatting, and in-body day grouping;
`EventRowButton` and `GuidelineChoiceRow` each replaced a duplicated hierarchy;
the History list caches its day sections with a three-trigger refresh contract;
an empty initial window with older data now shows a labelled loading row beside
(never instead of) the pagination sentinel. Full narrative in
`docs/DEVLOG.md` (2026-08-04 entry) and the five `07-0N-SUMMARY.md` files.

**Historical backlog:**

1. **Phase 08 evidence and inventory:** use the linked baseline as the only
   active build/test entry point. Keep existing SwiftData data and behavior
   intact while inventorying modernization candidates.
2. **Phase 09 compiler remediation:** fix the recorded `DPArcProgress.swift:33`
   error before recapturing Debug, Release, and full-suite evidence; assess the
   `AddDrinkView.swift:5` warning without changing behavior speculatively.
3. **Domain-layer coverage is below its target**: `Domain/` aggregates to
   89.39% against CLAUDE.md's 100% requirement (worst: `DrinkTemplate.swift`
   46%, `DataTransfer` and `Schemas` files in the 64–77% band). This is
   pre-existing and needs separately scoped work.
4. **Finding A3-1 — `#Index` on `consumptionDate`** — deferred by owner
   decision D-04 = `schedule`. It changes the model's schema hash, so it needs
   `SchemaV5` + a V4→V5 `MigrationStage` + migration tests, never an in-place
   edit of `SchemaV4`.
5. **Pre-GSD plan-0038 is still `in-progress`** in `docs/plans/INDEX.md`; its
   remaining real-hardware verification is historical backlog, not the iOS 27
   build baseline.

2026-11-16: the exploratory audit record was corrected (385 reports, 311 byte-wise distinct keys; 9 of 16 rows ran in dark
appearance and are unreliable); a refreshed baseline follows in plan 11-13.
