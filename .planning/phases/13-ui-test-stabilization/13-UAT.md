---
status: testing
phase: 13-ui-test-stabilization
source: [13-VERIFICATION.md]
started: 2026-12-11T05:51:19Z
updated: 2026-12-11T05:51:19Z
---

## Current Test

number: 1
name: Settings standard audit flake (closeout sweep): decide the classification and whether a 3-of-3 isolated series is required
expected: |
  Owner chooses: (a) run SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() 3x in isolation and classify it as timing, or (b) accept the 13-15 evidence and record the open question as the classification
awaiting: user response

## Tests

### 1. Settings standard audit flake (closeout sweep): decide the classification and whether a 3-of-3 isolated series is required
expected: Owner chooses: (a) run SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() 3x in isolation and classify it as timing, or (b) accept the 13-15 evidence and record the open question as the classification
result: [pending]

### 2. History search standard audit flake (closeout sweep r1)
expected: Owner confirms the same handling as the Settings flake (classify, or accept as open with the restart workaround)
result: [pending]

### 3. Settings standard and dark isolation evidence
expected: Owner accepts one isolated post-helper run (13-12 posthelper) plus green class runs as sufficient, or asks for 3 of 3 isolated runs before the gate is trusted
result: [pending]

### 4. Today dark over limit: app-content contrast kept under D11-31 (D13-02)
expected: Owner confirms the known-gap decision, or opens a follow-up todo to localize the element-less contrast on Today over limit
result: [pending]

### 5. Scope of the D11-31 ignore predicate versus D-10
expected: Owner confirms that element-less contrast ignored while the tab bar is shown (Insights D13-03, History list D13-06, Today D13-02, Settings ax5 D13-01) is an accepted scope for the exemptions
result: [pending]

### 6. Test-side fixes as the UIT-02 path
expected: Owner confirms that the two test-side fixes (AddDrinkTypeList empty dataset precondition, Export dismiss waits for the picker bar) count as the 'fixed' path for those deterministic or test-defect rows
result: [pending]

### 7. Settings and History list en_US side effects and the Polish suite (confirmation of the English helper boundary)
expected: Owner accepts that PolishLocaleUITests is the only Polish-locale coverage and that English app-owned labels (Done, OK, Cancel, Continue, Back, Delete, Settings, Today) remain matched by label, per AGENTS.md
result: [pending]

### 8. Unverified judgment-tier prohibitions (13-01 privacy and transparency)
expected: Owner reviews the ledger for personal data. The 13-13 and 13-14 sections quote seeded fixture labels (Bottle, 2.0, std, 500 ml · 5.0% · 12:00 PM); the 13-02 convention replaced those with descriptions
result: [pending]

## Summary

total: 8
passed: 0
issues: 0
pending: 8
skipped: 0
blocked: 0

## Gaps
