---
phase: quick-261218-ifg
plan: 01
type: tdd
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Features/AddDrink/
  - drinkpulse/Localizable.xcstrings
  - drinkpulse/UITestSeed.swift
  - drinkpulse/UITestSeed+HistorySearch.swift
  - drinkpulseTests/Features/AddDrink/
  - drinkpulseUITests/Features/AddDrink/AddDrinkTypeListUITests.swift
  - README.md, docs/architecture.md, docs/DEVLOG.md, .claude/context/
autonomous: true
must_haves:
  truths:
    - "Typing a drink's own name on Add Drink lists matching past drinks from the whole history"
    - "One row per category, name (trimmed, ignoring case) and strength at 0.1 %; at most 10, newest first"
    - "A history or Recent row opens step 2 with its strength at 0.1 %, also at the 0.5 % step"
    - "The search field is visible without a swipe"
    - "The empty state shows only when neither types nor history match"
---

# Add Drink: search past drinks from history

Behaviour is locked by the owner (2026-12-18); the working prototype in the main checkout is the base.
Executed inline, no worktree, no subagents.

1. **Production code:** drop the temporary markers, permanent Debug dataset `historysearch`, shared
   `trimmedName`; `HistoryDrinkMatchesTests`, proven by breaking the logic.
2. **Strength kept (TDD):** `DrinkServingOptions.abvValues(for:stepPermille:keeping:)`; step 2 selects the
   prefill rounded to 0.1 % in `init`, `onAppear` and `syncAbvValues()`. Edit Drink unchanged.
3. **UI tests:** field visible, "tys" rows, Tyskie 5.1 % into step 2, empty state.
4. **Docs and evidence:** living docs, DEVLOG, SUMMARY, STATE.

Out of scope: Edit Drink strength, SwiftData schema, full suite (owner decides).
