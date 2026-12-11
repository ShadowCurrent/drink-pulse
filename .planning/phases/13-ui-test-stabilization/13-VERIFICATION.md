---
phase: 13-ui-test-stabilization
verified: 2026-12-11T19:30:00Z
status: passed
score: 4/4 must-haves verified (UIT-01, UIT-02, UIT-03); 4 warnings recorded, none blocking
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 2/4 truths verified, 2 uncertain pending owner decision
  gaps_closed:
    - "Settings standard closeout flake (W1 / H1): owner decision D13-07 (2026-12-11), narrowed exemption, class 3/3 after change"
    - "History search standard closeout flake (H1b): owner decision D13-08 (2026-12-11), narrowed exemption, class 2/2 after change"
    - "Settings standard/dark isolation evidence (H2): owner accepted one post-helper isolated run plus class runs; ledger rows reclassified to locale-dependent (V2)"
    - "Today dark over limit known gap (H4 / W3): owner confirmed D13-02 as a known gap, follow-up todo opened"
    - "D11-31 ignore scope (H3): owner accepted the scope"
    - "Test-side fixes as UIT-02 fixed path (H5): owner accepted"
    - "English app-owned label matches (H6): owner accepted under AGENTS.md"
    - "Judgment-tier prohibition on fixture labels (H7): owner reviewed, seeded test data, no personal data"
  gaps_remaining: []
  regressions: []
covered_files: [".planning/phases/13-ui-test-stabilization/13-01-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-01-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-02-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-02-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-03-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-03-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-04-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-04-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-05-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-05-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-06-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-06-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-07-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-07-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-08-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-08-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-09-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-09-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-10-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-10-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-11-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-11-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-12-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-12-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-13-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-13-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-14-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-14-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-15-PLAN.md", ".planning/phases/13-ui-test-stabilization/13-15-SUMMARY.md", ".planning/phases/13-ui-test-stabilization/13-REVIEW.md", ".planning/phases/13-ui-test-stabilization/13-TRIAGE.md", ".planning/phases/13-ui-test-stabilization/13-UAT.md", ".planning/phases/13-ui-test-stabilization/13-runs-gate.sh", "drinkpulse/Features/AddDrink/Components/DrinkServingSection.swift", "drinkpulse/Features/AddDrink/Components/ServingOptionList.swift", "drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift", "drinkpulse/Features/History/EditEventView.swift", "drinkpulse/Features/History/HistorySearchResultsQueryView.swift", "drinkpulse/UITestSeed.swift", "drinkpulseUITests/Features/AddDrink/AddDrinkTypeListUITests.swift", "drinkpulseUITests/Features/History/EditDrinkAccessibilityAuditUITests.swift", "drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift", "drinkpulseUITests/Features/Settings/SettingsAccessibilityAuditUITests.swift", "drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift", "drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift", "drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift", "drinkpulseUITests/Features/Shell/UITestLaunch.swift", "drinkpulseUITests/Features/Shell/UITestLaunchTests.swift"]
covered_digest: "v4:sha256:b9648f1cb7883a8c0d0567e018c53921517b00d5e226228734103073903c0295"
gaps: []
deferred: []
advisory: []
coincidental_reliance_items: []
behavior_unverified_items: []
human_verification: []
---

# Phase 13: UI-test stabilization Verification Report

**Phase Goal:** The UI-test gate is trustworthy before the recovery screens get their own UI tests: every L3 failing or flaky test is classified, deterministic defects are fixed in the product or exempted narrowly with owner approval, and no test depends on the simulator's Polish system locale.
**Verified:** 2026-12-11
**Status:** passed
**Re-verification:** Yes — after commit 08fc201b (narrowed D13-07/D13-08 exemptions, UAT owner decisions) and the incremental review bdc71c5d

Verifier did not build, did not run tests, and did not start a full-suite run (project rule). Evidence is: the owner's full-suite run of 2026-12-10/11 recorded in 13-15-SUMMARY.md (1557 passed, 0 failed, 16 skipped, iPhone 18 Pro, iOS 27.2; the 16 skips are the `DP_RUN_A11Y_AUDIT`-gated audits, D11-26); the ledger 13-TRIAGE.md; the owner UAT in 13-UAT.md (8/8 passed, 2026-12-11); the incremental review 13-REVIEW.md; and direct code inspection of the working tree.

The prior report (initial verification, status human_needed) is superseded. Its eight human items are all resolved by the owner's UAT decisions, so the status is `passed`.

## Goal Achievement

### Success criteria (ROADMAP Phase 13) as truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Each L3 test run 3 times in isolation; classification recorded | VERIFIED | 13-TRIAGE.md Inventory (10 audit classes, 2026-12-08) and Triage table cover every L3 item in `.planning/AUDIT-BACKLOG-2026-11-30.md` (HistoryInteractionUITests, ExportUITests, History calendar, Today dark, SettingsAccessibilityAuditUITests x3, AddDrinkTypeListUITests, EditDrinkAccessibilityAuditUITests dark and ax5). Rows carry three run results, class, root cause, and xcresult reference. Closeout flakes (Settings standard, History search standard) are now classified by owner decision D13-07 / D13-08 ("intermittent"); see W1 |
| 2 | Each listed test passes in isolation, or has a narrowed owner-approved exemption; no blanket skip | VERIFIED (owner-accepted caveats, see W2) | Exemptions in code: D13-01 (Settings ax5, D11-31 on `none#type=nil`, `SettingsAccessibilityAuditUITests.swift:72`), D13-04 (Settings AX5 element-less `textClipped`, `SettingsDynamicTypeUITests.swift:34`), D13-05 (EditDrink ax5 Volume, `dynamicType` and `textClipped` only), D13-07 (`SettingsAuditExemptions.strengthStepDynamicTypeFlake`, Settings standard and dark only, key `Strength Step`), D13-08 (`HistorySearchAccessibilityAuditUITests.noResultsDynamicTypeFlake`, History search standard only, two no-results keys). Each has an owner decision line in 13-TRIAGE.md "Owner decisions at the phase UAT" and in STATE.md. Scoped runs after D13-07/08: Settings 3/3 and History search 2/2 green. No blanket skip: `git diff ca0b1830 -- drinkpulseUITests` adds 0 `XCTSkip` lines; 0 `SkippedTests` nodes in the shared scheme; 5 remaining `XCTSkip` sites are environment-conditional (VoiceOver start, Reduce Motion x3, D11-26 gate), recorded in 13-TRIAGE.md. D1 guard removed (`DP_RUN_FLASH_HARNESS` = 0 hits) and both D1 methods 5/5 isolated (13-15) |
| 3 | Audit defects classified deterministic are fixed in the product UI, not muted in the test | VERIFIED (warning W3) | Product code present: `drinkpulse/Features/History/EditEventView.swift:138` `.id(category)` (HistoryInteraction type-change crash); `drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift` and `ServingOptionList.swift` (AX-size serving rows, V1); `drinkpulse/Features/History/HistorySearchResultsQueryView.swift:105` `.font(.title2.bold())` (V4 ax5 contrast); History calendar header and `std` caption per 13-13. Two test-side fixes (AddDrinkTypeList empty-dataset precondition; Export dismiss waits for picker bar) are accepted by the owner as the "fixed" path (UAT 6). Today dark over limit (V5) is a known gap under D11-31, confirmed by the owner (UAT 4), with a follow-up todo (W3) |
| 4 | No UI test matches system UI by a localized label; all by identifier or position | VERIFIED | `dpMake(` = 85 call sites in `drinkpulseUITests`; bare `XCUIApplication(` outside `UITestLaunch.swift` = 0; `UITestLaunch.swift` defines `english` (`-AppleLanguages (en)`, `-AppleLocale en_US`) as default and `polish` only for `PolishLocaleUITests`; `dpSetLocale` replaces pairs; no `pl_PL` literal outside the helper and its behavior test. Remaining label queries target app-owned English `String(localized:)` strings (13-10 UIT-03 audit). Owner accepted the English-label boundary (UAT 7). See I1 |

**Score:** 4/4 truths verified. Truths 2 and 3 carry owner-accepted caveats recorded as warnings below; none is a FAILED truth.

### Requirements coverage

All three requirement IDs declared in PLAN frontmatter (13-01 through 13-15) were cross-referenced against `.planning/REQUIREMENTS.md`. REQUIREMENTS.md maps exactly UIT-01, UIT-02, UIT-03 to Phase 13; no orphaned IDs.

| Requirement | Source plans | Description | Status | Evidence |
|-------------|--------------|-------------|--------|----------|
| UIT-01 | 13-01, 13-02, 13-03, 13-11, 13-15 | Every L3 failing or flaky test run 3x in isolation and classified | SATISFIED | 13-TRIAGE.md Legend, Inventory, Triage; boundary rule applied per row; "not reproduced" rows kept with evidence; DL-T mapping complete. Closeout flakes classified by owner (W1) |
| UIT-02 | 13-11, 13-12, 13-13, 13-14, 13-15 | Deterministic failures fixed in product or narrowed owner-approved exemption; listed tests pass in isolation | SATISFIED (owner-accepted, W2) | Product fixes present (T3); exemptions D13-01/04/05/07/08 owner-approved and narrowed by audit type and element key; Today dark kept under D11-31 by owner decision (UAT 4, 5); Settings standard/dark accepted on one isolated post-helper run plus class runs (UAT 3) |
| UIT-03 | 13-03, 13-04, 13-05, 13-06, 13-07, 13-08, 13-09, 13-10, 13-15 | UI tests match system UI by identifier or position, never by localized label | SATISFIED | 85 `dpMake` sites, 0 bare launches; 13-10 UIT-03 audit tables; `PolishLocaleUITests` runs with an explicit Polish launch argument, not the system locale (13-15: 5/5) |

### Owner decisions at phase UAT (2026-12-11) mapped to prior human items

| Prior item | UAT | Decision | Verdict |
|------------|-----|----------|---------|
| H1 / W1 Settings standard flake | 1 | D13-07: narrowed exemption (`dynamicType` on `Strength Step`, standard and dark); classified intermittent | Resolved (owner) |
| H1b History search standard flake | 2 | D13-08: narrowed exemption (`dynamicType` on two no-results texts, standard only); classified intermittent | Resolved (owner) |
| H2 Settings standard/dark isolation | 3 | One isolated post-helper run plus class runs accepted; rows reclassified to locale-dependent (V2) | Resolved (owner) |
| H3 D11-31 ignore scope vs D-10 | 5 | Element-less contrast ignored while the tab bar is shown is accepted scope | Resolved (owner) |
| H4 / W3 Today dark over limit | 4 | D13-02 known gap; follow-up todo `2026-12-11-localize-today-dark-over-limit-elementless-contrast.md` | Resolved (owner), product fix deferred |
| H5 Test-side fixes as UIT-02 path | 6 | Accepted as the fixed path | Resolved (owner) |
| H6 English label matches | 7 | Accepted under AGENTS.md | Resolved (owner) |
| H7 Judgment-tier prohibition (fixture labels) | 8 | Seeded test fixtures, not personal data | Resolved (owner) |

Verified against the ledger: 13-TRIAGE.md line 98-99 carries the Settings standard and dark rows as "locale-dependent (V2; owner reclassified 2026-12-11, UAT test 3)". Ledger lines 61, 73-74 (Inventory and Confirmed audit rows) still show the 2026-12-08 baseline text; that is a historical record, not an error.

### Required artifacts (spot-checked)

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `.planning/phases/13-ui-test-stabilization/13-TRIAGE.md` | Classification ledger with owner decisions | VERIFIED | Sections: Baseline, Legend, Inventory, Triage, Helper migration, Polish-locale suite, UIT-03 audit, Visual defect decisions, 13-14 results, Closeout sweep, No-skip check, Existing conditional skips, Owner decisions at the phase UAT |
| `drinkpulseUITests/Features/Settings/SettingsAuditExemptions.swift` | D13-04 and D13-07 narrowed rules | VERIFIED (W2) | 2 rules: `elementlessTextClipped` (type + nil element), `strengthStepDynamicTypeFlake` (type + key `Strength Step`). Predicates are fail-safe: any other finding still fails |
| `drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift` | D13-08 on standard method only | VERIFIED | `noResultsDynamicTypeFlake` attached only to `test_historySearch_active_standard`, composed after `systemControls`; AX5 method has no such rule |
| `drinkpulseUITests/Features/Settings/SettingsAccessibilityAuditUITests.swift` | D13-07 on standard and dark; D13-01 on AX5 | VERIFIED | Lines 54 and 62 (D13-07); line 72 (D13-01) |
| `drinkpulseUITests/Features/Shell/UITestLaunch.swift` | `dpMake(locale:)`, `dpSetLocale(_:)`, English default | VERIFIED | Lines 11, 25, 37-45 |
| `drinkpulse/Features/History/EditEventView.swift` | `.id(category)` on DrinkServingSection | VERIFIED | Line 138 with comment on crash cause |
| `drinkpulse/Features/History/HistorySearchResultsQueryView.swift` | `.title2.bold()` title | VERIFIED | Line 105 |
| `drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift`, `ServingOptionList.swift` | AX-size serving rows | VERIFIED | Present; WR-01 open (W4) |
| `.planning/phases/13-ui-test-stabilization/13-runs-gate.sh` | Run-threshold gate | VERIFIED (presence) | Not executed by verifier |

### Key link verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| Settings standard/dark methods | `SettingsAuditExemptions.strengthStepDynamicTypeFlake` | `exemptSystemControl:` | WIRED | Lines 54, 62 |
| Settings AX5 scrolling audit (`SettingsDynamicTypeUITests`) | `SettingsAuditExemptions.elementlessTextClipped` | `exemptSystemControl:` | WIRED | `SettingsDynamicTypeUITests.swift:34`, `maxPages: 6` (see W2: not page-scoped) |
| History search standard | `noResultsDynamicTypeFlake` | `systemControls($0) ?? ...` | WIRED | Line 62 |
| Launch sites (85) | `UITestLaunch.swift` | `dpMake()` | WIRED | 0 bare `XCUIApplication(` outside helper |
| D13-xx exemptions | STATE.md / 13-TRIAGE.md decisions | decision IDs | WIRED | D13-01..D13-08 present |
| SheetDismiss D1 methods | shared scheme | no `SkippedTests` node | WIRED | 0 nodes |

### Data-flow / behavior

Not applicable: test-infrastructure phase. Behavioral spot-checks were not run by the verifier (no test runs; full-suite evidence is the owner's 13-15 run). Probe execution: none declared for this phase.

### Anti-patterns and checks

| Check | Result |
|-------|--------|
| `XCTSkip` added since `ca0b1830` in `drinkpulseUITests` | 0 added lines |
| `SkippedTests` in shared scheme | 0 |
| `DP_RUN_FLASH_HARNESS` remaining | 0 |
| Bare `XCUIApplication(` outside helper | 0 |
| Swift files over 300 lines (`drinkpulse`, `drinkpulseTests`, `drinkpulseUITests`) | 0 (find/awk returned only the total line) |
| Debt markers (`TBD`, `FIXME`, `XXX`) in phase Swift and TRIAGE files | 0 (`XXX` hits are `XXXL` font names). `ROADMAP.md` "Plans: TBD" lines are placeholders for unplanned future phases, not debt markers |
| `print` in phase test files | Info IN-05 (`AddDrinkFlowUITests.swift:157`, `OnboardingHealthStepUITests.swift:46`); test code only |

## Warnings and info (not blocking)

- **W1: closeout flake classification label.** Owner D13-07 and D13-08 classify the two closeout flakes as "intermittent (timing not proven)". The UIT-01 vocabulary is deterministic defect, crash, timing, order-dependent, locale-dependent, not reproduced. "Intermittent" maps to timing by the legend (1 or 2 of 3 passes), but the timing threshold (5 of 5 after a fix) was not met and no fix was made. The owner accepted this as the classification. Recommend the ledger row name the class as "timing (exempted, owner D13-07/D13-08)" so the UIT-01 vocabulary is literal.
- **W2: exemption scope wider than the recorded wording for D13-04.** The Settings AX5 scrolling audit runs `maxPages: 6`, and `elementlessTextClipped` exempts every element-less `textClipped` on any page it visits. The D13-04 decision text (13-TRIAGE, 13-12) describes page 2 as the evidence, and the review WR-02 (open in 13-REVIEW-DISPOSITION.md) asks for page or count scoping. The prior report wrongly stated this exemption was "page-scoped by the calling test"; it is not. The rule is still narrow by audit type and by nil element. Owner decision needed only if the owner wants page scoping (WR-02 fix). Also covers the D11-31 predicate scope (UAT 5, accepted).
- **W3: Today dark over limit (V5) known gap.** App-content contrast on the element-less issue is masked by the D11-31 flag (D13-02). Owner confirmed it as a known gap on 2026-12-11 (UAT 4) and opened a follow-up todo. The phase goal line "deterministic defects are fixed in the product" is met only by that owner decision, not by a product fix. Tracked in `.claude/context/open-questions.md` and the todo.
- **W4: ServingOptionRow blank value (13-REVIEW WR-01, open).** `currentLabel` returns `""` when the selection is not in `options`, so the first AX frame of Add Drink can render an empty value line and an empty VoiceOver value. Product code added in this phase. Edge case, not a must-have failure; disposition open. Recommend a visible localized fallback in a follow-up.
- **I1: VoiceOver utterance match.** `ShellNavigationUITests` (about lines 184-187) matches the VoiceOver utterance `localizedCaseInsensitiveContains("Cancel")`. The string is a system-provided utterance, so it is not Polish-dependent while the helper forces `(en)`. Consider matching the focused element's identifier instead.
- **I2: IN-01 / IN-02 (13-REVIEW, info).** D13-07/D13-08 matching is not yet proven by a run where the flake actually reached the exemption (both classes passed without the flake). The keys are the app-owned English strings and fail safe: a key mismatch makes the flake a red failure, not a silent pass. Check the "Exempted system-control audit" warning on the next occurrence. IN-02 is a maintenance coupling on the `"zz"` query text.
- **I3: ROADMAP and REQUIREMENTS not updated.** REQUIREMENTS.md still shows UIT-01..03 as `[ ]` and "Pending"; ROADMAP Phase 13 header is unchecked. Update on phase close (verifier does not commit).
- **I4: XCTest for UITestLaunchTests.** Accepted deviation from the Swift Testing preference: the Testing module was unavailable in the UI test target (13-03-SUMMARY). Plan allowed this fallback.
- **I5: Sleeps and print (13-REVIEW IN-05, open).** Several fixed `usleep`/`Thread.sleep` remain in UI tests (timing is the flake class this phase targets) and two debug `print` calls. Follow-up, not a phase-goal gap.

## Gaps Summary

No FAILED truth, no missing or stub artifact, no unwired key link, no blocker anti-pattern. The UAT owner decisions of 2026-12-11 resolve all eight prior human-verification items, so the status is `passed`. Warnings W1 to W4 are recorded for the owner and the next phase; none of them changes a truth from VERIFIED to FAILED.

---

_Verified: 2026-12-11T19:30:00Z_
_Verifier: Claude (gsd-verifier)_
