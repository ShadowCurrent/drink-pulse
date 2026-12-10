---
phase: 13-ui-test-stabilization
plan: 14
subsystem: testing
status: complete
tags: [xcuitest, accessibility-audit, d-10, d-11, d-12, uit-02]
requires: ["13-13"]
provides:
  - "AccessibilityAuditKey and AuditLaunch in their own files; counted exemptSystemControl findings"
  - "Exemptions D13-01, D13-04 (replaces D0043-4) and D13-05, one audit method each"
  - "D11-31 removed from the History calendar and search audits (D13-06)"
  - "History calendar standard audit green without an exemption for the row texts"
affects: ["13-15"]
key-files:
  created:
    - drinkpulseUITests/Features/Shell/AccessibilityAuditKey.swift
    - drinkpulseUITests/Features/Shell/AuditLaunch.swift
    - drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift
  modified:
    - drinkpulse/Features/History/HistorySearchResultsQueryView.swift
    - drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift
    - drinkpulseUITests/Features/Settings/SettingsAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/Settings/SettingsDynamicTypeUITests.swift
    - drinkpulseUITests/Features/History/EditDrinkAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/History/HistoryAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardOverLimitAccessibilityAuditUITests.swift
metrics:
  completed: 2026-12-10
---

# 13-14 Summary — counted exemptions and narrowed D11-31

All planned audits are green. One regression from 13-13 was found and fixed: the History search no-results title. The
History search AX5 audit still fails rarely (1 of 16 runs, cause not proven).

| Item | Result |
|------|--------|
| Helper split and count attachment | Count found in the exported attachments, also at 0 |
| D13-01 Settings AX5, D13-04 Settings scrolling AX5, D13-05 Edit Drink AX5 | 3/3 each, their classes green once |
| V3 History calendar standard | Green; class HistoryAccessibilityAuditUITests 3 x 7/7 |
| D11-31 (owner, D13-06) | Kept on the History list, Insights and Today over limit; removed from History calendar and search |
| History search AX5 without D11-31 | 3/3 |
| History search standard | Was red on `contrast` `No Results for “zz”` (regression from 13-13); fixed, class 3/3 |

## Title regression, fixed

13-13 set `.font(nil)` on the no-results title at regular sizes, so the title was smaller than the description. The audit
checks the title together with the grey icon and needs more contrast for small text. The title now uses `.title2.bold()`
at every size. Two earlier fixes changed the style or the view at the accessibility threshold, added `dynamicType`
findings and were reverted.

With the fix: standard 12/12, AX5 15/16, HistorySearchUITests 10/10, build without warnings. The AX5 failure and a
different one in the old code are in 13-TRIAGE.md, "V4 regression".

## Deviations

- D13-04 and D13-05 use `exemptSystemControl`, not `exemptElementKeys` as the plan says. `exemptElementKeys` always
  covers both types, which is wider than D13-04, and it does not log each finding.
- D13-05 is a private function in its test class; only that one method uses it.
- `test_historyCalendar_standard_hasNoAuditIssues()` changed (owner, after three experiments). The 13-13 proposal alone
  did not work, because one row does not make the screen scroll. The test now logs 8 beers first. It no longer audits
  `dynamicType` on the calendar itself, where all 32 findings were exempted.
- The History search class series is named `-titlefix-`, not `-narrow-`; r10 to r12 are the counted runs.
- Product code changed in one file, `HistorySearchResultsQueryView.swift`. The owner asked for the title fix.
- The V3 3/3 comes from three class runs, not from isolated method runs.
- The known-failure check for the Task 1 class run used the four keys of 13-13, not the older keys in the ledger row.

## Not verified

- Insights and Today over limit: only a comment changed, so these classes were built but not run.
- The gated `AccessibilityAuditUITests` was not run. It does not have the D13-01 opt-in, so its Settings AX5 case
  probably fails.
- Unit tests and coverage: the only production change is one font in a SwiftUI view.

## Apple sources (Xcode MCP `DocumentationSearch`)

- `XCUIAccessibilityAuditIssue` (`auditType`, `element`, `detailedDescription`); `XCUIAccessibilityAuditType`.
- `XCTAttachment.lifetime`: `keepAlways` keeps an attachment when the test passes. `XCTIssueReference.Severity`: an
  issue with error severity fails the test.
- `View.font(_:)`: the page does not say what `nil` does; the effect was seen in the simulator.
- HIG Typography, iOS text sizes: at Large, Title 2 is 22 pt and Headline is 17 pt.

The test target builds for iOS 27.0 without availability checks.

## Full suite

Not started. Proposed to the owner; decision pending.

Owner decision (2026-12-10, at the 13-15 checkpoint): one full suite for the whole phase, run by the owner in a new
session after 13-15. The result is recorded in 13-15-SUMMARY.md.
