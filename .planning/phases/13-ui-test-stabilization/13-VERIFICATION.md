---
phase: 13-ui-test-stabilization
verified: 2026-12-11T05:50:00Z
status: human_needed
score: 2/4 success criteria verified; 2 uncertain pending owner decision
behavior_unverified: 0
overrides_applied: 0
covered_files: [".planning/phases/13-ui-test-stabilization/13-01-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-01-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-02-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-02-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-03-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-03-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-04-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-04-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-05-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-05-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-06-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-06-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-07-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-07-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-08-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-08-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-09-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-09-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-10-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-10-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-11-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-11-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-12-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-12-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-13-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-13-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-14-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-14-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-15-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-15-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-TRIAGE.md", ".planning/phases/13-ui-test-stabilization/13-runs-gate.sh", "drinkpulse/Features/AddDrink/Components/DrinkServingSection.swift", "drinkpulse/Features/AddDrink/Components/ServingOptionList.swift", "drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift", "drinkpulse/Features/History/EditEventView.swift", "drinkpulse/Features/History/HistorySearchResultsQueryView.swift", "drinkpulse/UITestSeed.swift", "drinkpulseUITests/Features/AddDrink/AddDrinkTypeListUITests.swift", "drinkpulseUITests/Features/History/EditDrinkAccessibilityAuditUITests.swift", "drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift", "drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift", "drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift", "drinkpulseUITests/Features/Shell/UITestLaunch.swift", "drinkpulseUITests/Features/Shell/UITestLaunchTests.swift"]
covered_digest: "v4:sha256:b7b5b141de15f7f06f6fb43b9ddaafa5a9de1d4375608f34cf30f452b45ee561"
gaps: []
deferred: []
advisory: []
coincidental_reliance_items: []
behavior_unverified_items: []
human_verification:
  - test: "Settings standard audit flake (closeout sweep): decide the classification and whether a 3-of-3 isolated series is required"
    expected: "Owner chooses: (a) run SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() 3x in isolation and classify it as timing, or (b) accept the 13-15 evidence and record the open question as the classification"
    why_human: "13-15 closeout: class run r1 and r2 failed on dynamicType at Strength Step, r3 lost the runner, r4 passed. Cause not proven (open-questions). UIT-01 requires every failing or flaky L3 test to be classified; no isolated series exists for this flake"
  - test: "History search standard audit flake (closeout sweep r1)"
    expected: "Owner confirms the same handling as the Settings flake (classify, or accept as open with the restart workaround)"
    why_human: "13-15 red sweep r1 failed on dynamicType for the no-results texts; r2 passed after a simulator restart. Not classified in the ledger, only in open-questions"
  - test: "Settings standard and dark isolation evidence"
    expected: "Owner accepts one isolated post-helper run (13-12 posthelper) plus green class runs as sufficient, or asks for 3 of 3 isolated runs before the gate is trusted"
    why_human: "13-02 showed 3 of 3 red on these methods at baseline. Post-helper the methods went green in a single isolated run (13-12) and in class runs (13-14 r1, 13-15 r4). Legend threshold for a deterministic fix is 3 of 3, and the ledger row still says 'deterministic defect (product)' while the V2 decision says 'locale-dependent'. The ledger row needs a reclassification either way"
  - test: "Today dark over limit: app-content contrast kept under D11-31 (D13-02)"
    expected: "Owner confirms the known-gap decision, or opens a follow-up todo to localize the element-less contrast on Today over limit"
    why_human: "13-12 experiments showed the element-less contrast persists with the tab bar hidden, so it is app content, not a tab-bar artifact. Roadmap SC3 says audit defects are fixed in the product, not muted. The owner kept the ignore flag on 2026-12-10"
  - test: "Scope of the D11-31 ignore predicate versus D-10"
    expected: "Owner confirms that element-less contrast ignored while the tab bar is shown (Insights D13-03, History list D13-06, Today D13-02, Settings ax5 D13-01) is an accepted scope for the exemptions"
    why_human: "CONTEXT D-10 says exemptions are scoped to one auditType plus one element key. The D11-31 predicate matches every element-less contrast issue while the tab bar is on screen. Owner decisions are recorded in STATE.md; the scope question is not"
  - test: "Test-side fixes as the UIT-02 path"
    expected: "Owner confirms that the two test-side fixes (AddDrinkTypeList empty dataset precondition, Export dismiss waits for the picker bar) count as the 'fixed' path for those deterministic or test-defect rows"
    why_human: "UIT-02 names two paths: product fix, or narrowed exemption with owner approval. These two rows were fixed in the test, not the product and not an exemption. Both keep their assertions and pass 5 of 5 isolated, so this is interpretive"
  - test: "Settings and History list en_US side effects and the Polish suite (confirmation of the English helper boundary)"
    expected: "Owner accepts that PolishLocaleUITests is the only Polish-locale coverage and that English app-owned labels (Done, OK, Cancel, Continue, Back, Delete, Settings, Today) remain matched by label, per AGENTS.md"
    why_human: "UIT-03 forbids localized-label matching of system UI. The remaining label matches are app-owned English strings and are compliant under AGENTS.md. Confirmation is requested because the UIT-03 audit classifies them by source, not by a fixed rule"
  - test: "Unverified judgment-tier prohibitions (13-01 privacy and transparency)"
    expected: "Owner reviews the ledger for personal data. The 13-13 and 13-14 sections quote seeded fixture labels (Bottle, 2.0, std, 500 ml · 5.0% · 12:00 PM); the 13-02 convention replaced those with descriptions"
    why_human: "Judgment-tier prohibition: the fixture values are seeded test data, not user data, so no PII leaked. The convention drifted and the reviewer should confirm that"
---

# Phase 13: UI-test stabilization Verification Report

**Phase Goal:** The UI-test gate is trustworthy before the recovery screens get their own UI tests: every L3 failing or flaky test is classified, deterministic defects are fixed in the product or exempted narrowly with owner approval, and no test depends on the simulator's Polish system locale.
**Verified:** 2026-12-11
**Status:** human_needed
**Re-verification:** No (initial verification)

Verifier did not run builds or tests (project rule: agents never start a full-suite run). Evidence is the owner's full-suite run of 2026-12-10/11 recorded in 13-15-SUMMARY.md (commit 611520f6: 1557 passed, 0 failed, 16 skipped, iPhone 18 Pro, iOS 27.2), the ledger 13-TRIAGE.md, STATE.md decisions, and direct inspection of the code. Result-bundle summaries live in `build/p13/` (git-ignored, local); the verifier confirmed they exist (201 files, including `evidence/13-15-fullsuite.json`) but did not re-parse them.

## Goal Achievement

### Success criteria (ROADMAP Phase 13) as truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Each L3-listed UI test run 3 times in isolation; classification recorded | VERIFIED (warning W1) | 13-TRIAGE.md Inventory (10 audit classes, one run each, 2026-12-08) and Triage table cover every L3 item from `.planning/AUDIT-BACKLOG-2026-11-30.md` L3: HistoryInteraction x2 + DL-T07, Export dismiss, History calendar, Today dark, Settings x3, AddDrinkTypeList, EditDrink dark and ax5. Rows carry three run results, class, root cause and xcresult ref. Also covered: HistoryUnitDisplay, DL-T01 (removed 2370b520, verified absent in code), DL-T02..T07 (mapped in 11-DEBT-LEDGER), D1 SheetDismiss x2. Warning W1: closeout sweep flakes (see W1) were not classified |
| 2 | Every listed test passes in isolation, or has a narrowed exemption owner-approved; no blanket skip | UNCERTAIN (human items H2, H3, H4, H5) | Exemptions D13-01 (Settings ax5 D11-31 on `none#type=nil`), D13-04 (Settings AX5 textClipped, page 2 only), D13-05 (EditDrink ax5 Volume dynamicType/textClipped) exist in code with doc comments and each has an owner decision line in 13-TRIAGE.md and STATE.md. Standard and dark Settings audits show one isolated post-helper run each (13-12) plus class passes, below the 3-of-3 threshold. No blanket skip: `git diff ca0b1830 -- drinkpulseUITests` adds 0 `XCTSkip` lines; shared scheme has 0 `SkippedTests` nodes; the only remaining XCTSkip sites are 5 environment-conditional ones (VoiceOver, Reduce Motion, D11-26 gated audit) recorded in 13-TRIAGE.md. D1 guard removed (grep `DP_RUN_FLASH_HARNESS` = 0 hits), both D1 methods 5/5 isolated |
| 3 | Audit defects classified deterministic are fixed in the product UI, not muted in the test | VERIFIED (warning W3) | Product code present: `EditEventView.swift:138` `.id(category)` (HistoryInteraction type-change crash, branch c); `ServingOptionRow.swift` / `ServingOptionList.swift` (Edit Drink and Add Drink serving rows at AX sizes, V1 variant-b); `HistorySearchResultsQueryView.swift:105` `.font(.title2.bold())` (V4 ax5 contrast); History calendar header `AnyLayout` and `std` caption per 13-13 decision. Residual exemptions D13-05 (V1) and D13-04 (V7) are owner-approved. Warning W3: V5 app-content contrast kept under D11-31 (H4) |
| 4 | No UI test matches system UI by a localized label; all by identifier or position | VERIFIED | Greps on `drinkpulseUITests`: bare `XCUIApplication(` outside `UITestLaunch.swift` = 0; `dpMake(` = 85 call sites; `-AppleLocale en_US`/`-AppleLanguages (en)` pair in `UITestLaunch.swift`; `dpSetLocale` replaces pairs. Remaining label queries (`Done`, `OK`, `Cancel`, `Continue`, `Back`, `Delete`, `Settings`, `Today`) all target app-owned `String(localized:)` English strings (per 13-10 UIT-03 audit table). No Polish literals outside `PolishLocaleUITests`. Out-of-process system UI (DOCPicker, document bar) matched by identifier, Save by position. Info I1 on VoiceOver utterance check |

**Score:** 2/4 truths verified (T1 with warning, T3 with warning); 2 uncertain pending owner decision (T2 and the W1 part of T1 are pending human decisions; T4 verified).

Note on counting: T1 is counted as verified because the three-run classification exists for every listed test. W1 is a new flake observed after classification and stays open.

### Requirements coverage

| Requirement | Source plans | Description | Status | Evidence |
|-------------|--------------|-------------|--------|----------|
| UIT-01 | 13-01, 13-02, 13-03, 13-11, 13-15 | Every L3 failing or flaky test run 3x in isolation and classified | SATISFIED with warning W1 | 13-TRIAGE.md Legend, Inventory, Triage; boundary rule applied per row; `not reproduced` rows kept with evidence; DL-T mapping complete |
| UIT-02 | 13-11, 13-12, 13-13, 13-14, 13-15 | Deterministic failures fixed in product or narrowed owner-approved exemption; listed tests pass in isolation | NEEDS HUMAN (H2, H3, H4, H5) | Product fixes present; exemptions D13-01/04/05 owner-approved; D11-31 kept on Today/Insights/History list with owner decisions; isolation evidence thin for Settings standard and dark |
| UIT-03 | 13-03, 13-04, 13-05, 13-06, 13-07, 13-08, 13-09, 13-10, 13-15 | UI tests match system UI by identifier or position, never by localized label | SATISFIED | 85 `dpMake` sites, 0 bare launches; 13-10 UIT-03 audit tables; Polish suite PolishLocaleUITests 5/5 (13-15) |

All three requirement IDs (UIT-01, UIT-02, UIT-03) appear in plan frontmatter and are accounted for. No orphaned requirements: REQUIREMENTS.md maps only UIT-01..03 to Phase 13.

### Required artifacts (spot-checked)

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `.planning/phases/13-ui-test-stabilization/13-TRIAGE.md` | D-05 ledger with Baseline, Legend, Inventory, Triage, decisions | VERIFIED | 735 lines; all sections present; no `build/` content embedded |
| `drinkpulseUITests/Features/Shell/UITestLaunch.swift` | `dpMake(locale:)`, `dpSetLocale(_:)` | VERIFIED | Both present; English default pair; no `-dp_color_scheme` |
| `drinkpulseUITests/Features/Shell/UITestLaunchTests.swift` | Behavior tests of the locale argument pair | VERIFIED (deviation accepted) | XCTest, not Swift Testing. Swift Testing build failed with `_Testing_Unavailable` module alias; fallback evidence in 13-03-SUMMARY (build log saved). Plan allowed this fallback |
| `drinkpulseUITests/Features/Shell/UITestCalendar.swift` | en_US gregorian calendar for week math | VERIFIED | Referenced by Insights tests |
| `drinkpulse/Features/History/EditEventView.swift` | `.id(category)` on DrinkServingSection | VERIFIED | Line 138 |
| `drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift`, `ServingOptionList.swift` | AX-size rows for serving picker (V1) | VERIFIED | Present; 13-REVIEW WR-01 notes a blank-value edge (advisory) |
| `drinkpulse/Features/History/HistorySearchResultsQueryView.swift` | `.title2.bold()` title (V4 fix) | VERIFIED | Line 105 |
| `drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift` | D13-04 narrowed exemption | VERIFIED | One auditType plus element nil, page-scoped by the calling test |
| `drinkpulseUITests/Features/History/EditDrinkAccessibilityAuditUITests.swift` | D13-05 on AX5 only | VERIFIED | `servingRowSwap` scoped to `Volume`, dynamicType and textClipped only |
| `drinkpulseUITests/Features/Dashboard/DashboardOverLimitAccessibilityAuditUITests.swift` | D11-31 kept (D13-02) | VERIFIED | Known-gap comment present |
| `.planning/phases/13-ui-test-stabilization/13-runs-gate.sh` | Run-threshold gate | VERIFIED (presence) | Not executed by verifier |

### Key link verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| TRIAGE rows | test files | row ids `Class/method()` | WIRED | Ids match test names (checked EditDrink, Settings, AddDrinkTypeList, Export) |
| Launch sites (85) | `UITestLaunch.swift` | `XCUIApplication.dpMake()` | WIRED | 0 bare `XCUIApplication(` outside helper |
| D13-xx exemptions | STATE.md Decisions | D13-01..D13-06 lines | WIRED | All six IDs present in STATE.md with owner and date |
| SheetDismiss D1 methods | scheme | no `SkippedTests` node | WIRED | 0 nodes in shared scheme |

### Data-flow / behavior

Not applicable: test-infrastructure phase. Behavioral spot-checks skipped (verifier must not run tests; full-suite evidence is the owner's 13-15 run). Probe execution: none declared for this phase.

### Anti-patterns

| File | Pattern | Severity | Impact |
|------|---------|----------|--------|
| `drinkpulseUITests/Features/AddDrink/AddDrinkFlowUITests.swift:157`, `drinkpulseUITests/Features/Onboarding/OnboardingHealthStepUITests.swift:46` | Leftover `print` debug output | Info (13-REVIEW IN-05) | Test code only; AGENTS.md forbids `print` in production code. Not a debt marker |
| `drinkpulseUITests/*` (16 files) | Fixed `usleep`/`Thread.sleep` | Info (13-REVIEW IN-05) | Timing waits are the flake class this phase targets; several remain. Not a gap for the phase goal; a follow-up |
| `drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift` | Blank value when selection not in options | Warning (13-REVIEW WR-01, advisory) | Product code added in this phase; review says edge case only |
| `drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift` | Exemption has no count bound | Warning (13-REVIEW WR-02, advisory) | Owner has not decided; see H3/D-10 scope item |
| Debt markers (`TBD`, `FIXME`, `XXX`) | in phase-modified files | none | Grep found 0 debt markers (`XXX` hits are `XXXL` font size names) |
| File size | any Swift file over 300 lines | none | `find ... | awk '$1 > 300'` returns only the total line |

### Human verification required

Each item is listed in the frontmatter `human_verification` block with the full detail. Summary:

1. **H1 / W1 Settings standard flake (closeout).** Class r1 and r2 red on `dynamicType` at `Strength Step`; r4 green after a simulator restart. No 3-of-3 isolated series; cause unproven. Decide: classify it (timing, after an isolated series) or accept the open question.
2. **H1b History search standard flake (closeout r1).** Same handling.
3. **H2 Settings standard and dark isolation.** One isolated post-helper run each plus class passes. Accept, or require 3 of 3. Also reclassify the ledger row (it says "deterministic defect (product)" but the V2 decision is locale-dependent and no product change was made).
4. **H3 Scope of D11-31 versus D-10.** Element-less contrast ignored while the tab bar is shown is broader than "one auditType plus one element key". Owner to accept the scope.
5. **H4 / W3 Today dark over limit (D13-02).** App-content contrast masked by the ignore flag. Owner to accept the known gap or open a todo.
6. **H5 Test-side fixes.** AddDrinkTypeList precondition and Export dismiss wait are test-side. Owner to confirm they count as the UIT-02 "fixed" path.
7. **H6 English label matches.** Owner to confirm app-owned English labels stay matched by label under AGENTS.md.
8. **H7 Prohibition review (judgment tier).** Fixture labels quoted in 13-TRIAGE.md 13-13/13-14 sections drift from the 13-02 convention. Seeded test data, not personal data.

## Warnings and info (not blocking the verdict)

- **W1** Closeout flakes (Settings standard, History search standard) are recorded in open-questions with "cause not proven". Not classified in the ledger as timing, order-dependent, or locale-dependent. Linked to H1, H1b.
- **W2** Ledger inconsistency: Settings standard and dark rows labelled "deterministic defect (product)" while the V2 decision and 13-12 say locale-dependent. Linked to H2.
- **W3** V5 masked app-content contrast (see H4).
- **I1** `ShellNavigationUITests` lines 184 to 187 match the VoiceOver utterance `localizedCaseInsensitiveContains("Cancel")`. The 13-10 audit calls this "not a query". It is a match on a system-provided localized string. It passes only because `dpMake()` forces `(en)`, so it is not Polish-dependent. Consider matching the focused element's identifier instead.
- **I2** REQUIREMENTS.md still shows UIT-01..03 as unchecked and "Pending"; ROADMAP Phase 13 header is unchecked while its plans are 15/15. Update on phase close (not done here; verifier does not commit).
- **I3** 13-REVIEW (0 critical, 2 warnings, 5 info) is advisory. Dispositions in 13-REVIEW-DISPOSITION.md are all `open`. WR-01 is product code and WR-02 is test code; both are listed in the anti-patterns table.
- **I4** UITestLaunchTests is XCTest by documented necessity (Testing module unavailable in UI test target). Accepted deviation from the AGENTS.md Swift Testing preference.

## Gaps Summary

No FAILED truth. No must-have is missing from the code. The phase's infrastructure goals (helper, classification ledger, product fixes for the app-owned defects, owner-approved exemptions, no skipped D1 tests, no bare launches, no localized system-UI queries) are present in the codebase and recorded. Open items are owner decisions about thin isolation evidence for two Settings methods, two closeout flakes that were not classified, one app-content contrast finding kept under an ignore flag, and interpretation of the exemption scope. Those decisions gate the `passed` status, so the phase is `human_needed` rather than `passed`.

---

_Verified: 2026-12-11T05:50:00Z_
_Verifier: Claude (gsd-verifier)_
