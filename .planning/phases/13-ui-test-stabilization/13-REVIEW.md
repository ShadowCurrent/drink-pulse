---
phase: 13-ui-test-stabilization
reviewed: 2026-12-11T18:30:00Z
depth: quick
files_reviewed: 5
files_reviewed_list:
  - .claude/context/open-questions.md
  - docs/DEVLOG.md
  - drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift
  - drinkpulseUITests/Features/Settings/SettingsAccessibilityAuditUITests.swift
  - drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
status: issues_found
---

# Phase 13: Code Review Report (incremental)

**Reviewed:** 2026-12-11
**Depth:** quick
**Files Reviewed:** 5
**Status:** issues_found (info only)

## Summary

Incremental review of the diff `ebb02cce..HEAD` (commit 08fc201b: narrowed exemptions D13-07 and D13-08). This report replaces the earlier full-phase report, which stays in git history at `ebb02cce`.

The new exemptions are narrow and fail-safe. Each requires `auditType == .dynamicType` and an exact element-key match. Every other finding still fails. The audit helper (`AccessibilityAuditSupport.assertNoAuditIssues`) records each exempted finding as a warning and attaches the count, also when it is zero. Checks against project rules:

- Locale: matched keys are app-owned English strings (`settings.abvPrecision` = "Strength Step"; `history.search.noResults.title %@` and `.description` in `Localizable.xcstrings`). The History empty state is the app-owned `emptyState` copy, not the system `ContentUnavailableView.search`, so the Polish simulator locale does not change the keys. The key helper uses `identifier`, then `label`.
- Scope: D13-08 touches only the standard History search method. The AX5 method has no exemption. D13-07 touches only the Settings standard and dark methods. The AX5 Settings audit (`SettingsDynamicTypeUITests`, `.dynamicType` with no exemption) still covers Strength Step.
- Composition in the History test (`systemControls($0) ?? Self.noResultsDynamicTypeFlake($0)`) keeps system-control rules first and adds the flake rule as a fallback. No rule widened.
- File size: all three Swift files are far under 300 lines (71, 75, 28).
- Docs: the two `.md` changes are append-only, in English, and match 13-UAT.md and 13-TRIAGE.md (D13-07: 2 of 3 isolated runs green; D13-08: closeout sweep r1). No contradiction found.
- Quick-depth pattern scan (secrets, dangerous calls, debug artifacts, empty catch): nothing found in the diff.

No bugs or security issues found.

## Info

### IN-01: Exemption matching not proven by any run after the change

**File:** `drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift:22-27`, `drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift:44-53`
**Issue:** After the change both classes ran green (3/3 and 2/2), but the flake did not occur in those runs. No run shows a `dynamicType` finding reaching the exemption and being matched on the literal key (`"Strength Step"`, `"No Results for “zz”"`). The keys come from the triage record, so they are likely correct. If a key format differs (for example a label that carries a value suffix), the flake comes back as a red failure, not as a warning.
**Fix:** On the next occurrence, check the warning "Exempted system-control audit issue (D13-0x ...)" and the "Exempted system-control audit reports: N" attachment in the xcresult. Record the result in 13-TRIAGE.md or open-questions. The change is fail-safe, so there is no need to block.

### IN-02: Query text and curly quotes duplicated in the D13-08 key set

**File:** `drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift:48`
**Issue:** The key `"No Results for “zz”"` repeats the copy from `Localizable.xcstrings` and the query typed in `launchWithActiveSearch` (`"zz"`). A change to either one makes the exemption stop matching with no signal. This fails safe, as in IN-01. It is a maintenance coupling only.
**Fix:** Optional: put the query in a `private static let query = "zz"` shared by `typeText` and the key, and build the key from it. Both the exemption and its comment should be removed when the root cause in open-questions is found.

---

_Reviewed: 2026-12-11_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: quick_
