# 0056 — Retrospective

**Completed**: 2026-12-29

## What went well
- The rules came first as pure functions, then the draft, then the views. The reviews of the four tasks and of the whole change found nothing
  critical or important.
- An enum for the source of the form made "searched name and past drink at once" impossible.
- The accessibility tests were run against views broken on purpose. That showed that the first version of six audits proved nothing.

## What went wrong / surprises
- `performAccessibilityAudit` reports nothing about the list while a search is active. The audits open the sheet with the phrase already in the
  field instead, through a Debug-only launch argument that the plan did not have.
- The plan asked for an assertion that could never fail (no `addDrink.searchEmpty`, an id that the same task removed). The review found it.
- The offer first compared the name of every event, not every distinct name. Only the review of the whole change measured it.

## Decisions made during execution
- `HistoryDrinkMatches.make` has no default for the query, so a caller cannot forget it.
- `blocksSwipeToClose` stays on the type screen, although the list below already blocks the swipe.
- Left as they are: one extra question on closing when an earlier name equals the shown one; an older name lost after a long, contrived sequence;
  the row order under a Turkish locale; a short type row written twice.
- All others are in `execution.md`.

## Leftover open questions
- The full suite was not run; proposed to the owner.
- Older than this plan: a name typed on a type is lost without a question when the user then opens a past drink and only adds a space to its name,
  or changes it and puts it back on the next visit.
- Not part of this plan: the Release build fails since `b6bae987`, so this change was not built in Release either.
