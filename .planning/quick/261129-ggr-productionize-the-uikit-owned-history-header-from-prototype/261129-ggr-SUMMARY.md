---
phase: quick-261129-ggr
plan: 01
status: complete
subsystem: History
tags: [uikit, history, swiftui, uisearchcontroller, adr-0015]
requirements: [REQ-quick-history-uikit-header]
key-files:
  created:
    - drinkpulse/Features/History/Header/HistoryHeaderState.swift
    - drinkpulse/Features/History/Header/HistoryAccessibilityID.swift
    - drinkpulse/Features/History/Header/HistoryNavigation.swift
    - drinkpulse/Features/History/Header/HistoryHeader.swift
    - drinkpulse/Features/History/Header/HistoryHostingController.swift
    - drinkpulse/Features/History/Header/HistoryHostingController+Search.swift
    - drinkpulse/Features/History/Header/HistoryPages.swift
    - drinkpulse/Features/History/Header/HistorySearchResultsPage.swift
    - drinkpulse/Features/History/HistorySearchPreviewData.swift
    - drinkpulse/Features/History/HistoryView+Previews.swift
    - drinkpulse/Features/Shell/ShellEnvironment+Preview.swift
    - drinkpulseTests/Features/History/Header/HistoryHeaderStateTests.swift
    - docs/decisions/0015-uikit-history-header.md
  modified:
    - drinkpulse/Features/History/HistoryView.swift
    - drinkpulse/Features/History/Components/HistoryEventRow.swift
    - drinkpulse/Features/History/HistoryListQueryView.swift
    - drinkpulse/Features/History/EditEventView.swift
    - drinkpulse/Features/History/EditEventView+Actions.swift
    - drinkpulse/Features/Shell/RootShellView.swift
    - docs/architecture.md
    - README.md
    - .planning/PROJECT.md
    - docs/DEVLOG.md
    - .claude/context/current-focus.md
    - .claude/context/open-questions.md
  deleted:
    - drinkpulse/Features/History/HistorySearchableList.swift
actuals:
  tasks: 3
  commits: 7
plan_head_before: 1fde94a3aed5c5526ec78f68290d9c147ad11798
plan_head_after: 407d5f12b5fdb1197d444f69a53b7358ca056a56
completed: 2026-11-29
---

# Quick 261129-ggr: UIKit-owned History header

The History bar is owned by UIKit: a `UINavigationController` rooted at `HistoryHostingController` (a `UIHostingController` subclass), a `UISegmentedControl` in `navigationItem.titleView`, a native `UISearchController` with the All / Named / Unnamed scope bar and a results controller, and rows and Edit Drink pushing and popping through a UIKit navigator. The 350 ms segment-swap delay and its mirror state are gone. Branch `feature/history-uikit-header`, 7 local commits, nothing pushed.

## Owner decision recorded (mid-run override)

The owner (relayed by the orchestrator) cut test runs to: `HistoryHeaderStateTests` and one `EditDrinkPushUITests` run at the end; no other UI class; use builds and a simulator walk for the rest; never `RunAllTests`. The message arrived after most scoped runs below had already happened. Those earlier runs are listed as they ran, and nothing further was run after the message except the final `EditDrinkPushUITests` + `HistoryHeaderStateTests` run (28/28 green). Neither the full suite nor coverage was run (coverage is a command-line step; the full suite is owed, see below).

## New accessibility identifiers (for 261129-ggs)

- `history.segment`: the `UISegmentedControl` in the title view (label `View`, buttons `List` and `Calendar`, found under `navigationBars`).
- `history.search.bar`: the `UISearchBar` (the interaction hierarchy exposes the `SearchField` element as `history.search.field`).
- `history.search.field`: the search text field.
- `history.search.resultsHost`: the view of the search results controller.
- `history.list`: the SwiftUI `List` of the paginated list (shows as a `CollectionView`).
- Scope bar: no public view accessor in `UISearchBar.h`, so no identifier. Its buttons are `All`, `Named`, `Unnamed` inside `segmentedControls` (they exist only while search is active; then `segmentedControls.firstMatch` may be either control, so address the title view control by `history.segment`; in the XCUI hierarchy the scope buttons are plain `Button`s under the search area).
- Unchanged: `history.search.results`, `history.calendar`, `history.dayHeader`, `history.row.logAgain`, `history.row.delete`, `history.calendar.today`, `addDrink.button`, `editDrink.*`, `drinkForm.confirm`, `confirmDeleteButton`. Bars still found as `History` and `Edit Drink`.
- Note for query writers: while results are shown the covered page list is now hidden from accessibility, so `history.list` rows are not queryable during an active filter.

## History UI tests: predicted versus observed

Run before the override, scoped, on the iPhone 18 Pro simulator, after the two product fixes below.

| Class | Predicted | Observed |
|-------|-----------|----------|
| `HistorySearchUITests` (9) | break | Observed: 2 failed first (covered list still in the accessibility tree), 9/9 green after fix 2. No edit needed. |
| `HistorySearchAccessibilityAuditUITests` | break | Observed: both fail. `textClipped` on `history.search.field`: the exemption in `HistoryAuditSystemControls` is keyed by the label `Search by name`, and the field is now keyed by its identifier. Stale exemption key. The AX5 variant also reports `contrast` on "Check the spelling or try a new search." (the open plan-0045 "search AX5 empty-state" finding, pre-existing). |
| `HistoryAccessibilityAuditUITests` | break | Observed: `test_history_standard/dark/ax5_hasNoAuditIssues` fail on the same `textClipped` exemption key (stale). `test_historyCalendar_standard_hasNoAuditIssues` fails with `dynamicType` on row texts: pre-existing (plan 0045 retrospective, plan 0047 retrospective). The `...NoDynamicTypeIssues` and `calendar_ax5` tests pass. |
| `HistoryInteractionUITests` (directional transition tests) | stale comment only | Observed: all 17 pass, including every `segmentSwitch` test. Comment in `+DirectionalTransition` about the delay is stale text only. |
| `HistorySwipeActionsUITests`, `ContextMenuDeleteConfirmationUITests`, `WrongRowContextMenuTargetUITests` | not predicted | Observed: all pass. |
| `EditVolumeIntegrity`, `EditKeyboardDismiss`, `EditDeleteConfirmation`, `DuplicateEditPersistence`, `EditDrinkAccessibilityAudit`, `HistoryDaySections`, `ReduceMotionHistory`, `HistoryDynamicType` | not predicted | Observed: all pass. |
| `HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle` | not predicted | Observed: fails, "US mode: EventRow should show 'fl oz'". Not investigated (override arrived); cause unknown, may be a query that depends on the removed SwiftUI hierarchy or a real regression. Left for 261129-ggs to triage. |
| `UIKitTabShellUITests`, `ShellNavigationUITests`, `HealthWriteHooksUITests` (History tests) | not predicted | Observed before the override: 21/21 pass together with `EditDrinkPushUITests`. |

Test names and the full stale-versus-pre-existing split for 261129-ggs: stale exemption key (5 tests: both search audits' two variants and the three History idle variants), pre-existing findings (calendar standard `dynamicType`; search AX5 empty-state contrast), unknown (`HistoryUnitDisplayUITests`).

## Simulator verification (iPhone 18 Pro, iOS 27.2, Xcode MCP only)

Launch arguments `-dp_onboarding_done YES -dp_uitest YES -dp_uitest_unit metric -dp_uitest_dataset search`. The tool has no keyboard typing, so typing "guin" was covered by the UI tests, not by hand.

1. Segment swap: three Calendar and List cycles, hierarchy captured after each tap: selection and content changed in the same capture; no search on Calendar, search bar present and empty on List. The thumb animation cannot be judged from stills: owner device check.
2. Search: bar shows stacked on List; tapping it shows the scope bar All / Named / Unnamed and hides the title control (system search takes over the bar); the page list stays while nothing is filtered; Named scope with empty text shows named drinks; Unnamed shows the unnamed drink; Cancel returns the list and hides the scope bar.
3. Rows: list row, results row and calendar day row each push Edit Drink with a Back button (label History) and the tab bar visible. After Back or Save from a results row the search stays active. Rapid-tap guard not stressed.
4. Edit: type row pushes the type list and returns showing the new type (Wine); Save pops and the row shows the change; Log Again pops and a copy appears (3 drinks); Delete shows the dialog, confirm pops and the row is gone.
5. Empty dataset: `NoDrinksYetView` shows, no search bar, control works; console shows "View 'History' appeared in 146 ms".
6. Tap highlight: not observable through the tool (the capture is taken after the gesture): owner device check.
7. Appearance: the simulator is in dark appearance, so dark was seen throughout (pages and pushed pages show the backdrop). At AX XXXL (`UICTContentSizeCategoryAccessibilityXXXL`; the plan's constant `...ExtraExtraExtraLarge` has no effect) the segmented control keeps its system font, is not clipped, remains tappable; search bar and rows scale. Light was not re-checked here.
8. Re-tap History while Edit Drink is pushed: pops to the History root (hierarchy had the Edit form before the tap, none after).

The interaction tool refused workspace-session synthesize calls ("Session not found"; it asks for a subagent that loads a `device-interaction` skill that is not available here), so a plain session on the same simulator was used for taps; the app launched by the workspace session expires after about two minutes, so it was relaunched several times.

## Defects found and fixed

1. **Search bar not showing** (found in the walk): `preferredSearchBarPlacement = .stacked` set in `viewDidLoad` read back as automatic after the controller was attached later; no search bar appeared. Now set at attach time. Commit 716d564. Cause not determined.
2. **Covered page readable by accessibility** (found by `HistorySearchUITests`, confirmed with a temporary probe test, since deleted): with results shown the unfiltered list stayed in the accessibility tree. SwiftUI `accessibilityHidden` on the page did not remove the `List` rows; `accessibilityElementsHidden` on the hosting controller's view does. Commit 419b8cc.

No logic defect needed a new unit test first; both are UIKit wiring, covered by the History search UI tests (green after fix 2).

## Deviations from plan

- Plan steps held as written. Added `emptyContainer()` to `HistorySearchPreviewData` for the empty-state preview.
- AX constant corrected (above). Extra UI classes beyond Task 3 Part B were run to classify the predicted breakage (before the override).
- The scoped regression of Part B was partly cut by the owner override; no coverage report, no full suite.

## Checks

- Build: zero warnings (`GetBuildLog` severity warning empty after every build). No Swift file over 300 lines. No `print(`, no project file or AGENTS.md change, no AI attribution in commits, nothing pushed.
- Unit: `HistoryHeaderStateTests` 23/23, written first (RED commit 8e89b40: build failed on the missing types). `HistorySearchFilterTests`, `HistoryViewModelTests` pass (56 with the header tests).
- Final run: `EditDrinkPushUITests` 5/5 and `HistoryHeaderStateTests` 23/23.
- Privacy: no logging added (the temporary debug logger was removed before its commit), no network, no new dependency.

## For the owner

- Living-docs contradiction: `current-focus.md` said the UIKit tab bar was on unmerged `try/uikit-tab-lens`; `git branch --contains eb9142e` lists `main`. Status wording corrected.
- Owner memory says "no ADRs for the native port"; the explicit request for ADR-0015 won.
- Device checks: thumb animation, row tap highlight, Back and swipe-back on Edit Drink, AX layout; full suite owed (three or more classes touched); AGENTS.md wording question (a) now names the History header.
- Pushed pages keep the environment from push time (documented in ADR-0015).

## Known Stubs

None.

## Self-Check: PASSED

All 13 created files exist, `HistorySearchableList.swift` is gone, and the seven commits are ancestors of HEAD (`git rev-list` 1fde94a..407d5f1 = 7).
