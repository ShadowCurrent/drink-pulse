---
phase: 13-ui-test-stabilization
reviewed: 2026-12-11T00:00:00Z
depth: quick
files_reviewed: 98
files_reviewed_list:
  - .claude/context/current-focus.md
  - .claude/context/open-questions.md
  - docs/architecture.md
  - docs/DEVLOG.md
  - drinkpulse/Features/AddDrink/Components/DrinkServingSection.swift
  - drinkpulse/Features/AddDrink/Components/ServingOptionList.swift
  - drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift
  - drinkpulse/Features/History/Components/EventRow.swift
  - drinkpulse/Features/History/Components/HistoryDayHeader.swift
  - drinkpulse/Features/History/EditEventView.swift
  - drinkpulse/Features/History/HistorySearchResultsQueryView.swift
  - drinkpulse/Localizable.xcstrings
  - drinkpulse/UITestSeed.swift
  - drinkpulseUITests/ (all 85 UI-test files listed in review-files.txt, pattern-scanned)
findings:
  critical: 0
  warning: 2
  info: 5
  total: 7
status: issues_found
---

# Phase 13: Code Review Report

**Reviewed:** 2026-12-11
**Depth:** quick (pattern scan plus read of every changed production hunk and the shared UI-test helpers)
**Files Reviewed:** 98
**Status:** issues_found

## Summary

No critical issues. Production changes are small and consistent with AGENTS.md: no force-unwraps, no new logging, no network, `UITestSeed` additions sit inside the `#if DEBUG` block and only clear defaults keys, no file over 300 lines. Every UI-test file that calls `.launch()` builds its app through `XCUIApplication.dpMake`; the only bare `XCUIApplication()` is inside the helper itself, so the English-launch migration is complete. Docs diffs are additive (DEVLOG has 131 added lines, 0 removed). Two warnings and five low-risk items below.

## Warnings

### WR-01: ServingOptionRow renders a blank value when the selection is not in `options`

**File:** `drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift:19-30`
**Issue:** `currentLabel` falls back to `""` when `selection` matches no option. The row then shows the title plus an empty second line (`title + "\n"` with an empty value), and VoiceOver gets an empty `accessibilityValue`. `ServingOptionList` shows no checkmark either. The wheel `Picker` this replaces has the same hole, but it was only a visual glitch there. Add Drink seeds `volumeMl` from `preset.defaultVolumeMl`, which is not guaranteed to be in `volumes(for: unitSystem)` until the guarded `onAppear` default runs, so the first AX frame can render blank. `DrinkServingRowsUITests` asserts a non-empty value only after a stable launch, so it would not catch a transient or an edge-case blank.
**Fix:** Fall back to a visible, localized value instead of an empty string, and skip the newline when empty.
```swift
private var currentLabel: String {
    options.first { $0.value == selection }?.label ?? String(localized: "addDrink.serving.none")
}
```
Alternatively snap the selection into `options` (as `DrinkServingOptions.nearest` does for ABV) before showing the row.

### WR-02: D13-04 exemption has no upper bound and no screen/page scope

**File:** `drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift:11-14`
**Issue:** `elementlessTextClipped` exempts every `textClipped` issue with `element == nil` on any page the Settings AX5 scrolling audit visits. The justification (text cut under the tab bar glass and nav bar on page 2) is specific, but the predicate would also hide a real regression that happens to produce an element-less clip report, for example new clipped text on another page. The count is attached to the result but nothing fails when it grows.
**Fix:** Pin the expected count per page in the test (`XCTAssertLessThanOrEqual(exemptedCount, N)`), or restrict the closure to the known page/variant (`issue` plus `variant == "ax5 page 2"`), so a new element-less clip fails.

## Info

### IN-01: Compact empty state uses the generic "No Results" title for the unnamed-filter case

**File:** `drinkpulse/Features/History/HistorySearchResultsQueryView.swift:108-111`
**Issue:** At accessibility sizes both `.noMatches` and `.unnamedHasNoName` use `history.search.noResults.shortTitle`. The unnamed case previously had its own title (`history.search.unnamed.title`) that explained why there were no matches. Only the description now carries that meaning.
**Fix:** Pass a compact title per case into `emptyState(title:compactTitle:description:)`, or confirm the loss is intended.

### IN-02: Stale comment about `.navigationLink` picker

**File:** `drinkpulse/Features/AddDrink/DrinkDetailInputView.swift:30`
**Issue:** The comment says `onAppear` re-runs when a "pushed `.navigationLink` picker pops back". Since 13-13 it is a `NavigationLink` to `ServingOptionList`. The guard is still correct and needed.
**Fix:** Reword to "a pushed `ServingOptionList` pops back". `docs/architecture.md:69` and `:137` also describe `.navigationLink` pickers; line 137 is still true for Settings, line 69 is only about Settings pickers, so no change needed there.

### IN-03: Duplicate accessibility labels

**File:** `drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift:44-50`, `ServingOptionList.swift:41`
**Issue:** `ServingOptionRow` sets `.accessibilityLabel(title)` on the inner `Text` and again on the `NavigationLink`. `ServingOptionList.row` sets `.accessibilityLabel(option.label)` on a button whose only text is already `option.label`. Both are redundant.
**Fix:** Drop the inner `Text` label in the row and the label in the list row.

### IN-04: Option identity keyed on the value

**File:** `drinkpulse/Features/AddDrink/Components/ServingOptionList.swift:14`
**Issue:** `ForEach(options, id: \.value)` plus `option.value == selection` marks every option with the same value as selected and gives duplicate IDs if two options share a value. Today `DrinkServingOptions.volumeOptions` appends the "current" volume only when no equal volume exists, and the old wheel used the same key, so no defect is reachable. The row is generic, so the assumption should be documented.
**Fix:** Note in `ServingOption`'s doc comment that `value` must be unique within a list.

### IN-05: Debug `print` and fixed sleeps in UI tests

**File:** `drinkpulseUITests/Features/AddDrink/AddDrinkFlowUITests.swift:157`; `usleep(150_000..800_000)` in `HealthWriteHooksUITests`, `KeyboardDismissUITests`, `EditDrinkPushUITests`, `HistorySwipeActionsUITests`, `InsightsScrubUITests`, `DashboardUITests` and others
**Issue:** The `print("drinkForm.confirm label: ...")` is leftover debug output. The fixed sleeps are timing-based waits, which is the flake class this phase targets. The `Thread.sleep` and `print` in `SheetDismissTabSwitchUITests` are intentional frame-sampling and metric emission, so they are fine.
**Fix:** Remove the `print`. Replace short sleeps with `waitForExistence` or a frame-stability poll where practical.

---

_Reviewed: 2026-12-11_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: quick_
