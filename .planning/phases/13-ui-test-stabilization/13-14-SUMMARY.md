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

All planned audits are green. One regression from 13-13 was found and is **still red**:
`HistorySearchAccessibilityAuditUITests/test_historySearch_active_standard_hasNoAuditIssues()`.

| Item | Result |
|------|--------|
| Helper split and count attachment | Count found in the exported attachments, also at 0 |
| D13-01 Settings AX5, D13-04 Settings scrolling AX5, D13-05 Edit Drink AX5 | 3/3 each, their classes green once |
| V3 History calendar standard | Green; class HistoryAccessibilityAuditUITests 3 x 7/7 |
| D11-31 (owner, D13-06) | Kept on the History list, Insights and Today over limit; removed from History calendar and search |
| History search AX5 without D11-31 | 3/3 |
| History search standard | **Red**, `contrast` on `No Results for “zz”` (regression from 13-13) |

## Open regression

13-13 set `.font(nil)` on the no-results title at regular sizes. The title lost its system style and is smaller than
the description. Two fixes cleared the contrast finding but added `dynamicType` findings in both variants. Both were
reverted under the limit agreed with the owner, so product code is unchanged. Details: 13-TRIAGE.md, "V4 regression".

## Deviations

- D13-04 and D13-05 use `exemptSystemControl`, not `exemptElementKeys` as the plan says. `exemptElementKeys` always
  covers both types, which is wider than D13-04, and it does not log each finding.
- D13-05 is a private function in its test class; only that one method uses it.
- `test_historyCalendar_standard_hasNoAuditIssues()` changed (owner, after three experiments). The 13-13 proposal alone
  did not work, because one row does not make the screen scroll. The test now logs 8 beers first. It no longer audits
  `dynamicType` on the calendar itself, where all 32 findings were exempted.
- The History search class has no `-narrow-` series, because its standard method is red. The AX5 method has its own 3/3.
- The V3 3/3 comes from three class runs, not from isolated method runs.
- The known-failure check for the Task 1 class run used the four keys of 13-13, not the older keys in the ledger row.

## Not verified

- Insights and Today over limit: only a comment changed, so these classes were built but not run.
- The gated `AccessibilityAuditUITests` was not run. It does not have the D13-01 opt-in, so its Settings AX5 case
  probably fails.
- Unit tests and coverage: no production code changed.

## Apple sources (Xcode MCP `DocumentationSearch`)

- `XCUIAccessibilityAuditIssue` (`auditType`, `element`, `detailedDescription`); `XCUIAccessibilityAuditType`.
- `XCTAttachment.lifetime`: `keepAlways` keeps an attachment when the test passes. `XCTIssueReference.Severity`: an
  issue with error severity fails the test.
- `View.font(_:)`: the page does not say what `nil` does; the effect was seen in the simulator.

The test target builds for iOS 27.0 without availability checks.

## Full suite

Not started. Proposed to the owner; decision pending.
