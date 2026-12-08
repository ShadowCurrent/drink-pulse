---
phase: 13-ui-test-stabilization
plan: 06
subsystem: ui-tests
status: complete
tags: [xcuitest, locale, launch-arguments, uit-03]
requires: ["13-05"]
provides:
  - "Add Drink UI tests (11 files) launch through XCUIApplication.dpMake() ((en) / en_US)"
  - "13-TRIAGE.md helper-migration rows for AddDrinkFlowUITests, VolumeServingUITests and CurrencyUITests"
affects: ["13-07", "13-08", "13-09", "13-11"]
tech-stack:
  added: []
  patterns:
    - "Scripted one-token sed migration over an explicit file list (no folder glob), reviewed with git diff --stat"
key-files:
  created: []
  modified:
    - drinkpulseUITests/Features/AddDrink/AddDrinkAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkDragIndicatorUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkDynamicTypeUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkFlowUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkPickerFilterUITests.swift
    - drinkpulseUITests/Features/AddDrink/AddDrinkTypeListUITests.swift
    - drinkpulseUITests/Features/AddDrink/CurrencyUITests.swift
    - drinkpulseUITests/Features/AddDrink/CustomNameAutocompleteUITests.swift
    - drinkpulseUITests/Features/AddDrink/HealthWriteHooksUITests.swift
    - drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift
    - drinkpulseUITests/Features/AddDrink/VolumeServingUITests.swift
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
decisions:
  - "No en_US side-effect fix was needed in AddDrinkFlowUITests, VolumeServingUITests or CurrencyUITests: both volume tests already pass their own -dp_uitest_unit, and the USD default and EUR menu label hold under en_US"
  - "UIT-03 stays Pending in REQUIREMENTS.md: plans 13-07 to 13-10 and 13-15 still carry it (same rule as 13-03 to 13-05)"
metrics:
  duration: "7 min"
  completed: 2026-12-08
actuals:
  tokens: 2192
  tasks: 2
  commits: 2
plan_head_before: 6683067f420d09b89c8e1a2491798783c92d80a7
plan_head_after: 48710adf92f47bc1ebfebe6c5ff322b2e69395e6
requirements-completed: []
coverage:
  - deliverable: "Add Drink launch sites migrated to dpMake()"
    human_judgment: false
    verification:
      - kind: command
        ref: "bare-initializer count over the 11 files == 0; dpMake() count == 11; git diff --stat 11 files, 11 insertions, 11 deletions"
        status: pass
      - kind: command
        ref: "MCP BuildProject buildForTesting + GetBuildLog severity warning (0 entries)"
        status: pass
  - deliverable: "Three Add Drink classes green under en_US"
    human_judgment: false
    verification:
      - kind: command
        ref: "13-runs-gate.sh --class --allow-known 13-TRIAGE.md latest 13-06-AddDrinkFlowUITests-class-r*.json"
        status: pass
      - kind: command
        ref: "13-runs-gate.sh --class --allow-known 13-TRIAGE.md latest 13-06-VolumeServingUITests-class-r*.json"
        status: pass
      - kind: command
        ref: "13-runs-gate.sh --class --allow-known 13-TRIAGE.md latest 13-06-CurrencyUITests-class-r*.json"
        status: pass
---

# Phase 13 Plan 06: Add Drink helper migration Summary

All 11 launch sites in the Add Drink UI test folder now build the app with `XCUIApplication.dpMake()`, so they run pinned to `(en)` / `en_US`. A one-token `sed` substitution over the explicit file list made the change: one changed line per file, no other edit. `AddDrinkFlowUITests` (9 tests), `VolumeServingUITests` (2 tests) and `CurrencyUITests` (2 tests) ran green on iPhone 18 Pro under en_US with no test change.

## Tasks

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 (tracer) | Migrate the AddDrink folder; AddDrinkFlowUITests under en_US | ac2a49af | 11 test files (11 lines) |
| 2 | VolumeServingUITests and CurrencyUITests runs; ledger rows | 48710adf | 13-TRIAGE.md |

Tracer gate (end-of-phase, automated verify only): the verify passed, so expansion continued without a checkpoint.

## Checks

- No file in the 11 assigns `launchArguments =` or sets `-AppleLanguages` / `-AppleLocale` itself (grep before the edit found none).
- MCP `BuildProject` (`buildForTesting: true`) recompiled the UI test target (log shows `Compiling AddDrinkDynamicTypeUITests.swift, AddDrinkFlowUITests.swift`); `GetBuildLog` at severity warning returned 0 entries.
- Each run was preceded by `XcodeListRunDestinations` (active: iPhone 18 Pro, iOS 27.2). All three saved summaries name iPhone 18 Pro.
- The seeded profile defaults to metric (`UITestSeed.resolvedUnitSystem`); both `VolumeServingUITests` tests pass their own `-dp_uitest_unit` (`metric`, `imperial`), so no `-dp_uitest_unit` addition was needed.
- Evidence hygiene: no non-series `13-06-*.json` file in the top summaries folder.
- AGENTS.md file-size check: no Swift file over 300 lines.
- `git status --porcelain -- drinkpulseUITests .planning/phases/13-ui-test-stabilization` is empty after Task 2.

## Run evidence (iPhone 18 Pro, build/p13/summaries/)

| Class | Result | File |
|-------|--------|------|
| AddDrinkFlowUITests | 9 passed | 13-06-AddDrinkFlowUITests-class-r1.json |
| VolumeServingUITests | 2 passed | 13-06-VolumeServingUITests-class-r1.json |
| CurrencyUITests | 2 passed | 13-06-CurrencyUITests-class-r1.json |

The MCP temp bundle of the CurrencyUITests run had no `Info.plist` when read, so its summary was read from the same-named finalized bundle under DerivedData `Logs/Test` (the 13-01 fallback). The other two temp bundles were finalized and read directly.

The other 8 migrated files were not run in this plan; the plan runs only the three classes above. `AddDrinkTypeListUITests` keeps its known red baseline row (fixed in plan 13-11). All 11 compiled with zero warnings.

## Deviations from Plan

None - plan executed exactly as written. `VolumeServingUITests.swift` and `CurrencyUITests.swift`, listed under Task 2, needed no change because both classes passed.

## TDD Gate Compliance

Not applicable: `type: execute` plan, no `tdd="true"` task. The change is a test-target-only refactor whose proof is the class runs above.

## Known Stubs

None.

## Full-suite proposal (AGENTS.md)

Not recommended for this plan: 11 test-only files with a one-line change each, no product or Domain code, and the three classes the plan names ran green. The owner decides; record it at the phase checkpoint. A scoped run of the eight migrated Add Drink classes not run here is a cheaper option if wanted.

## Self-Check: PASSED

All 12 modified files exist; commits ac2a49af and 48710adf are ancestors of HEAD; all three summary files exist in build/p13/summaries/.
