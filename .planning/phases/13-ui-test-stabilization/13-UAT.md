---
status: complete
phase: 13-ui-test-stabilization
source: [13-VERIFICATION.md]
started: 2026-12-11T05:51:19Z
updated: 2026-12-11T10:57:33.344Z
---

## Current Test

[testing complete]

## Tests

### 1. Settings standard audit flake (closeout sweep): decide the classification and whether a 3-of-3 isolated series is required
expected: Owner chooses: (a) run SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() 3x in isolation and classify it as timing, or (b) accept the 13-15 evidence and record the open question as the classification
result: skipped
reason: "Deferred follow-up: 'pozniej'. Option (a) executed 2026-12-11: 3 isolated runs of SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() on iPhone 18 Pro (iOS 27.2): pass, fail, pass. Failure: dynamicType element=Strength Step. The flake reproduces in isolation, so it is not order-dependent; timing is not proven."

### 2. History search standard audit flake (closeout sweep r1)
expected: Owner confirms the same handling as the Settings flake (classify, or accept as open with the restart workaround)
result: skipped
reason: "Deferred follow-up: \'później\'. Same handling as the Settings flake (test 1); 13-15 r1 failed on dynamicType for the no-results texts, r2 passed after a simulator restart."

### 3. Settings standard and dark isolation evidence
expected: Owner accepts one isolated post-helper run (13-12 posthelper) plus green class runs as sufficient, or asks for 3 of 3 isolated runs before the gate is trusted
result: skipped
reason: "Deferred follow-up: 'później'. Only one isolated post-helper run exists; Settings standard went 2/3 isolated on 2026-12-11. Ledger row still reads 'deterministic defect (product)' while V2 says 'locale-dependent'."

### 4. Today dark over limit: app-content contrast kept under D11-31 (D13-02)
expected: Owner confirms the known-gap decision, or opens a follow-up todo to localize the element-less contrast on Today over limit
result: skipped
reason: "Deferred follow-up: 'później'. D13-02 known gap (app-content element-less contrast on Today dark over limit, persists with the tab bar hidden) not re-confirmed in this session."

### 5. Scope of the D11-31 ignore predicate versus D-10
expected: Owner confirms that element-less contrast ignored while the tab bar is shown (Insights D13-03, History list D13-06, Today D13-02, Settings ax5 D13-01) is an accepted scope for the exemptions
result: pass

### 6. Test-side fixes as the UIT-02 path
expected: Owner confirms that the two test-side fixes (AddDrinkTypeList empty dataset precondition, Export dismiss waits for the picker bar) count as the 'fixed' path for those deterministic or test-defect rows
result: skipped
reason: "Deferred follow-up: 'później'. Test-side fixes (AddDrinkTypeList empty dataset precondition, Export dismiss waits for the picker bar) not yet accepted as the UIT-02 fixed path."

### 7. Settings and History list en_US side effects and the Polish suite (confirmation of the English helper boundary)
expected: Owner accepts that PolishLocaleUITests is the only Polish-locale coverage and that English app-owned labels (Done, OK, Cancel, Continue, Back, Delete, Settings, Today) remain matched by label, per AGENTS.md
result: pass

### 8. Unverified judgment-tier prohibitions (13-01 privacy and transparency)
expected: Owner reviews the ledger for personal data. The 13-13 and 13-14 sections quote seeded fixture labels (Bottle, 2.0, std, 500 ml · 5.0% · 12:00 PM); the 13-02 convention replaced those with descriptions
result: pass

## Summary

total: 8
passed: 3
issues: 0
pending: 0
skipped: 5
blocked: 0

## Gaps

## Deferred Follow-Ups

- test: 1
  idea: "pozniej: classify the Settings standard dynamicType flake on Strength Step (isolated 2/3 pass on 2026-12-11; timing vs. intermittent product clipping not proven)"
  deferred_at: 2026-12-11
- test: 2
  idea: "później: classify the History search standard dynamicType flake on the no-results texts (13-15 r1 fail, r2 pass after simulator restart)"
  deferred_at: 2026-12-11
- test: 3
  idea: "później: 3-of-3 isolated evidence for Settings standard and dark audits, and reclassify the 13-TRIAGE.md row (deterministic defect vs. V2 locale-dependent)"
  deferred_at: 2026-12-11
- test: 4
  idea: "później: re-decide D13-02 (keep D11-31 on Today dark over limit) or localize and fix the element-less contrast in the product"
  deferred_at: 2026-12-11
- test: 6
  idea: "później: decide whether the two test-side fixes count as the UIT-02 fixed path"
  deferred_at: 2026-12-11
