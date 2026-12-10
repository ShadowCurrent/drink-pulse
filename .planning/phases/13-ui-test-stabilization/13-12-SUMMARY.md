---
phase: 13-ui-test-stabilization
plan: 12
subsystem: ui-tests
status: complete
tags: [xcuitest, accessibility-audit, d-09, d-10, d-11, d-12, uit-02]
requires: ["13-11"]
provides:
  - "13-TRIAGE.md section 'Visual defect decisions (D-09)' with blocks V1..V8: issue keys and frames, post-helper results, measured ratios, elimination experiments, Apple sources, options and owner decisions"
  - "STATE.md D13-01 (Settings ax5 element-less contrast via the existing D11-31 opt-in), D13-02 (D11-31 kept on Today dark over limit, known gap), D13-03 (D11-31 kept on Insights), D13-04 (narrowed replacement of D0043-4)"
  - "Product variants chosen for 13-13: V1 app rows in DrinkServingSection at AX sizes, V3 localize and fix the calendar-mode dynamicType finding, V4 top-anchored no-results state"
affects: ["13-13", "13-14"]
key-files:
  modified:
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
    - .planning/STATE.md
    - .planning/ROADMAP.md
decisions:
  - "Executed inline in one session (token budget), no executor"
  - "V-ids follow the ledger list from 13-02, not the plan's example order: the plan's Task 1 tracer (Edit Drink dark Price) is V8 and did not reproduce post-helper, so the tracer ran on V1 (Edit Drink AX5)"
  - "Owner decisions (2026-12-10): V1 variant-b, V2 exemption-d13 (D13-01), V3 variant-a, V4 variant-a, V5 keep D11-31 (D13-02), V6 keep D11-31 (D13-03), V7 narrowed exemption (D13-04)"
metrics:
  completed: 2026-12-10
---

# 13-12 Summary — visual defect diagnosis and owner decisions

## What was done

Each visual defect from the 13-02 list got a post-helper run, the audit's element and description, a measured
cause, and options. The owner chose one option per defect at the Task 3 checkpoint (two AskUserQuestion rounds,
one question per defect). No product or test source change was committed.

| V | Screen | Finding post-helper | Cause (evidence) | Decision |
|---|--------|---------------------|------------------|----------|
| V1 | Edit Drink ax5 | `dynamicType` + `textClipped` on `Volume` | System Picker row node; not the style, label font or viewport (4 experiments) | variant-b: app rows (13-13) |
| V2 | Settings | standard/dark green (keyed element under the tab bar, D11-29); ax5 element-less `contrast` | Tab bar glass: 0 issues with the bar hidden | D13-01 exemption (13-14) |
| V3 | History calendar standard | `dynamicType` on 6 app texts | Not localized; texts scale (AX5 green); calendar outside the List did not help | variant-a: localize and fix (13-13) |
| V4 | History search ax5 | `contrast` on the no-results description | Keyboard covers it: 1.32:1 through the glass, 5.87:1 uncovered | variant-a: top-anchored state (13-13) |
| V5 | Today dark over limit | element-less `contrast`, ignored by D11-31 | App content: persists with the tab bar hidden; 2 more eliminations failed | D13-02 keep D11-31 (known gap) |
| V6 | Insights | element-less `contrast` (5 standard, 1 dark), ignored by D11-31 | Tab bar glass: 0 with the bar hidden | D13-03 keep D11-31 |
| V7 | Settings AX5 pickers (D0043-4) | only 2 `textClipped` on `none#type=nil` | The 5 label keys are no longer reported | D13-04 narrowed exemption (13-14) |
| V8 | Edit Drink dark Price | green | Not reproduced (4 runs) | none (watch row) |

## Deviations

1. **V-numbering.** The plan's Task 1 named "V1 Edit Drink dark Price contrast". The ledger (13-02) lists that
   item as V8, a watch row that is not reproduced. Its post-helper run passed again, so it got no variants. The
   tracer ran on the ledger's V1 (Edit Drink AX5).
2. **Evidence probe instead of MCP device interaction.** `DeviceInteractionStartWorkspaceSession` opened a
   session, but `DeviceInteractionSynthesize` answered "Session not found" (the session asks for a separate
   device-interaction subagent). The session was closed. As the plan's fallback allows, a temporary, uncommitted
   probe in `assertNoAuditIssues` attached a screenshot, the hierarchy and per-issue details (attachments only).
   The post-helper runs from V1 (second run) on carry these attachments. The probe was removed before commit. The
   MCP gap is named in the ledger.
3. **Experiments beyond the plan's list.** The plan asked for elimination on Settings (V2) and Today/Insights
   (D-12). To support honest options, more local, reverted experiments also ran on V1 (menu style, body label,
   scroll, partial drag) and V3 (calendar removed, calendar outside the List). All results are in
   `build/p13/summaries/evidence/13-12-*-exp-*.json`.
4. **V2 standard/dark resolved by the English helper.** Under the helper, the finding has an element under the
   tab bar, which D11-29 ignores. These two methods need no decision. Only ax5 stays.
5. **V5 contradicts the D11-31 premise.** On Today dark over limit, the element-less contrast persists with the
   tab bar hidden. The owner kept the opt-in as a recorded known gap (D13-02), not as a tab-bar artifact.
6. **One ledger commit for Tasks 1 and 2.** One commit holds both diagnosis tasks. A second commit holds the
   checkpoint decisions, STATE.md and ROADMAP.md.
7. **Scratch previews.** The V1 and V4 variant previews were scratch files next to the views. They were deleted
   right after rendering. Once, Xcode still listed a deleted scratch file in the build, and a rebuild cleared it.
   `git status --porcelain -- drinkpulse drinkpulseUITests` is empty.

## Verification

- `grep -c '^### V[0-9]' 13-TRIAGE.md` = 8; no `decision: pending` left.
- `grep -c 'D13-' .planning/STATE.md` = 4.
- `find build/p13/previews -name 'V1-*.png'`: 6 files.
- `git status --porcelain -- drinkpulse drinkpulseUITests` is empty.
- No counted `-r<N>` series was produced (diagnosis plan). All runs are single post-helper or experiment runs
  under `evidence/`, so `13-runs-gate.sh` has nothing to gate here.

## Next

- 13-13: product fixes for V1 (app rows, verify Edit Drink ax5 and Add Drink step 2, then propose retiring D11-28),
  V3 (time-boxed localization, then fix), V4 (top-anchored empty state).
- 13-14: D13-01 (Settings ax5 opt-in), D13-04 (narrowed D0043-4); D13-02 and D13-03 need no code change.
