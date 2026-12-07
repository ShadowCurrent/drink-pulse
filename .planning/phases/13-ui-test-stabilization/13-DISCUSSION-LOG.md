# Phase 13: UI-test stabilization - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md. This log keeps the alternatives that were considered.

**Date:** 2026-12-07
**Phase:** 13-ui-test-stabilization
**Areas discussed:** L3 test list, 3× triage protocol, audit fixes and design, locale strategy
**Conversation language:** Polish (questions translated here)

---

## Todo folding

| Option | Selected |
|--------|----------|
| Export dismiss flaky (2026-11-13) | ✓ |
| History edit failing (2026-11-13) | ✓ |
| Element-less contrast (2026-11-22) | ✓ |
| Settings AX5 picker (2026-11-22) | ✓ |

---

## L3 test list

| Question | Options | Selected |
|----------|---------|----------|
| Add tests named outside the L3 entry (HistoryUnitDisplay unitSwitch, Insights heroCard, DL-T01..04)? | Add all (recommended) / Only L3 entry + todos | Add all |
| Unnamed "History calendar and Today dark audits" | Inventory run first (recommended) / Owner names methods | Inventory run first |
| Skipped SheetDismissTabSwitch D1 crash tests | Out of scope (recommended) / In scope | Free text: "the flash is gone, this problem was probably solved after the UI revamp" |
| Follow-up: what to do with the skipped D1 tests | Check and unskip (recommended) / Leave skipped | Check and unskip |
| Follow-up: note that Phase 18 may be moot | Note for roadmap (recommended) / Do not note | Note for roadmap |
| History edit tests reveal an app defect | Fix in Phase 13 (recommended) / Stop and ask | Fix in Phase 13 |

---

## 3× triage protocol

| Question | Options | Selected |
|----------|---------|----------|
| Tool for 3 isolated runs | MCP RunSomeTests 3× (recommended) / xcodebuild -test-iterations 3 | MCP RunSomeTests 3× |
| Where to record classification | 13-TRIAGE.md (recommended) / plan SUMMARYs | 13-TRIAGE.md |
| Order-dependent test | Fix the cause (recommended) / Isolation is enough | Fix the cause |
| Pass threshold after a timing fix | 3/3 (recommended) / 5/5 | 5/5 |

---

## Audit fixes and design

| Question | Options | Selected |
|----------|---------|----------|
| When does the owner decide visuals | Checkpoint per defect (recommended) / Executor decides | Checkpoint per defect |
| Exemption rule | Exemption only with evidence (recommended) / Always fix in UI | Exemption only with evidence |
| Device-check items (D0043-4, D11-31) | Simulator + owner review (recommended) / Require device | Simulator + owner review |
| Narrow D11-31 if cause found | Yes (recommended) / Keep D11-31 | Yes |

---

## Locale strategy

| Question | Options | Selected |
|----------|---------|----------|
| Locale handling | Shared EN helper + small PL suite (recommended) / Matching audit only / EN helper, no PL suite | Shared EN helper + small PL suite |
| Guarding UIT-03 | One-time audit + TRIAGE record (recommended) / Guard test in repo | One-time audit |
| Export save-panel timing fix | Longer bounded wait (recommended) / You decide | Longer bounded wait |

---

## Claude's Discretion

- Shared launch helper name and location; migration of existing call sites.
- Composition of the Polish-locale suite.
- Plan/wave split, file splits, exact timeouts.

## Deferred Ideas

- Phase 18 (Dashboard flash) may be unnecessary; the owner reports the flash is gone since the UI revamp.
- Todo "Name secondary ink and add Increase Contrast variants": matched, not offered; design-system work.
- Todo "App-wide locale-aware number formatting": product feature; Polish suite may surface related bugs.
