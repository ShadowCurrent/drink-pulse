---
phase: 13-ui-test-stabilization
plan: 03
subsystem: ui-tests
status: complete
tags: [xcuitest, locale, launch-arguments, calendar, uit-03]
requires: ["13-02"]
provides:
  - "XCUIApplication.dpMake(locale:) and dpSetLocale(_:) (English US launch helper, replace semantics)"
  - "UITestLocale (english, polish)"
  - "UITestCalendar.app (gregorian, en_US locale) for runner-side week math"
  - "13-TRIAGE.md section 'Helper migration regression (D-13)'"
affects: ["13-04", "13-05", "13-06", "13-07", "13-08", "13-09"]
tech-stack:
  added: []
  patterns:
    - "Every UI test builds its app through XCUIApplication.dpMake(); a test that needs another locale calls dpSetLocale (replace, never a second pair)"
    - "Runner-side week and month math uses UITestCalendar.app, never Calendar.current"
key-files:
  created:
    - drinkpulseUITests/Features/Shell/UITestLaunch.swift
    - drinkpulseUITests/Features/Shell/UITestLaunchTests.swift
    - drinkpulseUITests/Features/Shell/UITestCalendar.swift
  modified:
    - drinkpulseUITests/Features/Onboarding/OnboardingLocaleDefaultUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsChartAccessibilityUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsDrinkFreeDaysUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsStreakUITests.swift
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
decisions:
  - "UITestLaunchTests uses XCTest, not Swift Testing: Xcode builds UI test targets with -module-alias Testing=_Testing_Unavailable, and Apple's XCTest overview says to continue using XCTest for UI tests"
  - "dpSetLocale removes every -AppleLanguages/-AppleLocale key and its value before appending the new pair; the helper adds no appearance argument"
  - "UITestCalendar.app sets only locale (en_US) on a gregorian calendar; firstWeekday follows the locale (1 for en_US, 2 for pl_DE, checked with RunCodeSnippet)"
metrics:
  duration: "8 min"
  completed: 2026-12-08
actuals:
  tokens: 3300
  tasks: 3
  commits: 4
plan_head_before: 76c2249b9805a2a710f2d01d10cc4e50aaa8091e
plan_head_after: dc66a48baabf8ef0c6aae860124e403b267a1693
---

# Phase 13 Plan 03: English launch helper and runner calendar Summary

The shared `XCUIApplication.dpMake()` helper now pins UI test launches to `(en)` / `en_US`, with a `dpSetLocale` override that replaces the pair. A real launch proves it: `OnboardingLocaleDefaultUITests` shows en_US gives "US fl oz" and a de_DE override gives "Millilitres". The four week-math Insights tests run through the helper and compute weeks with `UITestCalendar.app`. All five class runs are green on iPhone 18 Pro.

## Tasks

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 (RED) | Failing tests for the locale helper | 2f905f10 | UITestLaunchTests.swift, UITestLaunch.swift (no-op skeleton) |
| 1 (GREEN) | Helper with replace semantics; onboarding test migrated | 3669d4b0 | UITestLaunch.swift, OnboardingLocaleDefaultUITests.swift |
| 2 | Runner calendar; four Insights tests on the helper | cb24bf90 | UITestCalendar.swift, 4 Insights files |
| 3 | Insights regression runs and the ledger section | dc66a48b | 13-TRIAGE.md |

## Apple sources consulted (Xcode MCP DocumentationSearch, 2026-12-08)

- `XCUIAutomation/XCUIApplication/launchArguments`: arguments changed before launch take effect on the next launch.
- `XCUIAutomation/XCUIApplication/activate()`: `activate()` re-supplies the arguments of the original `launch()`.
- `XCUIAutomation/XCUIApplication`: the class is `@MainActor`, so the helper functions are `@MainActor`.
- `XCTest` (framework overview tip): "A test target can contain tests using both Swift Testing and XCTest ... Continue to use XCTest for user interface tests".
- `Testing/MigratingFromXCTest` ("Convert test methods"): `@MainActor` test functions are supported.
- `Foundation/Calendar/firstWeekday`: the default "varies by calendar and locale"; for gregorian, `1` is Sunday.
- RESEARCH A1 still applies: no Apple page documents which value wins when `-AppleLocale` is repeated, so the helper replaces the pair.

## TDD Gate Compliance

- **RED** (2f905f10): the plan's `UITestLaunchTests` suite ran against a skeleton `UITestLaunch.swift` whose `dpSetLocale` did nothing. All 3 target tests failed on the planned assertions: count `0` instead of `1`, and value `nil` instead of `(en)`, `en_US`, `(pl)`, `pl_PL` or `de_DE`. Evidence: `build/p13/summaries/evidence/13-03-UITestLaunchTests-red.json` (result Failed, iPhone 18 Pro). Semantic assessment: the run failed on the intended behavior, not on build, discovery or fixture errors. The `tdd-red-evidence` classifier was not run. It supports TAP, JUnit, swift-testing console, unittest and go output, and none of those formats exists here. The plan defines the xcresult summary in `evidence/` as the RED record.
- **GREEN** (3669d4b0): `13-03-UITestLaunchTests-class-r1.json` shows 3/3 passed.
- **REFACTOR**: none needed.

## XCTest fallback evidence (plan Task 1 step 2)

- The first build of the Swift Testing version (`import Testing`, `@Suite`, `@Test`, `#expect`) failed with `Unable to resolve module dependency: '_Testing_Unavailable'`. The saved build log is `build/p13/summaries/evidence/13-03-UITestLaunchTests-swifttesting-build-fail.txt`, line 927; the compiler line before it shows `-module-alias Testing\=_Testing_Unavailable`.
- `GetTargetBuildSettings drinkpulseUITests`: `OTHER_SWIFT_FLAGS = $(inherited) $(TESTING_FRAMEWORK_MODULE_ALIAS_FLAGS)` evaluates to `-module-alias Testing=_Testing_Unavailable`. Xcode turns Swift Testing off in UI test targets on purpose. That matches the XCTest overview tip above.
- No test run happened, because the code did not compile. So the evidence is the build log, not a run summary. Removing the alias would mean changing a build setting against Apple's guidance, so the suite was rewritten as `@MainActor final class UITestLaunchTests: XCTestCase` with the same three behaviors (`test_` names). `grep -c "@Test"` is 0 by design.

## Week-math reasoning (Task 2)

- The app runs under `en_US`, where weeks start on Sunday. The runner keeps the simulator's `pl_DE` locale, where weeks start on Monday. `RunCodeSnippet` confirmed this: a gregorian calendar with `en_US` has `firstWeekday` 1, and with `pl_DE` it has 2.
- `UITestCalendar.app` keeps the default time zone, which matches the simulator.
- The two History uses of `Calendar.current` (`component(.day, from: .now)`) are unchanged. A day-of-month number does not depend on `firstWeekday` or on the locale.

## Run evidence (all iPhone 18 Pro, counted in build/p13/summaries/)

| Class | Result | File |
|-------|--------|------|
| UITestLaunchTests | 3 passed | 13-03-UITestLaunchTests-class-r1.json |
| OnboardingLocaleDefaultUITests | 2 passed | 13-03-OnboardingLocaleDefaultUITests-class-r1.json |
| InsightsAccessibilityAuditUITests | 4 passed | 13-03-InsightsAccessibilityAuditUITests-class-r1.json |
| InsightsChartAccessibilityUITests | 3 passed | 13-03-InsightsChartAccessibilityUITests-class-r1.json |
| InsightsStreakUITests | 1 passed | 13-03-InsightsStreakUITests-class-r1.json |
| InsightsDrinkFreeDaysUITests | 1 passed | 13-03-InsightsDrinkFreeDaysUITests-class-r1.json |

The build for testing succeeded through MCP `BuildProject`. `GetBuildLog` at severity warning returned 0 entries after Task 1 and again after Task 2. The AGENTS.md file-size check found no file over 300 lines.

## Deviations from Plan

1. **[Rule 3 - Blocking] Swift Testing is unavailable in the UI test target.** The plan's documented XCTest fallback was taken, with the evidence above. Commits: 2f905f10, 3669d4b0.
2. **[Rule 3 - Blocking] The MCP result bundle was incomplete once.** For `InsightsChartAccessibilityUITests`, `RunSomeTests` returned no `xcresultBundlePath`, and the ActionArtifacts copy had no `Info.plist`. The summary was read from the same run's bundle in DerivedData `Logs/Test/Test-drinkpulse-2026.12.08_09-42-45-+0100.xcresult`; the timestamp matches the run's console log. That bundle's class name and count of 3 match the MCP result. No code change was needed.

3. **Requirements not marked complete.** `requirements.mark-complete UIT-03 UIT-01` was run and then reverted, because later plans still carry both requirements: UIT-03 runs through 13-04 to 13-10 and 13-15, and UIT-01 through 13-11 and 13-15. This plan advances them but does not finish either one, so REQUIREMENTS.md stays Pending.

No en_US side effects were found in the Insights classes, so no test assertion changed. No baseline row needed the "same failure post-helper" marker.

## Known Stubs

None.

## Full-suite proposal (AGENTS.md)

The full suite is not recommended for this plan. The change touches only test-target files: 3 new files, 5 one- or two-line migrations, and no product or Domain code. Every affected class ran green in a scoped run. The owner decides; record the decision at the phase checkpoint.

## Self-Check: PASSED

All 3 created files, all 6 modified files and all 4 task commits (2f905f10, 3669d4b0, cb24bf90, dc66a48b) were checked on disk and in the branch history after this file was written.
