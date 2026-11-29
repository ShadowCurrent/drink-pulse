---
phase: quick-261129-ggs
plan: 01
type: execute
wave: 1
depends_on: ["261129-ggr"]
files_modified:
  - drinkpulseUITests/Features/History/HistoryUITestElements.swift
  - drinkpulseUITests/Features/History/HistoryAuditSystemControls.swift
  - drinkpulseUITests/Features/History/HistoryInteractionUITests.swift
  - drinkpulseUITests/Features/History/HistoryInteractionUITests+Helpers.swift
  - drinkpulseUITests/Features/History/HistoryInteractionUITests+DirectionalTransition.swift
  - drinkpulseUITests/Features/History/HistorySearchUITests.swift
  - drinkpulseUITests/Features/History/HistoryAccessibilityAuditUITests.swift
  - drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift
  - drinkpulseUITests/Features/History/HistoryDaySectionsUITests.swift
  - drinkpulseUITests/Features/History/ReduceMotionHistoryUITests.swift
  # Conditional on Task 1 triage outcome A (test query defect):
  - drinkpulseUITests/Features/History/HistoryUnitDisplayUITests.swift
  # Conditional on Task 1 triage outcome B (app defect caused by 261129-ggr); only the file holding the root cause:
  - drinkpulse/Features/History/HistoryView.swift
  - drinkpulse/Features/History/Components/HistoryEventRow.swift
  - drinkpulse/Features/History/Header/HistoryHeader.swift
  - drinkpulse/Features/History/Header/HistoryHostingController.swift
  - drinkpulse/Features/History/Header/HistoryHeaderState.swift
  - drinkpulseTests/Features/History/Header/HistoryHeaderStateTests.swift
  - docs/DEVLOG.md
  - .claude/context/current-focus.md
  - .claude/context/open-questions.md
autonomous: true

must_haves:
  truths:
    - "Every History UI test reaches the List/Calendar control through the history.segment identifier and the search field through history.search.field; no History UI test queries segmented controls without an identifier."
    - "The audit exemption for the native search field is keyed by its identifier, so the five History audit tests that failed textClipped on it no longer fail on it."
    - "Switching List/Calendar via history.segment shows the other page's container within 0.3 s of the tap, and the old container is gone in the same instant."
    - "The search results controller content appears only while a filter is active; tapping a search result pushes Edit Drink with the system Back button, and Back keeps the filter."
    - "HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle is classified A (test defect), B (app defect from 261129-ggr, fixed), or C (not caused by 261129-ggr, recorded, not fixed) with simulator evidence."
    - "Only the classes named in this plan were run; RunAllTests was not run."
  artifacts:
    - path: "drinkpulseUITests/Features/History/HistoryUITestElements.swift"
      provides: "HistoryUIID identifier constants and XCUIApplication accessors for the History header"
    - path: ".planning/quick/261129-ggs-update-the-history-ui-tests-drinkpulseuitests-features-histo/261129-ggs-SUMMARY.md"
      provides: "predicted vs observed results, triage evidence, exact list of runs"
  key_links:
    - from: "drinkpulseUITests/Features/History/HistoryAuditSystemControls.swift"
      to: "drinkpulseUITests/Features/History/HistoryUITestElements.swift"
      via: "HistoryUIID.searchField as the textClipped exemption key"
    - from: "drinkpulseUITests/Features/History/HistoryInteractionUITests+DirectionalTransition.swift"
      to: "drinkpulse/Features/History/Header/HistoryAccessibilityID.swift"
      via: "history.segment, history.list, history.calendar identifiers"
---

<!-- planner-discipline-allow: segmentedControls -->
<!-- planner-discipline-allow: searchFields.firstMatch -->

<objective>
Bring the History UI tests in line with the UIKit-owned History header shipped by 261129-ggr (ADR-0015): address the header only through stable identifiers, fix the stale audit exemption, add UI tests for the immediate List/Calendar swap, the results controller that shows only while filtering, and a search-result row pushing Edit Drink, and triage the failing `HistoryUnitDisplayUITests`.

Purpose: the segmented control in `navigationItem.titleView` and the search scope bar are now two segmented controls that can both be in the tree, so bare segmented-control queries are ambiguous; and the swap delay that earlier tests worked around is gone and needs a guard.

Output: one new support file, edits to nine History UI test files, three new test methods, a triage verdict for `HistoryUnitDisplayUITests` (with an app fix only if 261129-ggr caused it), DEVLOG and context updates, and a SUMMARY.

Constraints from the orchestrator (no CONTEXT.md exists for a quick item; these are the locked inputs):
- O-1 HARD TEST-SCOPE LIMIT: run only the UI classes this plan modifies or adds, plus `HistoryUnitDisplayUITests` for the triage. Never `RunAllTests`. No neighbour regression classes (no UIKitTabShellUITests, ShellNavigationUITests, HealthWriteHooksUITests, EditDrinkPushUITests). Iterate on single methods, then run each changed class once, in one final `RunSomeTests` call. One non-UI exception: `HistoryHeaderStateTests`, only if the Task 1 fix lands in `HistoryHeaderState`.
- O-2 Xcode MCP only (workspaceIdentifier from `XcodeListWorkspaces`, the entry whose path ends with `drinkpulse.xcodeproj`), iPhone 18 Pro simulator only, no CLI `xcodebuild`, no physical device.
- O-3 Stable identifiers everywhere. Never a bare segmented-control query or its first match.
- O-4 Known failures: re-key the stale exemption (Task 2); triage the unit test (Task 1); remove stale delay comments (Task 2). Leave the pre-existing findings red and recorded, not fixed: calendar-standard `dynamicType` and search-AX5 empty-state contrast (plans 0045 and 0047).
- O-5 Locale independence: the simulator system locale is Polish. Never match system UI by localized label; app-owned English labels are fine.
- O-6 XCTest/XCUITest for UI tests; files at most 300 lines; English only; stage explicit paths only (the tree has untracked orchestrator folders under `.planning/`), commit locally as `[quick-261129-ggs] ...` with no AI attribution, never push.

Not applicable, stated per the planning contributions: ai-integration (no AI/external API), assumption-delta (no singular-to-plural change), schema-gate (no SwiftData shape change; if a Task 1 fix would need one, stop and flag it per AGENTS.md).

Discovery level 0/1: existing XCUITest patterns; Apple docs consulted through Xcode MCP `DocumentationSearch` on 2026-11-29, results are current SDK docs with no deprecation marker on the symbols used: XCUIAutomation `XCUIElementQuery.matching(identifier:)` and the string subscript (match any one of identifier, title, label, value, placeholderValue); `XCUIElementTypeQueryProvider.firstMatch` (use only when exactly one match is categorical); `XCUIElement.waitForExistence(timeout:)`, `waitForNonExistence(timeout:)`, `exists`; UIKit `UISearchController.scopeBarActivation` (`.onSearchActivation` shows the scope bar when search becomes active and hides it after cancel) and `UISearchBar.scopeButtonTitles`.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@CLAUDE.md
@AGENTS.md
@.planning/quick/261129-ggr-productionize-the-uikit-owned-history-header-from-prototype/261129-ggr-SUMMARY.md
@/Users/fempter/.claude/projects/-Users-fempter-Developer-drinkpulse/memory/no-full-suite-with-ui.md
@drinkpulse/Features/History/Header/HistoryAccessibilityID.swift
@drinkpulse/Features/History/Header/HistoryHostingController.swift
@drinkpulse/Features/History/Header/HistoryHostingController+Search.swift
@drinkpulse/Features/History/HistoryView.swift
@drinkpulseUITests/Features/History/HistoryAuditSystemControls.swift
@drinkpulseUITests/Features/History/HistoryUnitDisplayUITests.swift
@drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift
</context>

<tasks>

<task type="auto" tdd="true">
  <name>Task 1: Triage HistoryUnitDisplayUITests; fix the app only if the History header caused the failure</name>
  <files>drinkpulseUITests/Features/History/HistoryUnitDisplayUITests.swift, drinkpulse/Features/History/HistoryView.swift, drinkpulse/Features/History/Components/HistoryEventRow.swift, drinkpulse/Features/History/Header/HistoryHeader.swift, drinkpulse/Features/History/Header/HistoryHostingController.swift, drinkpulse/Features/History/Header/HistoryHeaderState.swift, drinkpulseTests/Features/History/Header/HistoryHeaderStateTests.swift</files>
  <precondition>Xcode is running with drinkpulse.xcodeproj open (XcodeListWorkspaces lists an entry ending in drinkpulse.xcodeproj) and branch feature/history-uikit-header is checked out.</precondition>
  <read_first>
    - .planning/quick/261129-ggr-productionize-the-uikit-owned-history-header-from-prototype/261129-ggr-SUMMARY.md (the "Simulator verification" section describes the simulator recipe and its quirks)
    - drinkpulseUITests/Features/History/HistoryUnitDisplayUITests.swift
    - drinkpulse/Features/History/HistoryView.swift, HistoryListQueryView.swift, Components/HistoryEventRow.swift, Header/HistoryHeader.swift, Header/HistoryHostingController.swift
    - drinkpulse/Features/Shell/RootShellView.swift (historyPage) and UIKitTabShell.swift
    - docs/plans/0016-log-reminder-notifications/execution.md around line 74 (this test has a documented full-suite timing flake history)
  </read_first>
  <behavior>
    - RED: on the unmodified test, `test_unitSwitch_reRendersSubtitle` fails at "US mode: EventRow should show 'fl oz'" (observed by 261129-ggr). The existing UI test is the regression test, so no new UI test is written for this task.
    - GREEN (outcomes A and B): the three phases pass in one run: row shows "500 ml", then "fl oz" after switching to US fl oz, then "500 ml" after switching back.
    - If a fix lands in `HistoryHeaderState` (plain logic), add the failing Swift Testing case (`@Test`, `#expect`) to `HistoryHeaderStateTests` first and run that unit class once.
  </behavior>
  <action>
1. Resolve the workspace identifier with `XcodeListWorkspaces` and pass it to every Xcode MCP call. Run `XcodeListRunDestinations`; if the active destination is not the iPhone 18 Pro simulator, switch with `XcodeSwitchRunDestination`. Use `GetTestList` and grep its full-list file for the identifier of `HistoryUnitDisplayUITests/test_unitSwitch_reRendersSubtitle` (target `drinkpulseUITests`).
2. Run exactly that one method with `RunSomeTests`. If it passes, the earlier failure did not reproduce: record that, treat it as the documented full-suite timing flake, make no change, and skip to step 6 (outcome C-flake). If it fails, record the exact assertion text.
3. Observe the real state (Xcode MCP only, per O-2; no CLI). Follow the 261129-ggr SUMMARY recipe: start a workspace session on the iPhone 18 Pro simulator, `DeviceInteractionInstallAndRun` with launch arguments `-dp_onboarding_done YES -dp_uitest YES -dp_uitest_unit metric`; because workspace-session synthesize calls were refused there, start a plain `DeviceInteractionStartSession` on the same simulator for taps and hierarchy dumps; relaunch when the app expires (about two minutes). Steps: open History and read the row label (expect "500 ml"); open Settings and switch the volume unit to US fl oz; open History and read the row label from a fresh hierarchy dump; also open Home and note whether any volume text there changed. End all sessions when done.
4. Read the code behind the observation before classifying. Leads to check, not conclusions: (a) whether the History page's profile query and the row unit context are invalidated when the profile changes while the History tab is off screen, compared with how a tab built from `tabPage` reads the profile; (b) whether `HistoryHostingController.update(environment:)` runs on tab re-selection and what reassigning `rootView` resets; (c) whether the row `Button` label in `HistoryEventRow` still exposes the volume text the test matches.
5. Classify and act. Only the test file is touched under outcome A; only the single file holding the root cause (plus its unit-test file when the logic is in `HistoryHeaderState`) under outcome B; nothing under outcome C:
   - A, test defect: the History row after the switch shows US volume text but the query no longer finds it (label wording or query chain). Fix the query in `HistoryUnitDisplayUITests.swift` only; no wait loosening beyond what the observation justifies; re-run the single method until green.
   - B, app defect caused by 261129-ggr: the row still shows millilitres after the switch while the root cause sits in code 261129-ggr changed (`Header/*`, `HistoryView`, `HistoryEventRow`, `RootShellView.historyPage`), and Home does update. Make the smallest app fix. If it lands in `HistoryHeaderState`, write the failing `HistoryHeaderStateTests` case first and run that class once (the one allowed unit run, O-1). Otherwise the already-red UI test is the RED. Re-run the single method: green. Apply AGENTS.md hygiene to app changes: no logging of user data, no print, no network, no third-party code, file under 300 lines, ADR-0015 is frozen (note any correction in DEVLOG, do not edit the ADR), update docs/architecture.md only if a boundary or pattern changed.
   - C, not caused by 261129-ggr: the root cause lies in code the History header work did not change (for example the UIKit tab shell, Settings, the test seed) or cannot be determined within one walk and one code read. Make no app or test change; the test stays red; record the evidence for the SUMMARY, DEVLOG and open-questions (Task 3). Do not expand scope.
6. Remove any temporary probe (logging, probe tests) before committing; probes must never print drink, note, or profile values. Commit only if files changed, staging explicit paths: `[quick-261129-ggs] triage HistoryUnitDisplayUITests (outcome A|B)`.
  </action>
  <verify>
    <automated>Xcode MCP RunSomeTests: drinkpulseUITests / HistoryUnitDisplayUITests/test_unitSwitch_reRendersSubtitle. Outcomes A and B: passes. Outcome C: unchanged and red, with the classification evidence written down. Then BuildProject, and GetBuildLog with severity warning returns no entries.</automated>
  </verify>
  <done>The failure is classified A, B or C with evidence (the History row label seen after the switch, and whether Home updated). A and B end with the method green; B has a fix whose location is justified by the code read; C changes no file and its evidence is ready for Task 3. At most two runs of this method and at most one `HistoryHeaderStateTests` run happened.</done>
</task>

<task type="auto">
  <name>Task 2: Stable-identifier accessors, re-keyed audit exemption, migrated call sites, stale comments removed</name>
  <files>drinkpulseUITests/Features/History/HistoryUITestElements.swift, drinkpulseUITests/Features/History/HistoryAuditSystemControls.swift, drinkpulseUITests/Features/History/HistoryInteractionUITests.swift, drinkpulseUITests/Features/History/HistoryInteractionUITests+Helpers.swift, drinkpulseUITests/Features/History/HistoryInteractionUITests+DirectionalTransition.swift, drinkpulseUITests/Features/History/HistorySearchUITests.swift, drinkpulseUITests/Features/History/HistoryAccessibilityAuditUITests.swift, drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift, drinkpulseUITests/Features/History/HistoryDaySectionsUITests.swift, drinkpulseUITests/Features/History/ReduceMotionHistoryUITests.swift</files>
  <read_first>
    - drinkpulse/Features/History/Header/HistoryAccessibilityID.swift
    - every file listed in files, in full (each edit is one to three lines, so no file needs a second read)
    - drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift lines 26 to 35 (`elementKey` returns the identifier first, then the label)
  </read_first>
  <action>
Mechanical sweep, no behaviour change, per O-3 and O-4. Split rationale: nine files are touched, but each edit is a one-to-three-line swap, about 40 changed lines in total.

A. Create `HistoryUITestElements.swift` in the History UI test folder (target is file-system synchronized, no project-file edit). It holds: an `enum HistoryUIID` of static identifier strings that mirror `HistoryAccessibilityID` plus the pre-existing ones tests already use: segment `history.segment`, searchBar `history.search.bar`, searchField `history.search.field`, searchResultsHost `history.search.resultsHost`, searchResults `history.search.results`, list `history.list`, calendar `history.calendar`. And an `extension XCUIApplication` with these accessors: `historySegment` (the title-view control: the app's segmentedControls query subscripted by the segment identifier), `historySegmentButton(_ label:)` (the button inside it, label List or Calendar), `historyScopeButton(_ label:)` (a scope-bar button: the segmented controls filtered by an `identifier != segment-id` predicate, then the button by app-owned label All, Named or Unnamed), `historySearchField` (the app's search-fields query subscripted by the search-field identifier, never narrowed with a first match), `historyList` (collection view by list identifier), `historyCalendar` (any descendant by calendar identifier), `historySearchResults` (collection view by results identifier), `historySearchResultsHost` (any descendant by host identifier). The header doc comment states why: while search is active the scope bar is a second segmented control, so an unqualified query or its first match can return either; the string subscript matches identifier, title, label, value or placeholder, so only unique identifiers are used.

B. `HistoryAuditSystemControls.swift`: replace the placeholder-label key constant with a constant equal to `HistoryUIID.searchField`; the `textClipped` case keys on it (reason text "native search field text"). Update the type's doc bullet to say the native search field is matched by its identifier since ADR-0015 (it was matched by its placeholder label before). Keep every other rule unchanged and narrow (one audit type, one element key).

C. Migrate call sites to the accessors:
   - `HistoryInteractionUITests+Helpers.swift`: `tapSegment` uses `app.historySegmentButton(label)`; reword the comment above it to say the control is the History navigation item's title view, found by identifier (drop the old statement about its slot).
   - `HistoryInteractionUITests+DirectionalTransition.swift`: the three navigation-bar segment queries use `app.historySegmentButton(...)`; delete the doc comment above the rapid-taps-ending-on-Calendar test that describes content following the picker after an animation and the removed method, replace it with one line: a burst ending on Calendar must land on Calendar.
   - `HistoryInteractionUITests.swift`: the Calendar "no search field" assertion uses `app.historySearchField`.
   - `HistorySearchUITests.swift`: private `searchField` returns `app.historySearchField`; `tapScope` uses `app.historyScopeButton(label)`; the "scope picker should be gone" assertion uses `historyScopeButton("Named")`; the two navigation-bar List/Calendar queries use `historySegmentButton`; the file header comment drops the mention of the SwiftUI search modifier and says the search is a UISearchController (ADR-0015), system controls are matched by element type and position, scopes by app-owned labels.
   - `HistoryAccessibilityAuditUITests.swift`: `openCalendar` uses `historySegmentButton("Calendar")`.
   - `HistorySearchAccessibilityAuditUITests.swift`: the field lookup uses `app.historySearchField`.
   - `HistoryDaySectionsUITests.swift`: `test_segmentPicker_isInNavigationBar` takes `let picker = app.historySegment`.
   - `ReduceMotionHistoryUITests.swift`: `openCalendar` uses `historySegmentButton("Calendar")`.

D. The ax5 launch constant needs no change: `AuditLaunch.ax5Category` already uses the working `UICTContentSizeCategoryAccessibilityXXXL` string (the constant that had no effect lives only in the 261129-ggr plan).

E. Do not edit `ProbeAccessibilityAuditUITests` or any Insights test (out of scope, O-1). Commit: `[quick-261129-ggs] History UI tests: stable identifiers, search field exemption key`.
  </action>
  <verify>
    <automated>cd /Users/fempter/Developer/drinkpulse/drinkpulseUITests/Features/History && test -f HistoryUITestElements.swift && [ "$(grep -rn 'segmentedControls' . | grep -v HistoryUITestElements.swift | wc -l | tr -d ' ')" = 0 ] && [ "$(grep -rn 'searchFields.firstMatch' . | grep -v HistoryUITestElements.swift | wc -l | tr -d ' ')" = 0 ] && [ "$(grep -rn 'applyPickerSegment\|thumb animation\|principal slot\|\.searchable\|searchPlaceholderKey\|"Search by name"' . | wc -l | tr -d ' ')" = 0 ] && echo GATES_OK</automated>
    <automated>Gate baselines at HEAD, measured before this plan: [HEAD=11 EXPECT==0] unqualified segmented-control lines outside the helper; [HEAD=3 EXPECT==0] unqualified search-field first-match lines outside the helper; [HEAD=6 EXPECT==0] stale-comment and stale-key lines; the helper file does not exist at HEAD [EXPECT present].</automated>
    <automated>Xcode MCP BuildProject with buildForTesting true, then GetBuildLog with severity warning returns no entries; then from /Users/fempter/Developer/drinkpulse: find drinkpulseUITests -name '*.swift' | xargs wc -l | awk '$2 != "total" && $1 > 300' prints nothing.</automated>
  </verify>
  <done>No History UI test file queries a segmented control or the search field without an identifier; the helper file is the only place that names the identifiers; the exemption is keyed by the search field identifier; the stale delay, slot and search-modifier comments are gone; the UI test target builds with zero warnings; no file is over 300 lines.</done>
</task>

<task type="auto">
  <name>Task 3: New header UI tests, one scoped run of the changed classes, docs and SUMMARY</name>
  <files>drinkpulseUITests/Features/History/HistoryInteractionUITests+DirectionalTransition.swift, drinkpulseUITests/Features/History/HistorySearchUITests.swift, docs/DEVLOG.md, .claude/context/current-focus.md, .claude/context/open-questions.md, .planning/quick/261129-ggs-update-the-history-ui-tests-drinkpulseuitests-features-histo/261129-ggs-SUMMARY.md</files>
  <read_first>
    - drinkpulseUITests/Features/History/HistoryUITestElements.swift (written in Task 2)
    - drinkpulseUITests/Features/History/HistorySearchUITests.swift (private helpers: launchAndOpenHistory, activateSearch, search, row, clearButton, cancelButton)
    - drinkpulseUITests/Features/History/EditDrinkPushUITests.swift lines 23 to 30 (the Back button is the `BackButton` identifier, locale independent)
    - docs/DEVLOG.md tail (append-only; heading format "## YYYY-MM-DD HH:MM — quick ID: title")
    - .claude/context/current-focus.md and open-questions.md heads
  </read_first>
  <behavior>
    - test_segmentSwitch_swapsContentImmediately: after tapping Calendar via `history.segment`, `history.calendar` exists within 0.3 s (shorter than the retired 350 ms swap delay), `history.list` does not exist, and the Calendar segment is selected; tapping List brings `history.list` back within 0.3 s with `history.calendar` gone; repeat the round trip once. The List search field returns afterwards (normal 5 s wait, not tight).
    - test_search_resultsController_showsOnlyWhileFiltering: idle (seeded `search` dataset): `history.list` exists, no `history.search.results`, no scope buttons; after tapping the search field: scope buttons All, Named, Unnamed appear, `history.list` still exists, results still absent; after typing "guin": `history.search.results` exists and `history.list` does not (the covered page is hidden from accessibility); after the clear button: results gone and `history.list` back.
    - test_tapSearchResult_pushesEditDrink_andBackKeepsFilter: search "guin", tap the Guinness row, Edit Drink bar appears with a `BackButton`, tap Back, the bar goes, the Guinness row exists and the unnamed 330 ml row does not (filter still active).
  </behavior>
  <action>
1. Add the three tests. The swap test goes in `HistoryInteractionUITests+DirectionalTransition.swift` (default dataset, uses `openHistoryTab`); the two search tests go in `HistorySearchUITests.swift` using its `launchAndOpenHistory`, `activateSearch`, `search`, `row(containing:)` helpers and the Task 2 accessors. Use XCTest assertions with message strings like the neighbours; no `XCTExpectFailure`, no skips. In the swap test keep the 0.3 s timeout as a local constant; if the test is flaky, do not loosen it past 0.5 s without a DEVLOG note. In the results test, if `history.search.resultsHost` does not resolve in the XCUI tree, drop only that assertion, keep the `history.search.results` ones, and record the finding in the SUMMARY. If `historyScopeButton` does not resolve (the 261129-ggr SUMMARY says scope buttons may show as plain buttons), adjust the accessor in `HistoryUITestElements.swift` and keep one definition. These tests guard shipped behaviour, so they cannot be red first; their non-vacuity rests on asserting new content present and old content absent in the same instant. If `HistorySearchUITests.swift` would pass 300 lines, move the two new tests to a new extension file and widen the needed private helpers to internal.
2. Run once with `RunSomeTests` (target `drinkpulseUITests`, identifiers confirmed via `GetTestList`): only the three new methods plus `HistorySearchAccessibilityAuditUITests/test_historySearch_active_standard_hasNoAuditIssues` (proves the re-keyed exemption). Fix test defects only; if an app defect shows, record it and do not expand scope (O-4).
3. Final scoped run: ONE `RunSomeTests` call listing exactly: `HistoryInteractionUITests` (class), `HistorySearchUITests` (class), `HistoryAccessibilityAuditUITests` (class), `HistorySearchAccessibilityAuditUITests` (class), `ReduceMotionHistoryUITests` (class), `HistoryDaySectionsUITests/test_segmentPicker_isInNavigationBar` (method), and `HistoryUnitDisplayUITests` only if Task 1 changed a file. Expected red, exactly two, both pre-existing and recorded, not fixed: `HistoryAccessibilityAuditUITests/test_historyCalendar_standard_hasNoAuditIssues` (dynamicType on calendar row texts) and `HistorySearchAccessibilityAuditUITests/test_historySearch_active_ax5_hasNoAuditIssues` (contrast on the empty-state hint). Any other red: re-run that one method once; if still red fix it when it is a test defect, otherwise record it for the owner. Never `RunAllTests`.
4. End-of-task checklist for a test-only change: BuildProject then GetBuildLog severity warning is empty; file-size find command from AGENTS.md (and over `drinkpulseUITests`) reports nothing; privacy review (no logging, network, SDK added, temporary probes removed); living-docs audit (README, PROJECT, architecture, domain unchanged unless Task 1 outcome B changed behaviour or a boundary; coverage numbers unaffected, UI tests are outside the unit denominator; the owed full suite stays an owner decision, ask before running it).
5. Docs, English, append-only where noted: append a `docs/DEVLOG.md` entry headed with this quick id (what changed, why, the triage verdict and evidence, rejected alternatives such as keeping name-based queries, the exact runs, open items); update `.claude/context/current-focus.md` by replacing the sentence that names this task as the next step with a done status (plus remaining owner device checks and the owed full suite); add to `.claude/context/open-questions.md` only what is new (outcome C evidence, any new unexpected finding, the full-suite decision if not already listed). Write the SUMMARY with: predicted versus observed per class, triage evidence, the exact list of runs with counts, docs cited above, deviations. Commit tests and docs with explicit paths: `[quick-261129-ggs] History UI tests: immediate swap, results controller, result push` and `[quick-261129-ggs] DEVLOG, context and summary`. No push.
  </action>
  <verify>
    <automated>cd /Users/fempter/Developer/drinkpulse && [ "$(grep -rn 'func test_segmentSwitch_swapsContentImmediately\|func test_search_resultsController_showsOnlyWhileFiltering\|func test_tapSearchResult_pushesEditDrink_andBackKeepsFilter' drinkpulseUITests/Features/History | wc -l | tr -d ' ')" = 3 ] && [ "$(grep -c '^## .*quick 261129-ggs:' docs/DEVLOG.md | tr -d ' ')" = 1 ] && test -f .planning/quick/261129-ggs-update-the-history-ui-tests-drinkpulseuitests-features-histo/261129-ggs-SUMMARY.md && echo GATES_OK   # [HEAD: new tests=0, DEVLOG heading=0, SUMMARY absent; EXPECT 3 / 1 / present]; plus the Task 3 step 3 RunSomeTests call: green except the two named pre-existing findings; GetBuildLog severity warning empty.</automated>
  </verify>
  <done>The three new tests pass; the single final run shows every listed class green except the two named pre-existing tests; the five audit tests that failed on the search-field exemption pass; the SUMMARY lists exactly the runs made; DEVLOG, current-focus and (if needed) open-questions are updated; nothing is pushed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| UI-test launch arguments to app | `-dp_uitest*` hooks seed in-memory synthetic fixtures; existing, launch-argument gated, DEBUG only. This plan adds no hook. |
| Test code to audit verdict | The exemption closure decides which accessibility findings are ignored. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-ggs-01 | Tampering | `HistoryAuditSystemControls` exemption | medium | mitigate | One audit type (`textClipped`) on exactly one element key (the search field identifier); every exempted finding stays recorded as a warning; the two pre-existing findings stay red, not exempted. |
| T-ggs-02 | Information disclosure | Triage probes and any app fix | medium | mitigate | No new hooks or fixtures; temporary probes (logs, probe tests) are removed before commit and never print drink, note, or profile values; no `print`; AGENTS.md privacy rules hold. |
| T-ggs-03 | Tampering | Regression guards weakened to get green | medium | mitigate | Swap timeout fixed at 0.3 s (any widening needs a DEVLOG note and stays at most 0.5 s); no `XCTExpectFailure`, skip, or deleted assertion; known-red tests stay red and are recorded. |
| T-ggs-04 | Elevation of privilege | Outcome B app fix adds network, SDK, or weakened data protection | low | mitigate | On-device only; no URL, socket, or third-party code; no data-protection change; flagged to the owner if a fix would need one. |
| T-ggs-SC | Tampering | npm/pip/cargo installs | low | accept | The plan has no package-manager install task (Swift only, no third-party packages per AGENTS.md). Adding one would invalidate this plan. |
</threat_model>

<verification>
Coverage audit (GOAL, REQ, RESEARCH, CONTEXT): REQ and RESEARCH: none for a quick item; CONTEXT: the orchestrator constraints O-1 to O-6.
- Segment control by stable identifier (item text, O-3): Task 2.
- Search field and scope bar by stable identifier or app label: Task 2 accessors; exercised in Task 3.
- Results controller only while filtering: Task 3 test 2.
- Rows pushing Edit Drink via UIKit: list rows are already covered by EditDrinkPushUITests (not run, O-1); calendar day rows by an existing History interaction test; search-result rows by Task 3 test 3.
- Immediate List/Calendar swap: Task 3 test 1.
- Re-key stale exemption (5 tests): Task 2 B, proven in Task 3 step 2 and 3.
- HistoryUnitDisplayUITests triage: Task 1.
- Stale delay comments removed: Task 2 C.
- Pre-existing findings left alone: Task 3 step 3 expected-red list.
- AX launch constant: Task 2 D (no change needed).
- Docs (DEVLOG, current-focus, open-questions): Task 3 step 5.
- Test-scope limit: the only runs are Task 1 steps 2 and 5, Task 3 steps 2 and 3, and at most one HistoryHeaderStateTests run.
</verification>

<success_criteria>
- Zero History UI test queries rely on an unqualified segmented-control query or a first match for the header controls.
- The five audit tests that failed `textClipped` on the search field pass; exactly two pre-existing audit findings remain red and are recorded.
- Three new tests pass; the swap test asserts new content within 0.3 s and old content gone.
- `HistoryUnitDisplayUITests` is classified with evidence; an app fix exists only for outcome B.
- Build has zero warnings, no file is over 300 lines, nothing is pushed, the full suite was not run.
</success_criteria>

<output>
Create `.planning/quick/261129-ggs-update-the-history-ui-tests-drinkpulseuitests-features-histo/261129-ggs-SUMMARY.md` when done
</output>
