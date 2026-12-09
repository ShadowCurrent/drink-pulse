---
phase: 13-ui-test-stabilization
plan: 10
subsystem: ui-tests
status: complete
tags: [xcuitest, locale, uit-03, polish-locale]
requires: ["13-09"]
provides:
  - "PolishLocaleUITests (5 tests, (pl)/pl_PL): export save panel, History today header and row time, calendar today cell, onboarding default unit, Add Drink cancel; 3 of 3 class runs green"
  - "13-TRIAGE.md: Polish-locale suite, UIT-03 hierarchy probe, UIT-03 audit table (22 patterns), label-query site table (44 rows), held-out checks 0/0"
  - "Add Drink cancel, step-2 'no Cancel' checks and sheet grabber matched by position or identifier set, not by system-provided label"
affects: ["13-15"]
key-files:
  created:
    - drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift
    - drinkpulseUITests/Features/Shell/PolishLocaleUITests+History.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkSheetQueries.swift
  modified:
    - drinkpulseUITests/Features/Shell/ShellNavigationUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkDragIndicatorUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkFlowUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkDynamicTypeUITests.swift
    - drinkpulseUITests/Features/Shell/SheetDismissTabSwitchUITests.swift
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
decisions:
  - "Executed inline in one session (token budget), no executor"
  - "Cancel label under (pl): English (probe passed); query replaced by position anyway (UIT-03)"
  - "Export test waits for the picker bar by identifier; the filename field is checked only when shown (the picker opened once as a folder browser without it)"
  - "Shared AddDrinkSheetQueries.swift instead of a private grabber helper in each of two files (one helper, no duplication)"
  - "Grabber wait uses XCTNSPredicateExpectation with XCTWaiter().wait(for:timeout:), as the plan said (switched after review; the first version's deadline loop rested on an unverified Swift 6 isolation claim that the compiler did not confirm)"
metrics:
  completed: 2026-12-09
  tasks: 3
---

# 13-10 Summary

**Task 1.** `PolishLocaleUITests` (XCTest class: Apple's XCTest overview says to continue to use XCTest for UI
tests) launches with `XCUIApplication.dpMake(locale: .polish)`. The export method's first series failed on r2:
the out-of-process document picker opened as a folder browser ("Na moim iPhonie", Save = "Zachowaj") with no
`DOCPicker.filenameTextField`. Fix: wait up to 20 s for `FullDocumentManagerViewControllerNavigationBar`
(identifier), check the filename field only when present, Save by last index. Failed series moved to
`build/p13/summaries/superseded/`; the new series r1 to r3 passed (gate `3`).

**Task 2.** Added onboarding (pl_PL defaults to "Millilitres"), Add Drink cancel, History today header plus row
time, calendar today cell by day number. Cancel probe (label query) passed under `(pl)`: the label is English.
The query is now `navigationBars["Add Drink"].buttons.element(boundBy: 0)`. Class runs r1 to r3: 5 of 5 each.
Observed under pl_PL: 24-hour time (`logged at 19:27`) and dot decimals (`2.0 std`, `5.0 percent ABV`), recorded
under Deferred observations with a pointer to the app-wide locale-aware number-formatting todo; not fixed here.

**Task 3.** Hierarchy probe: Xcode MCP `DeviceInteractionSynthesize` refused the inline session ("Session not
found"; the tool requires a device-interaction subagent), so a one-off uncommitted XCUITest probe attached the
hierarchy (MCP gap, named in the ledger). Results: grabber has no identifier (frame 151,58 100x24), Add Drink bar
has one button (index 0, cancel), step-2 bar button identifiers `BackButton`, `drinkForm.confirm`. Changes: Add
Drink cancel by position at all 7 sites (ShellNavigation x3, DragIndicator, Flow, DynamicType, SheetDismiss
one-line, not run); step-2 absence checks are identifier-set checks; grabber by position
(`waitForSheetGrabber(above:)`: centred button whose centre lies above the sheet bar). Every remaining
system-control-word query (44) is an app-owned English label, classified from `String(localized:)` keys.
Held-out checks: 0 and 0. MCP build for testing: zero warnings in `drinkpulseUITests`. Class runs:
AddDrinkFlow 9/9, AddDrinkDragIndicator 1/1, AddDrinkDynamicType 2/2, ShellNavigation 6/6 (VoiceOver test ran).
No SheetDismissTabSwitchUITests run.

## Apple sources (Xcode MCP DocumentationSearch)

- XCTest "Handling UI Interruptions" and `addUIInterruptionMonitor` (not used: 0 matches).
- `XCUIElementQuery.element(boundBy:)`: index into the query's results (position queries).
- `XCUIElement.waitForExistence(timeout:)`: returns false when the timeout expires (bounded condition waits).
- `XCTWaiter.wait(for:timeout:)` checked; not used (see decisions).

## Deviations

1. Export presence signal changed from the filename field to the picker bar identifier (observed picker variant).
2. Hierarchy probe by an uncommitted XCUITest instead of MCP DeviceInteraction (MCP refused the inline session).
3. Grabber helper shared in `AddDrink/AddDrinkSheetQueries.swift` (9th file) instead of a private helper in
   each of the two test files.

## Post-review correction (2026-12-09)

The first version waited for the grabber with a deadline loop and justified it by Swift 6 MainActor isolation.
That claim was not checked: the `XCTNSPredicateExpectation` + `XCTWaiter().wait(for:timeout:)` version builds
with zero warnings. The helper now uses it. Re-runs: AddDrinkDragIndicatorUITests r2 Passed; AddDrinkFlowUITests
r2 Failed (step-2 wait `timeout: 1` allowed one predicate evaluation, during a brief "Beer" bar existence retry),
r3 Passed after the step-2 wait took the default 5 s. Ledger rows in 13-TRIAGE.md.

Summaries were read from the MCP bundle when finalized and from the DerivedData `Logs/Test` copy otherwise.
File-size check prints nothing. Commits local, not pushed.
