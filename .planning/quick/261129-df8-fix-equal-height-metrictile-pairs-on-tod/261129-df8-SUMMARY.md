---
phase: quick-261129-df8
plan: 01
subsystem: design-system
tags: [swiftui, layout, metrictile, tilepair, uitest]
status: complete
requirements: [REQ-quick-tile-pair-equal-height]
key-files:
  created:
    - drinkpulseUITests/Features/Dashboard/DashboardTilePairHeightUITests.swift
  modified:
    - drinkpulse/DesignSystem/MetricTile.swift
    - drinkpulse/Features/Dashboard/DashboardView.swift
    - docs/DEVLOG.md
    - .claude/context/current-focus.md
decisions:
  - "MetricTile content VStack frame: maxWidth/maxHeight .infinity, topLeading, so the GroupBox fills the TilePair frame"
actuals:
  tokens: 9000
  tasks: 3
  commits: 3
plan_head_before: eb9142e
plan_head_after: c70968753166430d878898bc9561477a5f15c4d5
completed: 2026-11-29
---

# Phase quick-261129-df8 Plan 01: Equal-height MetricTile pairs Summary

One-modifier fix in `MetricTile` (content VStack now max width and max height, top-leading) so both tiles of a `TilePair` render with equal card heights; proven by a red-then-green XCUITest on the real Today screen.

## Commits (local, nothing pushed)

- 9988117 RED: `DashboardTilePairHeightUITests`, `identifier` pass-through in `MetricTile`, `today.tile.*` identifiers in `DashboardView`
- e327a80 GREEN: `MetricTile` frame fix plus `Tiles · unequal content` preview
- c709687 docs: DEVLOG entry, one line in `current-focus.md`

## Red and green evidence (iPhone 18 Pro simulator, Xcode MCP, scoped)

- RED, streak pair: `today.tile.streak` 122.67 pt vs `today.tile.soberThisMonth` 104.33 pt (fails on the height assertion; precondition assertions on the detail line passed).
- RED, Calories / Drinks pair: 85.33 pt vs 86.67 pt, tolerance 1 pt. The plan expected this to pass before the fix; it did not (flame and wineglass symbols have different heights, so the label rows differ). Same defect, same mechanism, so the test was not weakened. Its doc comment was corrected accordingly.
- GREEN: both `DashboardTilePairHeightUITests` pass after the fix.
- Regression: `DashboardTilePairHeightUITests`, `DashboardUITests`, `DashboardAlcoholFreeUITests`, `DashboardDynamicTypeUITests`, `DashboardAccessibilityAuditUITests`: 16/16 passed.
- Build: zero warnings (`GetBuildLog` severity warning returned nothing), both before and after the fix.
- `RenderPreview` of the new preview: both text columns top-aligned. The GroupBox card chrome is not visible in the snapshot, so equal card heights are proven by the UI test, not by the picture.

## Apple documentation consulted (Xcode MCP DocumentationSearch)

- `View.frame(minWidth:idealWidth:maxWidth:minHeight:idealHeight:maxHeight:alignment:)`: frame adopts the proposed size clamped to the constraints and positions the child by `alignment`; without a max constraint it adopts the child's size (why the card stayed at content height).
- `Alignment.topLeading`: guide marking the top and leading edges.
- `accessibilityIdentifier(_:)`: listed under View accessibility "Identity".
- `XCUIElement.frame`: no page returned by the search; used as in existing UI tests.
- The search results carried no availability lines; recorded as such in the DEVLOG.

## Deviations from Plan

**1. [Rule 1 - Test expectation] Calories / Drinks guard was red, not green, before the fix**
- Found during: Task 1 RED run
- Issue: the plan assumed equal heights for one-line tiles; measured 1.33 pt gap (symbol height difference).
- Fix: kept the 1 pt tolerance, corrected the test comment; the Task 2 fix turned it green.
- Commit: 9988117 (comment), e327a80 (fix)

No other deviations. Task 1 used `buildForTesting: true` on `BuildProject` so the UI test target compiled.

## Checks

- File size: no Swift file over 300 lines (find command returned nothing); `MetricTile.swift` about 100 lines, new test file 70 lines.
- Full suite not run (owner instruction, overrides the AGENTS.md escalation rule); only scoped Dashboard UI classes ran.
- Task 2 diff removes 1 production line (the old frame) plus the comment-free additions; the awk/grep count printed 3 because `git show` header lines starting with `-` were included in the grep, the numstat shows `15 insertions, 1 deletion`. No comment removed, `TilePair.swift` untouched.
- Living docs: README.md and `.planning/PROJECT.md` do not mention MetricTile/TilePair; `docs/architecture.md` bullet does not contradict equal-height pairs. No change needed.
- No push, no AI attribution in commit messages. Xcode MCP used throughout (main checkout, not a worktree).

## For the owner

`.claude/context/current-focus.md` still says the UIKit tab bar work lives on unmerged branch `try/uikit-tab-lens`, but git shows those commits on `main` and no such local branch. Not edited (out of scope); worth correcting.

## Known Stubs

None.

## Threat Flags

None.

## Self-Check: PASSED

Files exist (test file, MetricTile, DashboardView, DEVLOG, current-focus); commits 9988117, e327a80, c709687 are ancestors of HEAD.
