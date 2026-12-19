# 0054 — Retrospective

**Outcome:** 0 % and low-alcohol drinks can be logged with one tap, are labelled in History, stay out of Apple Health at 0 %, and
are counted apart in Your Drinks.

## What went well
- One Domain rule answers for the form, History, Health and Insights, so they cannot disagree about a strength.
- The 17 default strengths were pinned before the range changed, so the change could not move one unnoticed.
- A test compares the whole report with and without 0 % drinks, which covers every other figure at once.

## What went wrong / surprises
- With 0 % on the grid, a precision change could turn 0.1 % into 0 %. The plan did not see it; a test did.
- The accessibility audit reports a text that is pushed off the screen as `dynamicType`. This cost most of the audit time.
- The new UI tests were written after the code and never seen red.

## Decisions made during execution
See `execution.md`.

## Leftover open questions
In `.claude/context/open-questions.md`: the Edit Drink audit exemption, the History day header, and equal-looking rows on the card.
