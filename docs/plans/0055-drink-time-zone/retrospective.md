# 0055 — Retrospective

**Completed**: 2026-12-25

## What went well
- One Domain function gives the day of a drink, and every screen uses it.
- Part 1 fixed the broken screens without a schema change and could have shipped alone.
- The migration was measured before it was chosen, including runs killed in the middle.
- The final review read the plan as a whole and found the 8-day window, which the reviews of the single tasks had missed.

## What went wrong / surprises
- Two tests of `TimeZoneChangeUITests` stayed red for two tasks. Tasks 5 and 6 changed what they check, but did not run the class. Task 7 found it by
  chance, with a run before its first change. A task has to run the UI class of the screens it changes.
- As a reaction, Task 8 planned 28 UI classes, one per run. That was far too much, and the owner stopped it. Twelve classes were never run. The size of a UI
  run has to be proposed to the owner first.
- "The rolling amounts count it at once" was in the design, but not where the window ends. The tests used one drink, so its length never mattered.
- `TZ` sets only the zone, not the clock, so the owner cannot check rows 4 to 8 of the list on any day.

## Decisions made during execution
- The defaults for Q1 to Q7 were used; Q5 makes the Phase 17 index `SchemaV7`.
- The 7-day and 30-day window ends at the last shown day (owner, 2026-12-25).
- Add Drink left open during a flight gets the zone at saving; documented, not fixed.
- All others are in `execution.md` and ADR 0022.

## Leftover open questions
- ADR 0022 is Proposed, and the list of cases waits for the owner's check by hand.
- The first device build with `SchemaV6` needs the owner's approval; it is one-way.
- Before CloudKit sync: a synced record without a zone would read as Berlin (`.claude/context/open-questions.md`).
- The full suite and twelve UI classes were not run.
