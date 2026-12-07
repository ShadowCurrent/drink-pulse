# Phase 13: UI-test stabilization - Context

**Gathered:** 2026-12-07
**Status:** Ready for planning

<domain>
## Phase Boundary

Make the UI-test gate trustworthy before the Phase 14 and 15 recovery screens get their own UI tests. Every known failing, flaky or skipped UI test is run three times in isolation and classified. Deterministic defects are fixed in the product (or, for the History edit tests, in the app's edit flow). A defect that is not fixed gets a narrowed exemption, backed by evidence and approved by the owner. No UI test depends on the simulator's Polish system locale, and system UI is matched by identifier or position. Requirements: UIT-01, UIT-02, UIT-03.

Not in scope: new features, new screens, Dashboard flash diagnosis (Phase 18), parallel UI testing (M10).

</domain>

<decisions>
## Implementation Decisions

### Test inventory (UIT-01)
- **D-01:** The phase covers **every known red, flaky or skipped UI test**, not only the literal L3 entry:
  - The L3 audit entry (`.planning/AUDIT-BACKLOG-2026-11-30.md`):
    - `HistoryInteractionUITests` (`test_editCustomNameAndNotes_persist`, `test_editCategoryChange_persists`);
    - `ExportUITests.test_export_dismissWithoutSaving_showsNoFailureAlert`;
    - History calendar audits and Today dark audits;
    - `SettingsAccessibilityAuditUITests` (3 variants, contrast on `none#type=nil`);
    - `AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory`;
    - `EditDrinkAccessibilityAuditUITests` dark (Price contrast) and ax5 (Volume clipped).
  - Added from research and STATE:
    - `HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle`;
    - `InsightsUITests.test_heroCard_holdsHeight_…` (red since 2cb2649);
    - known failures DL-T01 to DL-T04 from v1.4.
  - The four folded todos below.
- **D-02:** The first plan starts with an **inventory run**. It runs the audit classes one class per run, with no class containing the skipped D1 methods, and finds the exact red methods behind the unnamed entries ("History calendar and Today dark audits"). The confirmed method list goes into `13-TRIAGE.md` before triage.
- **D-03:** The two `SheetDismissTabSwitchUITests` methods skipped in the scheme (D1 simulator crash) are **in scope**. The owner reports that the Dashboard flash is gone since the UI revamp. Run each method three times, selected by explicit method identifier, never by class selector (PITFALLS L3-d).
  - If all three runs pass without a crash, remove the skip entries from the scheme.
  - If a run still crashes, keep the skip and record the crash evidence in `13-TRIAGE.md`.
  - **Reversibility:** reversible: one scheme entry per method.

### Triage protocol (UIT-01, UIT-02)
- **D-04:** Run each isolated test through **Xcode MCP `RunSomeTests`, three separate calls**, each with an explicit method identifier.
  - Simulator: iPhone 18 Pro. Check the active run destination before every MCP run.
  - Verify each result in the `.xcresult`.
  - No `xcodebuild -test-iterations` unless MCP lacks a needed capability. If so, name the missing capability, per AGENTS.md "MCP first".
- **D-05:** Record the classification in **`.planning/phases/13-ui-test-stabilization/13-TRIAGE.md`**, one row per test with these columns:
  - test id;
  - the three results;
  - class (deterministic defect / order-dependent / locale-dependent / timing / crash);
  - root cause;
  - action (fix in product / fix in test / narrowed exemption D13-xx / unskip);
  - post-fix results;
  - `.xcresult` reference.
- **D-06:** For an **order-dependent** test (passes in isolation, fails in a larger run), fix the cause. Typical causes are a leaked `@AppStorage` value or `dp_*` defaults, reset at launch. Prove the fix with a single run of the whole affected class.
  - The full suite is still only proposed to the owner, never started by an agent.
- **D-07:** A **timing** test (1 or 2 of 3) passes only at **5 of 5** after the fix.
  - The fix is a condition wait on a stable identifier with a bounded timeout. No `sleep`, no whole-test retry.
  - Deterministic tests confirm at 3 of 3 after the fix.
- **D-08:** If the History edit tests prove a **real app defect** in the edit flow (`EditEventView`), fix it in Phase 13.
  - First add a failing regression test. Then fix the app.
  - Keep the CloudKit and HealthKit forward-compatibility rules and the LWW `touch()` contract.

### Accessibility audit findings (UIT-02, success criterion 3)
- **D-09:** **Checkpoint per visual defect.** For each visual audit defect (Price contrast in dark mode, Volume clipped at AX5, Settings contrast on `none#type=nil`, and any new one from the inventory):
  1. The executor diagnoses it with Accessibility Inspector or the audit issue element.
  2. The executor consults HIG and the Apple docs through Xcode MCP.
  3. The executor presents 1–2 variants with a preview render.
  4. The owner picks a variant before implementation.
- **D-10:** **Exemption only with evidence.** A narrowed exemption is allowed only when all of the following hold:
  - the element is system-owned or has no identity;
  - Accessibility Inspector or a render proves nothing is actually clipped or unreadable;
  - the scope is one `auditType` plus one element key;
  - each ignored issue is logged as a warning and counted, in the existing D11-28 to D11-31 style;
  - the owner approves it with a decision id **D13-xx**.

  Never blanket-skip and never mute a whole audit type.
- **D-11:** Settle the open items that waited for a device check using **simulator evidence plus owner review**: Accessibility Inspector on the simulator and an AX5 render.
  - Open items: the Settings AX5 picker exemption (D0043-4) and the element-less contrast under D11-31.
  - Ask for a device check only if the simulator evidence is ambiguous.
- **D-12:** If the element-less contrast on Insights and Today dark is localized and fixed at the source, **narrow D11-31 back**. Remove `ignoreTabBarElementlessContrast` from the screens that no longer need it (R17).

### Locale and system UI (UIT-03)
- **D-13:** **One shared English launch helper** adds `-AppleLanguages (en)` and `-AppleLocale en_US` to every UI test launch.
  - Tests that set their own locale must be able to override it. `OnboardingLocaleDefaultUITests` already passes `-AppleLocale` itself.
  - A **small Polish-locale suite** (a few tests) still checks locale-sensitive output and system UI under `pl_PL`, so locale bugs are not hidden (PITFALLS L3-b).
- **D-14:** UIT-03 is enforced by a **one-time audit, recorded in `13-TRIAGE.md`**. A grep plus a review covers every query on system alerts, sheets, panels and springboard. No permanent guard test. The rule already lives in AGENTS.md.
- **D-15:** **Export save panel.** If the dismiss test proves to be simulator timing, the fix is a longer, bounded condition wait (about 15–20 s) on the same `DOCPicker.filenameTextField` identifier, then the 5 of 5 threshold (D-07). No sleep, no retry.

### Claude's Discretion
- Name and location of the shared launch helper (for example in `drinkpulseUITests/Features/Shell/`), and how existing `launchArguments` call sites move onto it.
- Which tests make up the small Polish-locale suite, as long as they cover number/date output and at least one system UI interaction.
- Plan and wave split, and file splits under 300 lines.
- Exact wait timeouts within D-07 and D-15.

### Folded Todos
- **Stabilize flaky Export dismiss UI test** (`.planning/todos/pending/2026-11-13-export-dismiss-uitest-flaky.md`): the save panel did not present in one full run. It is triaged under D-04 to D-07, with the fix rule D-15.
- **Diagnose failing History edit UI tests** (`.planning/todos/pending/2026-11-13-history-edit-uitests-failing.md`): two tests fail deterministically, with a possible data-integrity defect. Diagnose it with a bisect over the History and Edit files, and apply D-08 if the app is wrong.
- **Localize element-less contrast and History audit findings** (`.planning/todos/pending/2026-11-22-localize-element-less-contrast-and-history-audit-findings.md`): Insights and Today dark element-less contrast, the History calendar `dynamicType`, and the History search AX5 contrast. Covered by D-02, D-09 to D-12.
- **Decide Settings AX5 picker audit exemption** (`.planning/todos/pending/2026-11-22-decide-settings-ax5-picker-audit-exemption.md`): the D0043-4 exemption on the five Preferences picker labels. Decided under D-10 and D-11 with a D13-xx id.

### Owner decisions after research (2026-12-07, plan-phase)
- **D-16:** The shared launch helper uses **`en_US`** as D-13 says (not `en_DE`). The plan adds an explicit runner-side calendar helper for the Insights tests that compute weeks with `Calendar.current`, and adapts tests that depend on the US onboarding defaults (Sunday week start, 12-hour clock, US units).
- **D-17:** The two `SheetDismissTabSwitchUITests` D1 methods use the **5 of 5** bar (the D-07 timing bar), not 3 of 3, before their guard is removed. Research found the gate is `skipUnlessFlashHarnessEnabled()` (`DP_RUN_FLASH_HARNESS`) in test code, not a scheme skip entry, so D-03 means removing or keeping that guard.
- **D-18:** **DL-T01 is closed.** `InsightsUITests.test_heroCard_holdsHeight_…` was removed in `2370b520` (plan 0046). Its D-01 mention is stale; the triage records it as "removed in 2370b520" with no runs.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and requirements
- `.planning/ROADMAP.md` § Phase 13 — goal and success criteria 1–4
- `.planning/REQUIREMENTS.md` § UI tests — UIT-01, UIT-02, UIT-03
- `.planning/AUDIT-BACKLOG-2026-11-30.md` — L3 entry (the source test list) and the M10 parallel-run note

### Research
- `.planning/research/PITFALLS.md` § Critical Pitfalls: L3 — L3-a (defects labelled flaky), L3-b (Polish locale), L3-c (timing and state leakage), L3-d (skipped D1 tests re-run through a class selector)
- `.planning/research/STACK.md` § 7 XCUITest stability — `performAccessibilityAudit(for:issueHandler:)`, `XCUIAccessibilityAuditType`, narrow issue handler rule
- `.planning/research/SUMMARY.md` § Phase 13, C9 — phase order and known items
- `.planning/research/ARCHITECTURE.md` § L3 and L4 — no production architecture change expected, History edit risk

### Folded todos
- `.planning/todos/pending/2026-11-13-export-dismiss-uitest-flaky.md`
- `.planning/todos/pending/2026-11-13-history-edit-uitests-failing.md`
- `.planning/todos/pending/2026-11-22-localize-element-less-contrast-and-history-audit-findings.md`
- `.planning/todos/pending/2026-11-22-decide-settings-ax5-picker-audit-exemption.md`

### Prior exemption decisions (pattern to follow)
- `.planning/STATE.md` § Decisions — D11-28, D11-29, D11-30, D11-31 (narrow, logged, counted audit exemptions); Phase 09 D1 deferral (skipped `SheetDismissTabSwitchUITests` methods)
- `.planning/phases/11-ios-27-release-verification/` — audit groups G01–G09 and evidence (`11-EVIDENCE.md`)

### Project rules
- `AGENTS.md` § Testing → UI tests (locale independence, test hooks), § Quality gates (scoped runs, full suite only proposed), § Accessibility
- `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` — skipped test entries

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift`, `AccessibilityAuditOcclusion.swift`, `AccessibilityAuditBarControls.swift`, `AccessibilityAuditChartMarks.swift`: the existing audit helpers and opt-in exemption mechanisms (D11-29/30/31). Add new narrowed exemptions here, not ad hoc.
- `drinkpulseUITests/Features/History/HistoryAuditSystemControls.swift`, `drinkpulseUITests/Features/Onboarding/OnboardingAuditExemptions.swift`: per-feature exemption sets (keyed by element).
- `drinkpulseUITests/Features/Onboarding/OnboardingLocaleDefaultUITests.swift`: the only test that passes `-AppleLocale` / `-AppleLanguages`. It is the model for the helper and must stay able to override it.
- `drinkpulseUITests/Features/Settings/ExportUITests.swift`: already matches the save panel by `DOCPicker.filenameTextField` and the Save button by position (`element(boundBy:)`). It is a good model for UIT-03.

### Established Patterns
- 74 UI test files set `launchArguments` individually, so there is no shared launcher yet. The D-13 helper is new.
- App alerts are matched by the app's own English titles (`app.alerts["Delete All Data?"]`). That is allowed (app strings are English-only). The audit must still separate app alerts from system alerts.
- The scheme keeps UI tests serial (`parallelizable = NO`, M10). One UI class per run (owner rule).

### Integration Points
- `drinkpulse/Features/History/EditEventView.swift`: a possible app fix site for the History edit tests (D-08).
- Edit Drink, Settings and History calendar views: the sites of the visual audit fixes (D-09). Exact files are found during the inventory.
- `drinkpulse/DesignSystem/`: `Color.dpSecondaryText` (4.96:1) is the existing contrast-safe secondary ink for contrast fixes.

</code_context>

<specifics>
## Specific Ideas

- The owner reports that the Dashboard flash after Add Drink has not appeared since the UI revamp. This is the reason for D-03 (try to unskip the D1 tests).
- Higher bar for timing fixes: 5 of 5 after the fix, not 3 of 3 (owner choice).

</specifics>

<deferred>
## Deferred Ideas

- **Phase 18 may be unnecessary:** the owner reports the Dashboard flash is gone since the UI revamp. Re-evaluate Phase 18 separately (for example `/gsd-phase`) after confirmation on the device. Phases 14–18 are not changed here.

### Reviewed Todos (not folded)
- **Name secondary ink and add Increase Contrast variants** (`.planning/todos/pending/2026-11-22-name-secondary-ink-and-add-increase-contrast-variants.md`): matched by keyword, not offered for folding. It is design-system work (Brand naming, Increase Contrast appearances), not test stabilization. A D-09 fix may use `dpSecondaryText` without naming it.
- **App-wide locale-aware number formatting** (`.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md`): a product feature. The Polish-locale suite (D-13) may expose related bugs. Record them; do not fix them here.

</deferred>

---

*Phase: 13-ui-test-stabilization*
