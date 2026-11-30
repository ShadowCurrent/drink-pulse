---
phase: quick-261130-e6s
plan: 01
subsystem: docs
tags: [docs, dead-code, agents-md, calculations]
status: complete
commits: 2
plan_head_before: 46a7876487884e23e04117e931c105194f9f0f80
plan_head_after: e2598e54
key-files:
  modified:
    - AGENTS.md
    - .planning/todos/pending/2026-11-22-remove-dead-today-insights-code-and-keys.md
    - docs/DEVLOG.md
---

# Quick 261130-e6s: S6 dead-code todo verified, AGENTS.md density text fixed

Nothing to delete: plan-0051 and plan-0029 already removed the S6 targets. The stale AGENTS.md Calculations text is fixed.

## Task 1: verification (no commit)

Greps run at HEAD 46a78764 (all counts zero):
- `grep -rn comparisonLabel drinkpulse drinkpulseTests drinkpulseUITests --include='*.swift'`: 0
- `grep -rn 'insights.metric.risk' drinkpulse drinkpulseTests drinkpulseUITests`: 0
- `grep -rnE 'case units\b|AlcoholUnit\.units\b'` over the same trees (`*.swift`): 0
- Dynamic key build `insights.metric.\(`: 0

`comparisonLabel` and the risk keys were deleted by plan-0051 commits 835a55dc and 98e0cdbf. The units case was removed in plan-0029. `docs/domain.md` (line 34) already says so and was left untouched. No code, catalog, plist or project file changed; no build or test run.

## Task 2: AGENTS.md (commit 140037c9)

Calculations section edited by exact-string replace, two hunks only (lines 177 and 189):
- Density bullet now cites `AlcoholUnit.density(for:)` and ADR-0006 / plan-0029 (amending ADR-0005), lists the three real rows from `docs/domain.md`, and states the enum has exactly two cases (`grams`, `standardDrinks`; UK shows "units" via `unitLabel(for:)`).
- Offset bullet now ties the ~1.4% convention offset to `.standardDrinks` with WHO/DE/AU/UK/custom (0.8); US/CA have no offset.
- Physical-mass and BAC bullets unchanged. Gates: `.units` count 0, `densityGramsPerMl` count 0, `physicalDensityGramsPerMl` count 1.

**FLAG FOR OWNER: this is calculation documentation. No number changed (0.789 / 0.8 / 19.725 g / 20.0 g / 14.0 g / 13.45 g / 8.0 g / 112 g all match `docs/domain.md`, `AlcoholUnit.swift` and `GuidelineChoice+Limits.swift`), but please hand-read the new wording.** One addition not in the old text: the "10 g each" for WHO/DE/AU standard drinks, copied from `AlcoholUnit.gramsPerUnit` (10.0 for `.who, .de, .au, .custom`).

## Task 3: todo and DEVLOG (commit e2598e54)

- Todo kept in `pending/`; added a Status section with per-bullet state and commit hashes. Only the `today.status` bullet stays open (needs a Swift edit in `HeroStatusLabel.swift`, outside S6). `files:` trimmed to `HeroStatusLabel.swift` and `TodayHeroCard.swift` (both exist).
- DEVLOG: one entry appended (2026-11-30 11:05). `git diff --numstat 026ebc22 -- docs/DEVLOG.md` reports 0 removed lines (append-only held across the other batch items' entries too).

## current-focus.md / open-questions.md

Left untouched on purpose: this docs-only correction shifts no focus and raises no new question, and both files are shared with other batch items.

## Deviations from Plan

None. Gate regexes were run as written in intent. Plan base 026ebc22 vs real HEAD: re-verified greps against the current tree as instructed.

## Known Stubs

None.

## Self-Check: PASSED

- AGENTS.md, todo, DEVLOG changes present; commits 140037c9 and e2598e54 on main.
- No push; no AI attribution in commit messages; STATE.md/ROADMAP.md/BATCH.json untouched.
