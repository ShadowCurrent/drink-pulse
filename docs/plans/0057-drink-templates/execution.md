# 0057 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2026-12-30 — Start: plan frozen, rulings before the first task

### Done
- The owner approved the plan. Branch `plan-0057-drink-templates` from `152ef2b7`.
- **Tests (owner's choice):** unit tests as always, UI tests one class at a time, no full suite.
- **Agents (owner's choice):** Opus, effort high, at most two implementers at once, each in its own worktree; a fresh reviewer after each task, two independent
  ones for `SchemaV7` and for the final review.

### Rulings of the main session, from checking the plan against the code
1. **Task 1** also fixes compile errors caused by the optional `DrinkTemplate.events`, not only by the two removed fields. Until Task 2 the backup format stays as it is.
2. **Hidden types are normalized on reading too.** An imported value `cognac` reads as `brandy`, and showing Brandy again removes both. Otherwise a type could stay hidden with no switch to bring it back.
   An imported value that contains a comma is split.
3. **Task 3** may touch every `switch` over `DrinkFormSource` and `AddDrinkRoute` as far as needed to compile (`AddDrinkDraft`). The behaviour of a template there comes with Task 6.
4. **Wave 2:** the UI tests of Task 5 that open Add Drink need the code of Task 4. The agent of Task 5 writes them; they run after Task 4 is merged into its branch and before Task 5 is merged.
5. **Icon names:** the spoken names of the template icons are missing in the table of strings. The main session adds them to the catalog before wave 2.
