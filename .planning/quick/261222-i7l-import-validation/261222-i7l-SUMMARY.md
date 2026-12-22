---
phase: quick-261222-i7l
plan: 01
subsystem: data transfer (JSON backup and DrinkControl import)
tags: [import, validation, crash, tdd]
status: complete
requires: []
provides:
  - ImportValidation (Domain/DataTransfer): the limits both importers check before storing a value
affects: [Domain/DataTransfer]
key-files:
  created:
    - drinkpulse/Domain/DataTransfer/ImportValidation.swift
    - drinkpulseTests/Domain/DataTransfer/ImportInvalidValuesTests.swift
    - drinkpulseTests/Domain/DataTransfer/ImportValidationTests.swift
  modified:
    - drinkpulse/Domain/DataTransfer/DataImporter.swift
    - drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift
    - drinkpulse/Domain/DataTransfer/ExportRecord.swift
    - drinkpulse/Domain/DataTransfer/ProfileRecord.swift
    - drinkpulse/UITestSeed+CSVImport.swift
    - docs/domain.md
    - docs/architecture.md
commits: 3
completed: 2026-12-22
---

# Quick 261222-i7l: import validation — Summary

**Done:** a drink with an unusable date, volume, strength or quantity is not stored and counts as failed in the result alert;
the other rows still import. An invalid template is skipped, and an invalid profile value keeps the current one. Limits:
`docs/domain.md`, "Import limits".

**Red (before the fix):**
- `ImportInvalidValuesTests`, volume `inf` (CSV) and `1e300` (JSON): the test process crashed. Crash report:
  `_assertionFailure` called from `DashboardViewModel.todayCaloriesKcal.getter`. `nan` and `1e300` (CSV) did not run after the crash.
- Second round: 11 failures (strength, quantity, templates, profile). Third round: 4 failures (dates).

**Green:** 110 of 110 (the import test classes and `CSVImportUITests`) on the iPhone 18 Pro simulator, iOS 27.3, no build
warnings. The five changed Domain files have 96.8 % line coverage together.

**Deviation from the plan:** date limits were added after the review. A two-digit year in a CSV is read as year 26, and
Insights then walks every day since; a future drink counted in Today. The reviewer estimated the freeze, it was not measured.

**Review:** one fresh reviewer: no critical finding, one important (dates, fixed), test gaps closed.

**Sources (Xcode MCP DocumentationSearch):** Testing, "Exit testing" (not available on iOS, so the red is a real crash);
Swift, `Double.isFinite` and `Int(exactly:)`.

**Left open:**
- Values stored by an earlier import are not repaired, and `Int(...)` in `DashboardViewModel` and
  `InsightsViewModel+HealthMetrics` still traps on them (calculation code, owner decision).
- Price is not checked: a negative or huge price is stored and distorts the spend total, without a crash.
- Full suite not run; proposed to the owner.

## Self-Check: PASSED
