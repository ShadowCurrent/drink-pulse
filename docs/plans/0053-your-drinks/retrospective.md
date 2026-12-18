# 0053 — Retrospective

**Outcome:** Insights has a Your Drinks card and screen with twelve figures from the logged drinks. Guideline Comparison uses
the weekly limit and shows six guidelines.

## What went well
- Worked examples in the plan became the tests, so the owner can check the same numbers by hand.
- A hidden part is `nil` in the report, so the views hold no rules.

## What went wrong / surprises
- A raw string key was on screen while the UI tests were green, because the accessibility label covered it. Only the
  screenshots showed it. UI tests now also look for raw keys.
- An accessibility label longer than its visible text ("1×", "logged once") is reported as clipped text. One label for the
  whole row avoids it.
- The contrast audit is not reliable on a scrolled screen.

## Decisions made during execution
See `execution.md`.

## Leftover open questions
- Contrast of the lower cards is not measured.
- Alcohol-free drinks are a separate task (`.planning/todos/pending/2026-12-18-alcohol-free-drinks.md`).
