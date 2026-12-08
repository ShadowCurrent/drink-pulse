---
phase: 13-ui-test-stabilization
plan: 01
subsystem: testing
tags: [xcuitest, triage, xcresulttool, xcode-mcp, accessibility-audit]

requires:
  - phase: 13-ui-test-stabilization
    provides: "13-CONTEXT.md decisions D-01 to D-18, 13-RESEARCH.md leads"
provides:
  - "13-TRIAGE.md ledger: Baseline (pl_DE), Legend with the boundary rule, D-02 inventory of 10 audit classes, confirmed audit rows for plan 13-02, six functional triage rows, HistoryInteraction class-run order"
  - "Measured classification: AddDrinkTypeList step1 deterministic test defect; editCategoryChange app crash (D-08 product path); four functional rows not reproduced"
affects: [13-02, 13-03, 13-11, 13-13, 13-14, 13-15]

actuals:
  tokens: 3900
  tasks: 3
  commits: 3
plan_head_before: 60864aebd0df7e7c021fd2c8b7cf4e50c272aede
plan_head_after: 4a69bb8bd6d104b92522af89c355105839d88a91

tech-stack:
  added: []
  patterns:
    - "Read every MCP run from its .xcresult (summary JSON under build/p13/summaries/); fall back to the DerivedData Logs/Test copy when the MCP temp bundle is not finalized"

key-files:
  created:
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
  modified: []

key-decisions:
  - "HistoryInteractionUITests/test_editCategoryChange_persists() is a real app crash (SwiftUI wheel picker data source trap after Change Type), not a flaky test: route to the D-08 product-fix path"
  - "Four functional D-01 rows (edit name/notes, Export dismiss, unit switch, DL-T07) are 'not reproduced' at 3 of 3 on 2026-12-08 and keep their rows"
  - "Audit rows for plan 13-02: 7 red methods (EditDrink ax5, History calendar standard, History search ax5, Settings x3) plus 3 green D-01 methods (EditDrink dark, Today dark, Today dark over limit)"
  - "When the MCP xcresultBundlePath is not finalized, read the same-named bundle under DerivedData Logs/Test"

patterns-established:
  - "One RunSomeTests call per test id, XcodeListRunDestinations before each run, deviceName checked in every saved summary"

requirements-completed: [UIT-01]

coverage:
  - id: D1
    description: "Triage ledger 13-TRIAGE.md with Baseline, Legend, Inventory, Triage and Deferred sections and the D-05 header"
    requirement: UIT-01
    verification:
      - kind: other
        ref: "Task 1 <automated> verify (ledger, header row, AddDrinkTypeList row, 3 summaries, all name iPhone 18 Pro)"
        status: pass
    human_judgment: false
  - id: D2
    description: "D-02 inventory: one class run for each of the 10 ungated audit classes, red methods and issue keys, confirmed audit rows for plan 13-02"
    requirement: UIT-01
    verification:
      - kind: automated_ui
        ref: "Task 2 <automated> verify (10 class summaries, 10 inventory rows, confirmed-rows heading); no SheetDismissTabSwitch summary"
        status: pass
    human_judgment: false
  - id: D3
    description: "Three isolated runs per functional D-01 row plus the HistoryInteractionUITests class run, each classified from failure evidence"
    requirement: UIT-01
    verification:
      - kind: automated_ui
        ref: "Task 3 <automated> verify (5 ids present, 18 isolated summaries, class summary, all iPhone 18 Pro)"
        status: pass
    human_judgment: true
    rationale: "Classification quality (root-cause sentences, inverse order dependence of the crash) is a judgment the owner should review before plans 13-11 and the D-08 fix"

duration: 41min
completed: 2026-12-08
status: complete
---

# Phase 13 Plan 01: Triage baseline and inventory Summary

**Measured triage ledger for every functional D-01 UI test and all 10 audit classes on iPhone 18 Pro under the Polish baseline; it found a reproducible app crash in the Edit Drink category change.**

## Performance

- **Duration:** 41 min
- **Started:** 2026-12-08T07:06:03Z
- **Completed:** 2026-12-08T07:47:30Z
- **Tasks:** 3 of 3
- **Files modified:** 1 (`13-TRIAGE.md`); no Swift file changed

## Accomplishments

- Baseline recorded: Xcode 27.2 (27B52), iPhone 18 Pro iOS 27.2, `AppleLocale pl_DE`,
  `AppleLanguages (pl-DE, en-DE, de-DE)`, run date Tuesday 2026-12-08.
- `AddDrinkTypeListUITests/test_step1_showsSections_andNoRecent_whenNoHistory()`: Failed 3 of 3
  at line 35 ("Recent must be hidden"). This is a deterministic test defect: the default seed inserts an
  event, so Recent exists. Fix in test (plan 13-11): `-dp_uitest_dataset empty`.
- `HistoryInteractionUITests/test_editCategoryChange_persists()`: the app crashed in 3 of 3 isolated
  runs with the same signature (`EXC_BREAKPOINT` in SwiftUI `DataSource.rows(in:)` <
  `CustomWheelPickerDataSource` < `UIPickerView` layout), after the Wine tap in Change Type. It passed
  in the class run, so this is inverse order dependence. Action: fix in product (D-08 path).
- Not reproduced at 3 of 3: edit name/notes, Export dismiss, HistoryUnitDisplay unit switch, DL-T07.
- D-02 inventory: 10 classes run. Red: EditDrink ax5 (Volume `dynamicType` + `textClipped`), History
  calendar standard (`dynamicType` on calendar-mode texts), History search ax5 (`contrast` on the
  no-results hint), Settings standard/dark/ax5 (`contrast` on `none#type=nil`). Green: EditDrink dark,
  Today dark, Today dark over limit. These green D-01 methods stay on the plan 13-02 list.
- HistoryInteractionUITests class run: 18 of 18 passed, with the alphabetical execution order recorded.

## Task Commits

1. **Task 1: Tracer — ledger skeleton plus AddDrinkTypeList step 1** - `c4d41e1f` (docs)
2. **Task 2: D-02 inventory of the audit classes** - `9da0691e` (docs)
3. **Task 3: Three isolated runs per functional row and classification** - `4a69bb8b` (docs)

## Files Created/Modified

- `.planning/phases/13-ui-test-stabilization/13-TRIAGE.md` - D-05 triage ledger (Baseline, Legend,
  Inventory, confirmed 13-02 rows, Triage, class-run order, Deferred observations)
- Local evidence only (git-ignored, not committed): `build/p13/summaries/13-01-*.json` (31 counted
  summaries), `build/p13/summaries/evidence/` (1 extra call), `build/p13/attach/` (manifests only)

## Decisions Made

- The category-change crash is a product defect that a class run hides. It is routed to the D-08 path
  rather than treated as a flaky test.
- "Not reproduced" rows keep their row and their earlier lead (the unguarded `drinkForm.confirm` tap, the
  D-15 bounded wait for Export) so a recurrence has a ready action.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] MCP result bundle not always finalized**
- **Found during:** Task 1 (run 2) and Task 2 (first class run)
- **Issue:** At the MCP `xcresultBundlePath` (temp copy), the bundle sometimes had no `Info.plist`, so
  `xcresulttool` failed with "Info.plist ... does not exist".
- **Fix:** The helper waits for `Info.plist` and otherwise reads the same-named, finalized bundle under
  the project's DerivedData `Logs/Test/`. Run 2 of AddDrinkTypeList was re-read from that copy. A
  fourth call, made before the fallback was found, went to `build/p13/summaries/evidence/`, outside the
  counted series.
- **Files modified:** none tracked (scratchpad helper only); documented in `13-TRIAGE.md` Deferred observations
- **Verification:** all 31 counted summaries name iPhone 18 Pro and carry a `result`
- **Committed in:** `c4d41e1f`, `4a69bb8b` (ledger notes)

---

**Total deviations:** 1 auto-fixed (1 blocking)
**Impact on plan:** No scope change. Evidence still comes from the bundle, not from MCP counts.

## Issues Encountered

- No failing bundle had a failure screenshot (`--only-failures` export returned only a manifest).
  Failures were classified from the `test-details` failure messages, the `activities` step trail and the
  simulator crash reports.
- The read-first file `.planning/phases/11-ios-27-release-verification/11-EVIDENCE.md` is not at that
  path. The relevant lines quoted in RESEARCH were used instead.
- Classes not run, by design: `SheetDismissTabSwitchUITests` (D1, plan 13-15) and the gated
  `AccessibilityAuditUITests`.
- Full suite not started (owner rule). For this triage-only plan with no code change, a full-suite run is
  not recommended now. Propose one at the phase checkpoint after the fixes land; the owner decides.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 13-02 has the confirmed audit method list (7 red, 3 green D-01).
- The D-08 product fix for the Edit Drink category-change crash needs a plan slot. Its fix is in
  product code (`DrinkServingSection` wheel picker, lead only).
- Plan 13-03 (English helper) can measure a locale-dependent class against this Polish baseline.

## Self-Check: PASSED

- FOUND: `.planning/phases/13-ui-test-stabilization/13-TRIAGE.md`
- FOUND commits: `c4d41e1f`, `9da0691e`, `4a69bb8b`
- Acceptance and plan-level verification re-run: Task 1-3 automated verifies pass; 10 class summaries;
  18 isolated summaries; 0 SheetDismissTabSwitch summaries; no Swift diff since `ca0b1830`;
  `git status --porcelain -- build` empty; no non-series file in the top summaries folder.

---
*Phase: 13-ui-test-stabilization*
*Completed: 2026-12-08*
