---
phase: 15-store-recovery-restore-and-surfacing
plan: 05
subsystem: persistence, ui
tags: [swiftui, swiftdata, recovery, delete, healthkit, onboarding]

requires:
  - phase: 15-store-recovery-restore-and-surfacing
    provides: RecoveredDataModel (15-03), the card on Today and the Apple Health question (15-04), screens without a profile (15-02)
provides:
  - Delete Data… with two scopes, Delete Drinks Only and Delete Drinks and Profile
  - A delete that also removes recovered copies, pre-migration backups and old backup files, and reports what remains
  - Setup that starts again in the same session after the profile is deleted
  - Restore of a copy whose rows share one uuid (ADR 0019)
affects: [15.1]

plan_head_before: 3644a865d6727c30e9842ae9b67573667ae16692

key-decisions:
  - "The store is saved first; the onboarding flag and the folders follow, so a failed delete changes no app data"
  - "Delete Drinks Only keeps the profile and the settings (ADR 0020, changes D-19)"
  - "The question is an alert with a visible Cancel, not a confirmation dialog (owner)"
  - "The restore was rehearsed with a real pre-migration backup, because no real recovered copy exists (D-21, D-23)"

requirements-completed: [REC-13, REC-14]

completed: 2026-12-23
status: complete
---

# Phase 15 Plan 05: Complete Delete and Acceptance Summary

**Delete Data… removes the drinks with every copy, backup and Apple Health sample, keeps or deletes the profile as the user chooses, and says what
remains. The restore was rehearsed with 218 real drinks, and the owner accepted the new build on the iPhone.**

Details, red evidence, coverage, deviations and sources are in `15-05-NOTES.md`. The design of the two scopes is in `15-05-DELETE-SCOPE.md`.

## Results

| Task | Result |
|------|--------|
| 1 and 2, complete delete and setup | Done, `924ae925`. Later changed to two scopes: `45c372a9`, `4c9f0763`, `20d21f56`, `3347dddc` |
| 3, docs and ADRs | Done. ADR 0018, 0019 and 0020 are Accepted |
| Independent review of the phase | Five important findings, all fixed (`1d59b36a`) |
| 4, rehearsal | Passed, first with synthetic data, then with the real pre-migration backup |
| 5, iPhone | Accepted by the owner on 2026-12-23 |

## Task 4: rehearsal with the real backup

It ran in a separate test app on the owner's iPhone, with the owner's agreement, and not on a simulator as planned. The real app was not used.

- First visit: 218 drinks, 218 new, 0 already in the app. Restore: 218 added, 0 skipped.
- After 2 drinks were deleted: 2 new, 216 already in the app. Restore: 2 added, 216 skipped.
- The files of the copy did not change. The test app, the simulator and all working copies are removed.

## Task 5: the iPhone

- The new build was installed over the existing app. The store had 219 drinks and 1 profile before and after, and passes the integrity check.
  Both builds use SchemaV5, so no migration ran.
- No recovered copy exists there, so there was nothing to restore. The owner checked the app and confirmed that it works.
- The container copy on the Mac is deleted, and the path is gone (D-22). It is not in the Trash.
- The pre-migration backup on the iPhone was not touched.

## Manual checks of the owner

The three amounts match the hand calculation (19.7 g, 13.0 g, 12.6 g), and the hero is still the focal point of Today with the card.

## Not verified

- The Apple Health question after a restore with real Apple Health: seen only on the simulator with the test store.
- A real copy that the app itself set aside after a failed migration. None exists.
- Delete Data… on an iPhone. The owner must not use it there: it removes real drinks.

## Tests in this close-out

No code changed after `3347dddc`, so no tests ran again. The last run of `DeleteAllDataUITests` is 17 of 17 green.

## Full suite

Not run yet. Recommended: the phase changed `Domain/`, all tabs and many test classes. The owner wants it after 15-05 and before the phase closes,
and is asked again right before the run.

## Open before the phase closes

The list is in `deferred-items.md`, "Before Phase 15 closes". The handoff file `15-05-HANDOFF.md` is deleted; older notes still name it.
