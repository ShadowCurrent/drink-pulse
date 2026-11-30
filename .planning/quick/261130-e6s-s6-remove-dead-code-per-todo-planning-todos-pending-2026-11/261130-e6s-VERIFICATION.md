---
phase: quick-261130-e6s
verified: 2026-11-30T10:03:14Z
status: passed
score: 6/6 must-haves verified
covered_files: [".planning/quick/261130-e6s-s6-remove-dead-code-per-todo-planning-todos-pending-2026-11/261130-e6s-PLAN.md", ".planning/quick/261130-e6s-s6-remove-dead-code-per-todo-planning-todos-pending-2026-11/261130-e6s-SUMMARY.md", ".planning/todos/pending/2026-11-22-remove-dead-today-insights-code-and-keys.md", "AGENTS.md", "docs/DEVLOG.md"]
covered_digest: "v4:sha256:487bcb5980f6c1f71dd1d0a9ca622879b847359a1a3d158e56ac0b0648ea736e"
behavior_unverified: 0
overrides_applied: 0
---

# Quick 261130-e6s (S6 dead-code todo): Verification Report

**Item goal:** Remove the dead code named in todo `2026-11-22-remove-dead-today-insights-code-and-keys`
(`InsightsViewModel.comparisonLabel`, unused `insights.metric.risk.*` catalog keys), fix the
`AlcoholUnit.units` mention in `docs/domain.md` and `AGENTS.md` to match the real enum, and verify
no remaining callers before deleting.
**Item commits:** `140037c9` (AGENTS.md), `e2598e54` (todo + DEVLOG). Repo at `main`.
**Mode:** Static verification only. No builds or tests run (concurrent verifiers share the Xcode project).

## Goal Achievement

The goal is achieved. Two of the three named deletions were already done by earlier plans, and the
one stale text (AGENTS.md Calculations) is now corrected. Nothing in code or the String Catalog changed.

### Must-haves (from 261130-e6s-PLAN.md)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | `comparisonLabel` and `insights.metric.risk.*` already gone; no callers; nothing to delete | VERIFIED | `grep -rn comparisonLabel drinkpulse drinkpulseTests drinkpulseUITests --include='*.swift'` = 0. `grep -rn insights.metric.risk` over the three trees (all file types) = 0. Dynamic prefix `insights.metric.\(` = 0. Deletions confirmed in history: `835a55dc` removed 6 `comparisonLabel` lines; `98e0cdbf` removed 231 lines from `Localizable.xcstrings` including `insights.metric.risk.high/low/moderate`. |
| 2 | No Swift, test, catalog, plist or project file touched by this item | VERIFIED | `git show --name-only 140037c9` = `AGENTS.md`. `git show --name-only e2598e54` = todo file and `docs/DEVLOG.md`. No code file in either commit. |
| 3 | `docs/domain.md` already correct; needs no edit | VERIFIED | Not in either item commit. Line 34 (two-case enum, `.units` removed in plan-0029) matches `drinkpulse/Domain/AlcoholUnit.swift` (`case grams`, `case standardDrinks` only). The removal commit `23eb9861` (plan-0029) touched `docs/domain.md`. `grep` for `densityGramsPerMl`, `AlcoholUnit.units`, `case units` across README, architecture, domain, AGENTS, CLAUDE, PROJECT and `.claude/context` = 0 hits. |
| 4 | AGENTS.md Calculations describes the two-case enum, names `AlcoholUnit.density(for:)`, cites ADR-0006 / plan-0029, and every figure matches | VERIFIED | Figure audit below. Old tokens `.units` and `densityGramsPerMl` = 0 in AGENTS.md. `density(for:)`, `ADR-0006`, `plan-0029` present. `physicalDensityGramsPerMl` bullet unchanged. `git diff -U0` against `46a78764` shows the Calculations hunks at 177 and 189 only. |
| 5 | Todo not closed; the three resolved bullets annotated with resolving commits; `today.status` stays open | VERIFIED | File stays in `.planning/todos/pending/`. Bullet `comparisonLabel` cites `835a55dc`. Bullet `insights.metric.risk.*` cites `98e0cdbf`. Bullet `AlcoholUnit.units` cites plan-0029 by ID and this quick item, not a commit hash (see W1). `today.status` bullet open; `drinkpulse/Features/Dashboard/Components/HeroStatusLabel.swift:24` still carries the identifier and no UI test references it, as the annotation states. |
| 6 | DEVLOG: one new appended English entry; no existing entry edited | VERIFIED | Entry at `docs/DEVLOG.md:6002` (`## 2026-11-30 11:05 — quick 261130-e6s: ...`). `git diff --numstat 46a78764 HEAD -- docs/DEVLOG.md` = `48 0` (48 added, 0 removed). Item commit `e2598e54` shows only added lines. |

### Figure audit (AGENTS.md Calculations text vs. code and docs/domain.md)

| Claim in AGENTS.md | Computed | Code source | docs/domain.md | Result |
|---|---|---|---|---|
| `.grams` density 0.789 | 0.789 | `physicalDensityGramsPerMl = 0.789`, `.grams` branch of `density(for:)` | 0.789 | match |
| 500 ml × 5% at 0.789 = 19.725 g | 19.725 g | formula | 19.725 g | match |
| `.standardDrinks` WHO/DE/AU/UK/custom density 0.8 | 0.8 | `density(for:)` returns 0.8 for `.who, .de, .uk, .au, .custom` | 0.8 | match |
| 500 ml × 5% at 0.8 = 20.0 g | 20.0 g | formula | 20.0 g | match |
| = 2.0 standard drinks (WHO/DE/AU, 10 g each) | 20.0 / 10 = 2.0 | `gramsPerUnit`: 10.0 for `.who, .de, .au, .custom` | "2.0 (WHO/DE/AU)" | match |
| = 2.5 UK units | 20.0 / 8.0 = 2.5 | `gramsPerUnit(.uk)` = 8.0 | "2.5 UK" | match |
| UK unit size 8.0 g | 8.0 g | `gramsPerUnit(.uk)` = 8.0 | "UK = 8.0 g" | match |
| UK weekly limit 14 × 8.0 = 112 g | 112 g | `GuidelineChoice+Limits.swift` `.uk` weeklyGrams 112 | 112 g (domain.md "UK weekly limit" in units section) | match |
| `.standardDrinks` US/CA density 0.789 | 0.789 | `density(for:)` returns 0.789 for `.us, .ca` | 0.789 | match |
| US 355 ml × 5% = 14.0 g = 1.0 standard drink (14 g) | 355 × 0.05 × 0.789 = 14.005 ≈ 14.0 g; 14.0 / 14 = 1.0 | `gramsPerUnit(.us)` = 14.0 | 14.0 g = 1.0 | match |
| CA 341 ml × 5% = 13.45 g = 1.0 | 341 × 0.05 × 0.789 = 13.452 ≈ 13.45 g; 13.45 / 13.45 = 1.0 | `gramsPerUnit(.ca)` = 13.45 | 13.45 g = 1.0 | match |
| Offset ~1.4% (EU/UK, 0.8 vs 0.789) | 0.8 / 0.789 − 1 = 1.39% | densities above | "~1.4%" | match |
| One beer = 100% of WHO daily limit | 20.0 g / 20 g (WHO male daily) = 100% | `limits(for:)` `.who` male dailyGrams 20 | "100%" | match |
| US/CA no offset (both at 0.789) | consumption and limits at 0.789 | `density(for:)` `.us, .ca` | "no offset" | match |
| `AlcoholUnit` exactly two cases | 2 | `enum AlcoholUnit` has `grams`, `standardDrinks` | "exactly two cases" | match |
| UK reads "units" via `unitLabel(for:)` | — | `unitLabel` returns `unit.units` only for `.standardDrinks` with `.uk` | "UK reads units" | match |

No number changed in calculation semantics; the edit reworded and corrected stale text only.

### Required Artifacts

| Artifact | Expected | Exists | Substantive | Wired | Status |
|---|---|---|---|---|---|
| `AGENTS.md` | Calculations section aligned with two-case enum and ADR-0006 | yes | yes (18 insertions, 10 deletions in `140037c9`) | cites `AlcoholUnit.density(for:)` (exists, `AlcoholUnit.swift`), `docs/decisions/0006-density-by-mode-and-guideline.md` (exists, "Amends ADR-0005") | VERIFIED |
| `.planning/todos/pending/2026-11-22-remove-dead-today-insights-code-and-keys.md` | per-bullet status with commits; `today.status` open | yes | yes (Status section added; `files:` trimmed to two files that exist) | n/a (planning doc) | VERIFIED |
| `docs/DEVLOG.md` | one appended entry | yes | yes (append-only, 0 removed lines) | n/a | VERIFIED |
| `261130-e6s-SUMMARY.md` | evidence of greps and changes | yes | yes | n/a | VERIFIED |

### Key Link Verification

| From | To | Via | Status | Detail |
|---|---|---|---|---|
| AGENTS.md | drinkpulse/Domain/AlcoholUnit.swift | `density(for:)`, `gramsPerUnit`, `unitLabel`, two cases | WIRED | All named symbols exist with the stated behavior. |
| AGENTS.md | docs/domain.md | same density table | WIRED | Every row matches (see figure audit). |
| AGENTS.md | docs/decisions/0006-density-by-mode-and-guideline.md | ADR-0006 / plan-0029 citation | WIRED | ADR file exists; header states `Amends: ADR-0005`. |

### Requirements Coverage

No requirement IDs apply (quick task `QUICK-261130-e6s`, no REQUIREMENTS.md entry). Not applicable.

### Anti-Patterns

Documentation-only change. Checked for stale tokens in the edited text and living docs: none found.
No `TBD`/`FIXME`/`XXX` marker was added. The `today.status` identifier left in Swift is a known, deliberately open item (todo), not a marker in this item's files.

### Behavioral Spot-Checks

SKIPPED: documentation-only item; no runnable entry point changed. Build and tests intentionally not run (constraint).

### Probe Execution

No probes declared for this item. Not applicable.

## Warnings (non-blocking)

- **W1 (minor, todo annotation):** must-have 5 asks each resolved bullet to be annotated "with the commits that resolved them". The `AlcoholUnit.units` bullet cites plan-0029 by ID (the removal commit is `23eb9861`) and this quick item, but gives no hash. The information is traceable. Suggest adding `23eb9861` and `140037c9` to that bullet. Not a blocker.
- **W2 (checklist skip, documented):** AGENTS.md end-of-task items 8 and 9 (`.claude/context/current-focus.md`, `.claude/context/open-questions.md`) were not updated. The SUMMARY records the rationale (docs-only, no focus shift, no new question, shared files with other batch items). AGENTS.md says to ask the owner when unsure rather than skip silently. The skip is recorded, so this is flagged for the orchestrator, not escalated.
- **W3 (owner rule, advisory):** AGENTS.md states the owner hand-verifies every calculation change. This item changed calculation *documentation*, not calculation values. Every figure was checked here (figure audit above) as the owner requested for this item, so no gate is raised. The owner may still want a read-through of the new wording.

## Info (cosmetic, no action required)

- `docs/DEVLOG.md`: the e6s entry is preceded by two blank lines. Timestamps of later items' entries (10:59, 11:01) sit after the e6s entry (11:05) because they were appended in commit order. Entries are not reordered, per append-only rule.
- Todo frontmatter `files:` changed from four entries to two; this matches the open `today.status` bullet, which concerns `HeroStatusLabel.swift` and `TodayHeroCard.swift`.

## Verdict

**status: passed.** All six must-haves verified against the codebase and git history. No Swift, catalog, plist or project file changed by this item. Warnings W1 to W3 are non-blocking and recorded above.

---

_Verified: 2026-11-30T10:03:14Z_
_Verifier: Claude (gsd-verifier)_
