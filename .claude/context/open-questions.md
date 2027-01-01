# Open Questions

_Move items here when they arise; remove them when resolved (note the resolution)._

---

## Store in the App Group, free widgets and App Intents (2027-01-01)

Order of work: `current-focus.md`. Nothing here is implemented. ADR 0025 (accepted) and plan 0059 settle the conditions below.

**Decided by the owner (2027-01-01, after the trial):**
- The store moves to the App Group. The simulator trial is not repeated.
- The full history may be in the App Group for the app and its widget. The widget only reads, fetches only the fields it needs, logs no contents and shows none on a locked iPhone. The store stays in iPhone backups.
- No separate test app on the iPhone: the points below are checked on the real app, with a new backup made right before the installation.
- The move is automatic at the first launch after the update, without any step of the user, and as safe as if there were no backup.
- The Today widget stays on the summary file for now. One simple configurable widget reads the store.

**Answered by the trial on the simulator (2027-01-01, numbers in `docs/DEVLOG.md`):** the widget reads reliably while the app writes, needs little memory and time when it filters in the query and reads in
batches, does not migrate with `allowsSave: false`, and the move keeps every drink also when it is interrupted. Backup, migration and restore need a lock between the processes.

**Conditions for the move; settled in ADR 0025:**
1. The widget opens the store with `allowsSave: false` and without a `MigrationPlan`. Never `true`: SwiftData then migrates the store by itself, without a plan and without the backup of the app.
2. The app publishes a marker "ready, schema N"; without a match the widget does not open the store. Apple does not document that `allowsSave: false` prevents a migration, so the marker is the real guard.
3. Move, migration, backup, restore and rollback take an exclusive lock between processes (`flock` worked), and the widget takes a shared one for each short read. To settle: what the app does when it does not get the
   lock, for example because iOS suspended the widget while it held it.
4. The move runs before any container opens: copy the main file and the `-wal` into a temporary folder, compare, then rename the folder once. The old store stays until the new one is confirmed. To settle: when
   it is removed, and that an older build would open the old store.
5. The widget reads `-wal` stores only. Without a `-wal` file a store cannot be opened with `allowsSave: false`. The widget then shows "open the app" and never 0.
6. The widget filters in the predicate and reads in batches (500 at a time), because `propertiesToFetch` saved no memory. It finishes well below 30 s, when iOS ends it.
7. The widget shares the models, not the recovery code: `SystemProtectedData` uses `UIApplication.shared`, which an extension cannot use.
8. Drinks added from a widget are written by the process of the app: an intent with `allowedExecutionTargets` set to `.main`. Not tested with a button in a widget.

**Only an iPhone can answer:**
1. Locked iPhone: an App Intent with the app closed (`StoreOpenCoordinator` is expected to refuse) and with the app in the background; the widget.
2. File protection. The simulator ignores the Data Protection entitlement of the widget. The widget does create a missing `-shm`. If that file gets `NSFileProtectionComplete`, the app could lose access to the store
   in the background on a locked iPhone.
3. Does iOS end the app for a "File Lock" (`0xdead10cc`) when it goes to the background with the store or the lock file in the App Group?
4. The real memory limit of the widget and real times with 5000 and 20000 drinks.
5. Is the store in the App Group part of an iPhone backup, and does it come back after a restore?
6. App Intents with Background App Refresh off, in Low Power Mode, and after the app was swiped away in the app switcher. Apple does not document these cases.
7. Real Siri, Apple Intelligence and Shortcuts; the cold start in a Release build; the widget after a drink was added while the app was closed.

**The owner decides:**
1. ~~Move the store or not?~~ Decided on 2027-01-01, see above.
2. ~~Which widget comes first?~~ "Drinks by Day", plan 0059. Which ones follow is open.
3. Which drink data may Siri get, and must the iPhone be unlocked? Suggested: `requiresLocalDeviceAuthentication`. The system default allows an intent on a locked iPhone.

## Drink list and drink templates (plan 0057, 2026-12-31)

1. **On a device, VoiceOver on a History row:** are both "Template" (the swipe action) and "Save as Template" (the accessibility action) listed? Apple's documentation
   does not say whether swipe actions appear as custom actions, and the simulator has no rotor. If both appear, one has to go. Same check as for Log Again and
   Delete, see "History device checks (plan 0045)".
2. **Recent looks at the 50 newest drinks only** and leaves out drinks that equal a visible template, so it can show fewer than three rows, or none. Accepted for now; the
   owner decides after using it.
3. The template form blocks a swipe down while it has changes and asks nothing, as Add Drink does. The recheck of `dismissalConfirmationDialog` on every new iOS
   (see "Unsaved changes: two rechecks") covers this form too.

## Drinks keep their time zone (plan 0055, 2026-12-25)

1. The golden V6 digest was measured on the simulator only and not compared with the store on the owner's iPhone (V6 installed 2026-12-25, works).
2. The date image of the Today button exists only on iPhone Duo and was never checked after a zone change.

## Add Drink "Pure Alcohol" row in standard drinks (2026-12-21)

The Today hero heading now names the display unit ("Standard drinks today", "Units today"). The Add Drink
`PureAlcoholRow` still reads "Pure Alcohol" above "1.4 std". Owner to decide whether it follows the same rule.

## Search speed on a device (quick 261220-umx, 2026-12-20)

History and the Add Drink "From your history" search now fetch every named event and match the text in memory
(`SearchTextMatcher`, each distinct name once). On macOS: 1.2 ms per keystroke for 1000 distinct ASCII names, 11.6 ms for 1000
distinct non-ASCII names. Not measured on an iPhone. Check once with a large history (Instruments, Time Profiler); if it stutters,
cache the folded form per name.

## Unsaved changes: two rechecks (quick 261220-o00, 2026-12-20)

1. **On every new iOS: does `dismissalConfirmationDialog` (iOS 27.0) work for a sheet swipe?** Apple documents it for
   exactly this ("Protecting Against Accidental Dismissal", read through Xcode MCP 2026-12-20). On the iOS 27.3 simulator the swipe
   closes the sheet without a question, in Add Drink (modifier on and inside the `NavigationStack`) and in Apple's own example; with
   `interactiveDismissDisabled` the sheet stays open, also without a question. Not tested on a device. If it works one day, the blocked swipe down in Add Drink can ask instead, as the HIG (Sheets) wants.
2. **On a device: the VoiceOver escape gesture** (two-finger Z) must not skip the question, in Add Drink and in Edit Drink with
   changes. Not checked; the simulator has no VoiceOver gestures. Only unsaved input is at risk.

---

## v1.5 Phase 12 store evidence: what is still unverified on a device (2026-12-07)

**Resolved in Phase 12:**
- **C3 (host versus simulator evidence):** the experiments Phase 14 depends on are now repository
  tests on the iPhone 18 Pro simulator (iOS 27.2): the eight store-failure shapes, the newer-store
  case, the main file without its `-wal`, and the read-only `SQLite3` probe results. The `#Index`
  hash experiment is not re-pinned; it stays the Phase 17 gate spike.
- **C4 (which error a newer store throws):** measured as `unknownDataStoreSchema`, the same case
  as a store version the plan does not know. `backwardMigration` appears only when the plan knows
  the store's version. The Phase 14 classifier cannot tell "newer store" from "unknown older store"
  by the thrown error alone.

**Still open:**
1. **Golden V5 digest on the device:** compare the golden SchemaV5 store digest with the owner's
   real device store (read-only `Z_METADATA` read) during Phase 15 device acceptance. The digest
   was measured on the simulator only.
2. **Sidecar-dependent probe results on a device:** the read-only probe results that depend on
   the `-wal` and `-shm` files, and the permission rows (unreadable file, read-only directory),
   are UNVERIFIED on a device. The device file system may behave differently from the simulator.

## Tab reselect and tab bar visibility (quick 261129-thz, 2026-11-29)

Review of d940ba83..a7fc341f. Production code was not changed; these items need an owner decision.

**(b) `TabReselect.pushedNavigationController` "innermost" holds only along one chain.**
Lines 28 to 44 of `TabReselect.swift` walk breadth first and keep the last pushed navigation
controller found, so with two sibling pushed navigation controllers the later sibling wins, and a
navigation controller nested in a screen that sits under a pushed screen also counts for
`TabBarVisibility` (`onScreenOnly: false`). No screen has this layout today (one navigation
controller per tab, none nested). **Suggested fix:** return the deepest pushed controller that is on
the visible path, or narrow the doc comment to "the last found, breadth first". Only worth doing
when a tab gets a nested or sibling navigation controller.

**(c) The transparent bar is not hidden from VoiceOver while it fades in.** During a reveal the bar
has alpha 0 and `isUserInteractionEnabled = false` but stays in the accessibility tree. The
consulted documentation does not say whether VoiceOver can focus its items in that window (about one
transition long), so this is unverified. **Suggested check:** one VoiceOver pass on a device (back
from Edit Drink); if the items are focusable, set `accessibilityElementsHidden` on the bar for the
reveal and restore it in `settle`.

**(e) Device-only cause of a stale hidden bar.** The bar was once found hidden on a root screen
after minutes in the background on the iPhone. Not reproduced on the simulator; the foreground
recompute repairs it (now unit-tested through a posted `UIScene.willEnterForegroundNotification`).
If it shows again, the `Shell` log category records each visibility change (a Bool only).

**(g) Test gaps recorded as excluded UIKit glue.** The Reduce Motion branch of the reveal (system
setting, no injection point), the progress-driven fade during a real swipe (XCUITest cannot query
mid-gesture; hand check on device; the same holds for iPhone Duo's vertical bar, checked frame by frame
on video 2026-12-17), and `UIKitTabShell.Coordinator.tabBarController(_:shouldSelectTab:)`
(covered by `test_reselectingSelectedTab_scrollsPageBackToTop`). Minor, test only: `waitUntil` is
duplicated in `UIKitTabShellUITests` and `EditDrinkPushUITests`.

Resolved 2026-12-04 by the owner and removed from this list: item d (no ADR for hiding the tab bar on pushed screens, the DEVLOG entry of 2026-11-29 16:55 is the record, and the pop-to-root code in `TabReselect` stays as is) and item f (the local branch `trial/swiftui-tabview` was deleted, it pointed at 03fc1fb6). Details: `docs/DEVLOG.md`, entry of 2026-12-04.

---

## History header UI tests (quick 261129-ggs, 2026-11-29)

**Question**: Is `HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle` flaky or order dependent?

**Current state**: it failed once in the 261129-ggr run ("US mode: EventRow should show 'fl oz'") and
passed alone on the simulator in 261129-ggs (triage outcome C, nothing changed). Its failure was not
reproduced, so the cause is unknown.

**To resolve**: if it fails again, run it alone first; the owed full suite (owner decision) shows
whether it fails only after other classes.

---

## UIKit tab bar (quick 261129-0u3, branch `try/uikit-tab-lens`, 2026-11-29)

**Question (b)**: Does the hardened bar behave on the physical device like the experiment?

**Current state**: simulator only (iPhone 18 Pro). Not seen on a device: live fill under the dragged
pill, icon size at larger text sizes (icons scale from 21 pt, capped at 26 pt), dark appearance.

**To resolve**: owner device check of the branch build.

**Question (c)**: What does the Large Content Viewer show for a tab at accessibility sizes?

**Current state**: not verified on the simulator; the long-press could not be driven through the
interaction tool. `UITab` is not a `UIBarItem` and has no large-content property, so nothing was
set. The viewer shows the title plus the 21 to 26 pt bitmap, possibly soft.

**To resolve**: owner device check at an accessibility text size; if the image is soft, decide
whether a larger-resolution image is worth an extra render.

**Question (d)**: Re-tapping the selected tab: pop to root and scroll to top.

**Current state**: simulator: a pushed Settings screen pops to its root. Scroll to top was not
checked (the list was already at the top). SwiftUI `TabView` offered both.

**To resolve**: owner checks scroll to top on a long list (History) on the device.

**Question (e)**: Icon size policy.

**Current state**: scaled with Dynamic Type from 21 pt, capped at 26 pt (`TabSymbolImage.maximumPointSize`).
Setting the cap equal to `basePointSize` makes icons fixed-size. Owner taste decision.

**To resolve**: owner picks scaled (cap 26) or fixed icons.

**Question (f)**: Merge `try/uikit-tab-lens` into `main`?

**Current state**: three local commits plus the orchestrator's docs commit; not merged, not pushed.

**To resolve**: owner decision after the device check.

**Question (g)**: Unverified or pre-existing items from this task.

**Current state**: the gated `AccessibilityAuditUITests` was not run (opt-in). Two test files exceed
the 300-line ceiling and predate this task: `drinkpulseTests/Services/HealthServiceTests.swift`
(302) and `drinkpulseTests/Features/Insights/InsightsViewModelTests+Aggregates.swift` (322).
No test of this task is listed as known debt.

**To resolve**: run the gated audit at the next full-suite checkpoint; split the two files.


---

## Native UI port: sequencing and conflicts (plan 0040)

**Question**: When does the native UI port start, and how do earlier plans that it reverses
get closed?

**Current state** (2026-11-20): plan 0040 is a draft. Plan 0038 (`in-progress`) moved History
to `ScrollView` + `LazyVStack` and dropped swipe-to-delete; the port uses `List` with swipe
actions. Plan 0039's inline `HistorySearchField` is replaced by native `.searchable`. Plan
0033's ember accent is replaced by the Frost accent. Phase 11 / milestone closure is pending.

**Resolved 2026-11-20:** 0038 closed as superseded by 0040 (its `LazyVStack` was already
reverted by commit `420fc20`); round 21 audit policy accepted.

**To resolve**: start the port before or after milestone closure; measure the `List`
row-build cost on iOS 27 on a device during step 5.


## Production build date and privacy manifest

**Question**: Should production users see a build date in the Settings version footer, and does the
app need a privacy manifest before App Store submission?

**Current state**: Release builds show only "Version X (Y)". The Debug-only build time reads a file
timestamp (a required-reason API) and is compiled out of Release. The privacy-manifest half is
resolved (2026-12-05, audit M2): `drinkpulse/PrivacyInfo.xcprivacy` declares
`NSPrivacyAccessedAPICategoryUserDefaults` (CA92.1) and `NSPrivacyAccessedAPICategoryFileTimestamp`
(DDA9.1; the `RecoveredStores/` trim that read modification dates was removed in Phase 14, and
`BuildIdentity` now reads the app executable's modification date — recheck the reason code before
release), no tracking and no collected data types. Relevant to Phase 11 release verification.

**To resolve**: Decide whether production users should see a build date. If yes, add a build-time
source (script phase or Info.plist preprocessing, both edit `project.pbxproj`). A build date read
from a file timestamp in Release is already covered by DDA9.1 only if the file is inside the app
container; recheck the manifest if that source changes.

Phase 11 (2026-11-16): Listed in the Phase 11 debt ledger as DL-M01; not resolved in Phase 11.

## Store recovery: what is left after Phase 14 (updated 2026-12-20)

**Resolved by Phase 14 (ADR-0017):** "Store recovery fires on any ModelContainer open error" — no
open error moves the store aside any more; a failed open shows a typed blocking screen; a migration
is preceded by a verified backup and a journal and a failed one is rolled back with evidence kept
and the build blocked; recovery folders are never trimmed by count. Also resolved in 14-05: a device
locked during the pre-migration backup copy is now reported as `locked`; a custom last migration
stage's `didMigrate` runs after the metadata names the new schema (measured on iOS 27.2), so the
completed-migration guard no longer applies to a custom last stage; REC-16 bounds amended by the
owner to peak 4.5 x / persistent 3 x the store size, preflight 4.5 x.

**Still open:**
- **Release blocker:** the real support address for "Email the developer" (14-03 placeholder).
- **Release blocker:** set the App Store ID constant; until then Check for update is hidden.
- Real data (Phase 15): the restore was rehearsed with the owner's real pre-migration backup on 2026-12-23 and accepted (15-05). The owner's
  pre-v1.5 snapshot no longer exists (2026-12-22, cause not known), so the migration of real data from an older schema in the live store
  stays unproven; only synthetic fixtures cover it.
- Not observed on a device (the six owner checks passed on 2026-12-19, 14-UAT.md): Save a Copy with all
  three store files (works on the simulator since 2026-12-19) and opening the real store after an unlock.
- Deferred minors from the 14-04 and 14-05 final reviews (14-04-SUMMARY.md, 14-05-SUMMARY.md,
  "Deferred minors"), except the unreadable-state one, which was fixed on 2026-12-19.
- Code review infos IN-01 and IN-02 (14-REVIEW.md), not scheduled.
- `StartupErrorView` calls `StoreCopyExport.prepare` itself; the 14-03 rule wants that branch in the loader.

## Backup export files may stay in the temporary folder (2026-12-19)

**Question**: Does the Settings export still leave its JSON file, with the full history, in the app's `tmp` folder?

**Current state**: `drinkpulse-backup-2026-11-25.json` (75 KB) was found there on the owner's iPhone on 2026-12-19.
Only the name and size were read. `BackupExport` writes to the temporary folder. Whether the current flow removes the
file was not tested. The folder is inside the app container and iOS may purge it at any time.

**Read in the code on 2026-12-23 (15-05):** both exporters now use a document in memory, and no screen uses the path that writes the file.
Not confirmed by a test. Since 2026-12-23 (owner) Delete All Data removes such files and says when one remains.

**To resolve**: reproduce on the simulator with a test, then remove the file after the export ends or is cancelled.

## Weekly summary natural delivery not yet observed on device

**Question**: Does a naturally delivered weekly-summary notification show the owner-approved
as-of-last-visit copy and route to Insights on a real device?

**Current state**: Routing is covered by unit and UI tests (warm path included); no natural
delivery was seen during the 2026-11-09 or 2026-11-10 device sessions. The cold-tap path is now
device-verified for the daily reminder (plan 10-14, 3 of 3 killed-app taps and 1 of 1 backgrounded
tap opened Add Drink); only a natural weekly delivery remains unobserved.

**To resolve**: Observe one natural weekly delivery on the device, and a cold tap on it if the app
is killed at that time. Never change the device clock to force it.

## Debugger attach to the iPhone hangs

**Question**: Why does attaching the Xcode debugger to the owner's iPhone hang ("Xcode has
killed the LLDB RPC server")?

**Current state**: Seen in the 2026-11-09 device session. Detached launches and installs work.
Treated as a tooling observation, not an app result; consistent with the debugger-attached
overhead found while closing the cold-launch todo.

**To resolve**: Not an app task. Retry after an Xcode or device update before relying on
on-device debugging.

---

## Dashboard flash after Add Drink dismissal and tab change

**Question**: Why does the whole screen flicker for about a second after Add Drink is dismissed and the user
switches to another tab, and is it the same defect as the intermittent iOS 27 simulator crash in `glassEffect`?

**Current state**: Reported by the owner on an iPhone 15 Pro Max (iOS 27) since iOS 26, in light and dark (weaker in
dark), on Insights and Dashboard, and seen once on the simulator during a harness run. Cross-tab finding (plans
09-06 and 09-07, simulator evidence only): the crash needs one live `glassEffect` card on either tab after a sheet
cycle; a material instead of glass is clean 20 of 20, and the Dashboard `GlassEffectContainer` is not required
(variant V1 crashes like HEAD). Classification C-INCONCLUSIVE; no cure proposed. Owner decision C013
(`revert-container-only`, 2026-11-13) removed the `553ea58` container; it fixes neither symptom. Nothing is
device-confirmed, and the flicker was never measured.

**Phase 09 closure (plan 09-10, 2026-11-13)**: Phase 09 closed with this as the D1 exception; MOD-02 is complete with the exception recorded. This entry stays open on purpose. Also still open: empty-data behavior on the device (never measured), the adjacency and ordering assumptions (unchecked). (The skipped-harness check is moot since 13-15 removed the guard.)

**Status**: Deferred by the owner on 2026-11-13 out of Phase 09 to the pending todo
`.planning/todos/pending/2026-09-18-diagnose-dashboard-flash-after-sheet-dismissal.md` (resume recipe inside).
Evidence round kept for resumption: worktree `/Users/fempter/Developer/drinkpulse-diag/work`, standalone
`/Users/fempter/Developer/drinkpulse-diag/minimal-repro`, and all `diag/09-flash-*` and `diag/09-crash-r2-*`
branches (the `v1`, `v3`, `v4` worktrees were removed after their diffs were recorded). The two harness tests were skipped until plan 13-15 (see the update below). Still open: H1 to H6, crash candidates G1 to G6 (never measured),
the video flicker metric, the unsubmitted Apple Feedback draft, and owner-device confirmation.

**Update 2026-12-10 (plan 13-15)**: the two sheet-mode harness tests are no longer gated. Each passed 5 of 5
isolated runs by explicit id on the iPhone 18 Pro simulator (iOS 27.2) without the crash, so the
`DP_RUN_FLASH_HARNESS` guard was removed; they now run in the normal suite. The flicker itself is still not
diagnosed, and the Phase 18 re-evaluation stays deferred.

## Deferred Phase 09 code-review findings

**Question**: Which of WR-01 to WR-04 and IN-01 to IN-04 (Phase 09 review) are worth fixing, and in which phase?

**Current state**: Deferred by owner decision O3 (2026-11-13), none open in `09-REVIEW-DISPOSITION.md`. All but
IN-01 describe behavior that predates Phase 09 (checked against git history). Captured as one item each in
`.planning/todos/pending/2026-11-13-triage-deferred-phase-09-review-findings.md`.

**To resolve**: Triage the todo; the WR-03 and WR-04 items touch user-entered data and need tests.

## BAC implementation

**Question**: Design and formula for BAC screen — Widmark, display units (‰ vs %),
elimination rate configurability.

**Current state**: Formula documented in `docs/domain.md`. Not implemented. A time typed by hand for another zone than the phone's is
stored as a wrong instant (accepted in plan 0055); that matters most here, so settle it first.

**Constraint**: Per CLAUDE.md — propose before implementing; owner hand-verifies
all calculation changes.

---

## Multi-currency spend aggregation

**Question**: When drinks in different currencies exist, how should spend be aggregated in Insights (and in a possible "Today's Spend" on the Dashboard)?

**Current state**: `ConsumptionEvent.priceCurrency: String?` now exists (plan-0034) — each priced event carries the currency it was entered in. Today shows no spend, but Insights > Health Impact does, and it adds prices in different currencies as if they were one (defect, `.planning/todos/pending/2026-12-18-insights-spend-mixes-currencies.md`). Multi-currency aggregation is still undefined.

**Options**:
- A) Show spend only when all of today's priced drinks share one currency; otherwise hide card
- B) Show spend with a warning label ("Mixed currencies")
- C) Convert to a base currency (requires exchange rates — out of scope)

**To resolve before implementation**: Decide on an option. The per-event `priceCurrency` field is already in place; this is now purely a display/aggregation decision.

## Plan 0050 follow-ups for the owner (2026-11-26)

- **Hand-verify the seven spec examples** (spec
  `docs/superpowers/specs/2026-11-26-alcohol-free-day-rule-design.md`, table "Hand-verification
  examples") against `drinkpulseTests/Domain/AlcoholFreeDayRuleTests.swift` — the owner
  hand-verifies every calculation change. All seven pass as written.
- **Full suite not run for plan 0050** (owner, 2026-11-26: too long with UI tests). Run
  `RunAllTests` at the next natural checkpoint (milestone close / release build); scoped
  classes of the plan were green.

## Plan 0048 follow-ups for the owner (2026-11-25)

**Question**: Device checks left open by plan 0048 (onboarding and first run).

- D0048-2: the onboarding cover is presented from the first frame (`isPresented` true at
  launch). No simulator recording was made (owner declined `xcrun simctl io recordVideo`).
  Check on the phone: fresh install, no slide-up, no frame of Today before onboarding.
  If it slides up: variant B (`showsOnboarding` set in `onAppear` inside
  `withTransaction(\.disablesAnimations, true)`) plus an opaque `BrandBackdrop` over the shell
  while `!firstRunRevealed` (final review, plan 0048).
- Deferred minors from the plan 0048 final review are listed in its `execution.md`.
- D0048-18 (audit exemption, owner): every element-less `contrast` issue on onboarding screens is
  recorded as a warning. Sources found by bisection: the `.glassProminent` primary button
  (Welcome), the disabled Continue on About You (standard 1, AX5 3) and one more on About You
  standard, most likely the segmented control with no selection. Check with Accessibility
  Inspector on the phone.
- **2026-11-27: `OnboardingAccessibilityAuditUITests` fails 3 of 4** on `ui-revamp` at `6044bb7`
  (before the no-swipe change, same result after it): the `contrast` issues now carry an
  element, so the element-less D0048-18 exemption no longer matches them. Welcome standard:
  `Get Started`; About You standard: `Add Date of Birth` (button removed 2026-11-27, quick 261127-l7y), `Continue`; About You AX5: `Continue`,
  `sexChoiceRow.male`, `sexChoiceRow.female`. Owner decision needed: widen the exemption to these
  elements or fix the contrast. Re-run on `main` after quick 261127-l7y (2026-11-27): 4 of 4
  passed; the change was not investigated.
- Plan 0048 "Device check" list: entrance timing, Done haptic, Reduce Motion fade, VoiceOver
  "Setup Progress, Step n of 4", Light / Dark / Increase Contrast on all four steps.

**To resolve**: owner device pass; then delete this entry.

## Plan 0047 follow-ups for the owner (2026-11-25)

**Question**: Decisions taken during plan 0047 execution that the owner should confirm.

**Current state**:
- Type and Recent rows drop the decorative emoji at accessibility sizes: the emoji image in a
  List label icon produced element-less `textClipped` / `dynamicType` audit findings at AX5.
- `AuditSearchField` exempts `textClipped` on the native search field placeholder on Add Drink,
  extending the owner's History decision (plan 0045) to the second search field.
- Resolved in Phase 13 (13-13, 13-14): the History calendar standard audit `dynamicType` on the
  day rows; the audit is green with the rows scrolled to the top.
- `DashboardOverLimitAccessibilityAuditUITests.test_home_dark_overLimit_hasNoAuditIssues`:
  `contrast` on `today.status` recurred (plan 0046 saw it stop); the Today screen is not
  changed in plan 0047.

**To resolve**: owner answers the first two; diagnose the last two at the `ui-revamp` → `main`
checkpoint (moved from step 11 by plan 0051, D0051-4).

## Plan 0046 open items (Today / Insights port, 2026-11-21)

**Question**: Owner checks and small decisions left by plan 0046.

**Current state**:
- Device checks (plan 0046 "Device check (owner)"): logging on Today (count-up, arc sweep, glyph
  Replace, gauges, week bar, one haptic; also under Reduce Motion); streak trophy bounce once
  per launch; rounded large titles "Today" / "Insights" collapse and subtitle; Insights ← / → /
  "Today" number roll and chart morph, VoiceOver hears the period announcement once per change;
  Light / Dark / Increase Contrast of hero mesh, glyph cut-out and tint.
- Resolved 2026-12-05 (owner, quick 261205-9xc): one percent rule everywhere
  (`DesignSystem/DPPercent.swift`): nearest whole percent, ties to even, guarded so the number
  agrees with the risk state; display only, no calculation change.
- Element-less `contrast` findings on Insights (standard 4, dark 1) and Today dark over limit (1)
  are ignored under D11-31. Settled in Phase 13 (owner, 2026-12-10): D13-03 keeps D11-31 on
  Insights (tab bar glass confirmed); D13-02 keeps it on Today dark over limit as a known gap
  (app content, not localized). A device check with Accessibility Inspector is still welcome.
- `RunSomeTests` / `GetTestList` kept listing deleted tests (`greetingText`,
  `effectiveRiskLevel`) as "Passed" from a stale index (tooling, not app code).

- Final review (2026-11-21): guideline comparison rows use the shared gauge wording ("x of y
  unit, n percent") instead of D0046-12's "n% of limit" (R13); acked by the owner on 2026-12-05,
  the wording stays. D11-31's
  element-less contrast exemption now also covers Insights standard / dark and Today dark over
  limit, cause not localized (R17). Nine minor review findings are listed in plan 0046
  `execution.md` ("Final code review").

**To resolve**: owner device pass (larger test pass).

## History search AX5 audit: rare failures (13-14)

**Question**: Why does `test_historySearch_active_ax5_hasNoAuditIssues` fail now and then?

**Current state** (2026-12-10): 15 of 16 runs passed after the title fix. The one failure was `dynamicType` on
the no-results title and description. The code before the fix failed 1 of 8 runs on a different finding,
the keyboard suggestion slots (13-TRIAGE.md, "V4 regression"). Neither cause is proven.

**To resolve**: for the slots, read the keyboard frame when a finding is reported, not once before the audit.
For `dynamicType`, collect another failing recording if it comes back.

**Update 2026-12-10 (plan 13-15 sweep)**: the standard variant failed once too, with `dynamicType` on the same two
texts (title and description), after several hours of runs on one simulator boot. After a simulator restart the class
passed 2/2. Recording: `build/p13/attach/13-15-HistorySearch-all/` (local only). See also "Audit `dynamicType` false
positives after long simulator sessions".

## Audit `dynamicType` false positives after long simulator sessions (13-15)

**Question**: Why do audits report `dynamicType` at the default text size on screens whose code did not change?

**Current state** (2026-12-10, closeout sweep of plan 13-15): `SettingsAccessibilityAuditUITests` standard failed 2 of 2
class runs on `dynamicType` `Strength Step`, and the History search standard audit failed once on its two no-results
texts. The same classes were green earlier that day. After a simulator restart (no erase) both passed (Settings after
one runner disconnect). `Strength Step` was seen once before (plan 0049, dark, green on rerun). Cause not proven. Lead:
the audit reads a frame while it changes the text size, more often on a long-running simulator boot.

**To resolve**: if it recurs, restart the simulator before audit gates, or record a failing run with the hierarchy at
the moment of the finding. Evidence: 13-TRIAGE.md, "Red sweep runs".

**Update** (2026-12-11, phase 13 UAT): the Settings flake reproduced in isolation (pass, fail, pass), so it is not
order-dependent. The owner chose narrowed exemptions D13-07 (Settings standard and dark, `dynamicType` on
`Strength Step`) and D13-08 (History search standard, `dynamicType` on the no-results texts); each exempted finding is
logged as a warning and counted. The cause is still open: if found, fix it and remove both exemptions.

## History device checks (plan 0045)

VoiceOver reads calendar decorations as SF Symbol names ("Small circle badge, filled"), not the risk
level (unverified on a device). The two audit findings once listed here were closed in 13-13 and 13-14.

**To resolve**: device checks from plan 0045 ("Device check (owner)"): swipe feel,
VoiceOver row actions (manual actions kept; never doubled; since plan 0057 also Save as Template), decorated days, calendar paging and
Today, search drawer and edge effect, row-build cost while scrolling many pages.

## Plan 0044 gate run and review deferred (owner, 2026-11-21)

**Question**: Do the plan 0044 changes pass the scoped gate together, and does a whole-branch
review find anything?

**Current state**: each Task 1–4 class ran green inside its task, but the closing scoped run
failed with an incomplete result bundle (22 classes in one `RunSomeTests` call), its re-run was
stopped for a device build, and the owner deferred testing. Coverage of `LogFeedback.swift` /
`WithMotion.swift` not measured (owner: skip the CLI run). No superpowers final review.

**Update 2026-11-21 (plan 0046)**: run green inside plan 0046: `AddDrinkFlowUITests`,
`ShellNavigationUITests`, `SheetDismissTabSwitchUITests`, `LaunchHandoffUITests`,
`OnboardingAuthorityUITests`, `DashboardUITests`, `InsightsUITests`, the Dashboard and Insights audit
classes. Still unrun: the rest of the list below.

**To resolve**: run in batches of about 10 classes: `WithMotionTests`, `DPMotionTests`,
`LogFeedbackTests`, `ReduceMotionHistoryUITests`, `DuplicateEditPersistenceUITests`,
`ContextMenuDeleteConfirmationUITests`, `AddDrinkFlowUITests`, `HealthWriteHooksUITests`,
`ShellNavigationUITests`, `SheetDismissTabSwitchUITests`, `LaunchHandoffUITests`,
`WeeklySummaryTapUITests`, `SettingsUITests`, `OnboardingAuthorityUITests`, the four audit
classes (Dashboard, Insights, History, Settings), `DashboardUITests`, `InsightsUITests`,
`HistoryInteractionUITests`; expected green except the audit baseline above.

## Increase Contrast variants for the accent and risk colours (plan 0042)

**Resolved 2026-12-24:** all four colour sets and the new colour tokens have Increase Contrast variants ("Ice" palette,
DEVLOG 2026-12-24). `SecondaryText` and `DeniedText` still have none. A device check is still open.

---

## Apple Watch: data transport

**Question**: Does the watch app read directly from the shared CloudKit store
(requires watchOS SwiftData + CloudKit), or does it use Watch Connectivity
to relay events to the iPhone for persistence?

**Current state**: Not started. Depends on iCloud sync being in place first.

**To resolve**: Architect data flow before any watchOS target is added.

---

## Domain-layer test coverage is below its stated target

**Question**: How is `Domain/` brought to the 100% line coverage CLAUDE.md
requires, and is 100% still the right bar for every file in it?

**Current state**: First full coverage run since the target was written
(2026-08-04, Phase 07 close) measured `Domain/` at **89.39%** — 15 of 32 files
below 100%. Worst offenders: `DrinkTemplate.swift` 46%,
`DataTransfer/TemplateRecord.swift` 64%, `Persistence/Schemas/SchemaV2` and
`SchemaV3` ~68–69%, `DataTransfer/BackupDocument.swift` 67%,
`DataTransfer/BackupExport.swift` 69%, `ConsumptionEvent.swift` 83%. The overall
app target is fine (94.10%, above the 90% bar); this is specifically the
per-layer Domain target. Pre-existing — Phase 07 touched no `Domain/` file.

**To resolve**: Decide whether frozen `SchemaVN` snapshots and preview/fixture
helpers belong in the Domain denominator at all (they are effectively data
declarations), then write tests for whatever remains. Needs its own task; do not
fold it into an unrelated feature plan.

Phase 11 full run (2026-11-15): Domain coverage measured 90.06 percent against the 100 percent target, still not met
(overall 94.65 percent; ledger DL-W01, DL-W07, DL-Q14; WINDOWS.md row 7). Not resolved in Phase 11.

Update 2026-11-18 (plan 11-24, D11-33): the owner chose accept-debt. Coverage was not re-measured at the final build (no Domain file changed since `2aa9156`, `DPMotionTests` is green, the other changes are view code); the 94.65 and 90.06 percent figures stay as the historical record of plan 11-05. The Domain shortfall stays open: a later owner-approved CLI coverage run or Domain tests would close the figure.

---

## Human accessibility checklist items still open (Phase 11)

**Question**: How are the open items of the VER-03 owner checklist resolved?

**Current state** (updated 2026-11-18, plan 11-24): VER-03 is complete with open items (owner confirmation). The gap
closure fixed the failed items: CHK-05 and CHK-06 (Reduce Motion) and CHK-04 passed their owner re-run on the plan 11-14
build, CHK-08 and CHK-09 were re-observed on final build 3f70ff6, and the gated audit class passed 16 of 16. Results are
from the iOS 27.2 simulator, not a device; record in
`.planning/phases/11-ios-27-release-verification/11-A11Y-CHECKLIST.md` and `11-EVIDENCE.md`. Still open, none closed:
- CHK-00 (VoiceOver rotor not reachable on the simulator; DL-O04), CHK-01 and CHK-02 (chart Audio Graphs, reason CHK-00;
  DL-O05, DL-O06) and CHK-10 (History row VoiceOver actions, reason CHK-00; DL-O11): a physical device is required.
- CHK-03 (no visible callout animation difference with Reduce Motion on or off, so the gate is not shown by a before and
  after difference; DL-O15): owner decides whether a device recheck is wanted.
- CHK-07 residual DL-O19 only (Add Drink step 2 text-field placeholders truncated at AX5, minor, no fix plan; the owner
  settled CHK-07 as open on 2026-11-18). OBS-D (the Home arc shows no visible animation with Reduce Motion off) is an
  out-of-scope observation.

**To resolve**: A device session for CHK-00, CHK-01, CHK-02 and CHK-10; an owner decision on DL-O19 (fix or accept) and on
a CHK-03 device recheck.

---

## Locale-aware number formatting (raised 2026-12-06, quick 261206-k7q)

**Question**: Should the app format every displayed number with the user's locale ("2,5" in Polish
and German instead of "2.5")?

**Current state**: `AlcoholUnit.formattedValue` (Domain) and about 33 other `String(format:)` call
sites in 18 production files use printf-style formatting that ignores the locale. Quick task
261206-k7q made both Insights charts and their Audio Graph descriptors share
`AlcoholUnit.formattedValue` (owner decision 2026-12-06, option 1) and left the formatter itself
unchanged. Details, file list and test impact:
`.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md`.

**To resolve**: Owner decision whether and when to do it. It is a flagged Domain formatting change:
propose first, 100 % Domain coverage, UI test updates (the simulator locale is Polish).

Resolved 2026-12-06 and removed from this list: "VoiceOver reads a huge number on Insights chart
points (OBS-A)". The cause (the raw x key of merged Area and Line marks) was fixed by `3a885bae`
(plan 11-19, G05) on 2026-11-17. Quick task 261206-k7q widened the raw-key regression to all
periods and to `value` and fixed the side findings (future slots hidden from VoiceOver, weekday
chart labelled, one value formatter). Spoken-output proof stays with the M5 device session
(CHK-01/02). Diagnosis: `.planning/debug/m6-insights-chart-voiceover-large-number.md`.

---

## Accessibility findings of the no-profile screens (15-02, 2026-12-22)

**Question**: Does the owner accept the audit records of `NoProfileUITests`, and when is the accent colour revised?

**Current state**: simulator audit and pixel measurements; Accessibility Inspector was not used.
- "Set Up Profile" (accent label on the bordered fill): Light renders at 4.45 to 4.51:1, borderline to the 4.5:1 target,
  and the audit reports "nearly passed". Dark is about 3.0:1, the known accent limitation. 15-UI-SPEC forbids a local tint.
- Element-less `contrast` on Today: 2 / 2 / 1 findings (standard / dark / AX5), ignored through D11-31 as in D13-02. It is
  not the week chart (bars, axis) and not the tile icons or details: it stayed when each was removed.

**Resolved 2026-12-23:** the `MetricTile` title "Alcohol-Free This Month" was really cut at XXX Large. Fixed, and the expected failure is gone.

**Decided 2026-12-23 (owner):** "Set Up Profile" belongs to the accent todo, not to Phase 15. The
D11-31 exemption is **not** accepted for this screen.

**To resolve**: find the cause of the `contrast` findings without an element, after 15-05 and before Phase 15 closes.


## Accessibility findings of the recovered-data screens (15-03 and 15-04, 2026-12-23)

**Question**: Does the owner accept the audit records of `RecoveredDataUITests` and `RecoveredCardUITests`?

**Current state**: simulator audit and pixel measurements; Accessibility Inspector and VoiceOver were not used.
- "Try Again" and "Dismiss Recovered Data" on the unreadable screen (17 pt semibold accent label on the bordered fill): 3.64:1 in Light,
  3.95:1 in Dark. Below the 4.5:1 target of the project. 15-UI-SPEC forbids a local tint. Belongs to the accent task above.
- In Dark the accent pairs miss the target on "Save a Copy to Files" (3.63:1) and "Dismiss Recovered Data", the known limitation.
- At the standard size the preview reports `dynamicType` on two footers and "Dismiss Recovered Data". The same footer has no finding on the
  summary, where it stays visible, and none at AX5. Likely cause: the texts leave the viewport while the audit enlarges them. Strict expected
  failure.
- At AX5 on scrolled pages the audit reports `contrast` and `textClipped` without an element. Two runs of the same page differed. The
  screenshots show no clipped text. Recorded as exemptions, only without an element and only on scrolled pages.
- 15-04: on the summary with the Apple Health question, `dynamicType` on the question, its two buttons and the export footer at the standard
  size, none at AX5. The same likely cause, and also a strict expected failure.
- 15-04: in Dark the card title on Today, "Add to Apple Health", "Not Now" and one finding without an element are recorded as the known accent
  limitation.
- 15-04 measured "Set Up Profile": 4.28:1 in Light, 2.95:1 in Dark. All six values are in the accent todo.

**Resolved 2026-12-23:** "Delete All Data" uses the same red as "Delete Recovered Data" (`DestructiveLabel`). The accent contrast is a todo
(`.planning/todos/pending/2026-12-23-raise-accent-colored-button-labels-to-the-4-5-1-contrast-tar.md`), not work of Phase 15. The content
match covers drinks and templates of the first schema only, and its limit is accepted (`docs/domain.md`, "Restore rule").

**Decided 2026-12-23 (owner):** none of the audit records of 15-03 and 15-04 is accepted.

**To resolve**: find the causes after 15-05 and before Phase 15 closes: `dynamicType`, the findings without an element at AX5, and the accent
in Dark. The accent fix itself is a todo outside of Phase 15, so the owner has to say what happens to that record when the phase closes.


## Report the cancelled-swipe Back button bug to Apple

**Question**: Should the iOS 27 framework bug behind the Add Drink step 2 fix be filed with Feedback Assistant?

**Current state**: Found 2026-11-18. In a `NavigationStack` inside a sheet, a pushed view with any leading toolbar item
(`.cancellationAction`, text or `Button(role: .cancel)`) loses the system Back button after a cancelled interactive pop
(short edge swipe); the leading item slides into its place. Reproduced 3 of 3 on the iPhone 18 Pro simulator, iOS 27.2.
The app no longer triggers it: step 2 shows Back and Save only (HIG Sheets, multi-step flow). Diagnostic variants A to F2
are on `diag/backbtn-*` branches in the diag worktree. Hiding the system Back button with a custom one also avoids the bug,
but disables swipe-back unless a UIKit delegate bridge is added (variant F2, rejected).

**To resolve**: Owner files a Feedback Assistant report with a minimal repro, or decides not to.


## UIKit History header: owner device checks (quick 261129-ggr, 2026-11-29)

**Question**: Does the UIKit-owned History header behave on the physical device as the prototype did?

**Current state**: simulator only (iPhone 18 Pro, iOS 27.2). Not judgeable from stills or through the
interaction tool: the List / Calendar thumb animation with the immediate swap; the row tap highlight
(default button style); typing into the search field (the tool cannot type; UI tests do).
Re-tapping the History tab while Edit Drink is pushed pops to the History root (simulator). At
accessibility size XXXL the segmented control keeps its system font. The full test suite is owed
(three or more test classes were affected; the owner declined full and extra UI runs for this task).

**To resolve**: owner checks the thumb, the highlight, Back and swipe-back on Edit Drink, and the AX layout
on the device; the History UI tests are updated by quick task 261129-ggs.


## Deduplication tie-break and fetch failures (quick 261130-e6q, 2026-11-30)

**Question**: How should the de-dup winner rule and the fetch-failure fallbacks behave before CloudKit sync is enabled?

**Current state**: the winner rule is unchanged; quick 261130-e6q pinned it with tests and logged fetch failures.
- (a) An equal `modifiedDate` keeps the first record the store returns. With CloudKit sync on, two devices could each
  keep a different copy of an equal-stamp pair and both deletes could sync, removing both copies. A deterministic
  tie-break is needed before sync is enabled (sync conflict resolution is proposed, not implemented, without the owner).
- (c) Silent optional-try fetches remain outside this item: `DataImporter.swift` lines 33 and 143,
  `DrinkControlImporter.swift` line 23, `HealthSection.swift` line 106, `RootShellView.swift` line 274
  (`DataSection.swift` was audit item S1).
- (d) The tie tests assume that two consecutive unsorted fetches of an unchanged in-memory context return one order
  (checked in every tie test by `fetchInStoreOrder`). That says nothing about the on-disk store or a CloudKit-synced
  store. No instability was seen in this task.

**To resolve**: owner decides the tie-break (a) and whether (c) gets a quick item. Item (b), a default profile after a
failed fetch, was resolved by 15-02: the app can no longer create a default profile.

## UI test failures seen in the M10 full UI run (2026-12-05)

The full UI run for audit M10 (parallel, then each failing test re-run alone) left failures outside the batch's scope:

- Fail only in parallel (passed alone): `DeleteAllDataUITests` ("Lost connection to the application"), `ReminderSettingsUITests.test_reminderToggle_revealsAndHidesTimeRow`. These caused the M10 revert. Likely cause of the first one, found 2026-12-05 (not re-verified in parallel): an intermittent app crash on detached events in History after Delete All Data, fixed with `ConsumptionEvent.isDetached` (DEVLOG 2026-12-05 13:58).
- Fail alone too, already known (audit item L3 or the plan 0049 entry above): `ExportUITests` (save panel, intermittent), `HistoryInteractionUITests.test_editCategoryChange_persists` (app crash), `HistoryAccessibilityAuditUITests.test_historyCalendar_standard_hasNoAuditIssues` (dynamicType).
- Fail alone too, NOT pinned by an earlier record: `SettingsAccessibilityAuditUITests` (all 3 variants, `contrast` on `none#type=nil`; also fails on dbec0ecd, before the batch, so not caused by M1), `AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory` ("Recent must be hidden when there is no history"), `EditDrinkAccessibilityAuditUITests` dark (`contrast` on Price) and ax5 (`dynamicType`/`textClipped` on Volume). The last two were not checked on a pre-batch commit; the batch did not touch Add Drink or Edit Drink.

Owner decision 2026-12-05: the serial failures above join audit item L3 (`.planning/AUDIT-BACKLOG-2026-11-30.md`).

**Update 2026-12-10 (Phase 13)**: the serial failures above are fixed or exempted by owner decision (13-TRIAGE.md);
all their classes passed in the plan 13-15 closeout sweep.

**To resolve**: whether parallel UI tests are retried after the parallel-only failures are understood.

## Repair of rows without an identity and sync (ADR 0021, 2026-12-23)

The launch sweep gives rows of an interrupted first migration new random `uuid`s. Two synced devices that both do this would show the drinks twice.

**To resolve**: before CloudKit sync is enabled (Phase B). No effect while sync is off.
