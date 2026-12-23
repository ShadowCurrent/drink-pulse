# 15-05 handoff: what is left before Phase 15 closes

Written 2026-12-23, when the owner paused the work. Delete this file when 15-05 is complete. Results so far: `15-05-NOTES.md`.

## State

- Tasks 1 to 3 of 15-05, the independent review of the whole phase and its fixes are done.
- The delete with a choice of scope came after them (plan `15-05-DELETE-SCOPE.md`, results in `15-05-NOTES.md`), with its own review.
- Local commits on `gsd/v1.5-reliability-hardening`, nothing pushed. REC-13 and REC-14 are open. `15-05-SUMMARY.md` does not exist on purpose.
- **Open for the delete with a choice of scope:** run `DeleteAllDataUITests` (17 tests, about 12 minutes) with the new success message, write the
  result into `15-05-NOTES.md`, then push (the owner asked for it on 2026-12-23; nothing is pushed yet).
- Nothing of Task 4 has started: no rehearsal simulator exists, and the owner's container was not opened in this session.
- The owner postponed the manual checks below. None is done.

## 1. Manual checks of the owner (remind the owner before Task 4)

1. By hand: 500 ml 5 % = 19.7 g, 330 ml 5 % = 13.0 g, 40 ml 40 % = 12.6 g.
2. Today, Insights and Settings without a profile: `-dp_uitest YES -dp_onboarding_done YES -dp_uitest_no_profile YES`.
3. Preview, summary and unreadable copy: `-dp_uitest YES -dp_onboarding_done YES -dp_uitest_recovery readable` (then `unreadable`).
4. Today with the card in Light and Dark, is the hero still the focal point: the arguments of 3, also `several`. With
   `-dp_health_write_enabled YES` the Apple Health question shows after a restore.
5. Delete Data… in Settings, with the arguments of 3 and `-dp_health_write_enabled YES`, on the simulator only:
   - The question and its text, in Light and Dark and at a large text size. Cancel is below both options; at the largest size
     you reach it by scrolling the buttons.
   - Delete Drinks Only: you stay in Settings, the profile is there, History is empty, no card on Today. The alert "Drinks Deleted" confirms it.
   - Delete Drinks and Profile: setup starts.
   - The text table in `15-05-DELETE-SCOPE.md` (progress, failure and the three alerts about what remains).

## 2. Task 4: rehearsal, with the owner (changes to the plan)

The owner has no real recovered copy and no second phone, so a **pre-migration backup** from the container is placed as a recovered copy.

- Do not copy the store of the container. The backup has 218 drinks and the store 219, and nothing in the backup is new for that store. Use a
  separate simulator "DrinkPulse Rehearsal" with an empty store, and place only the copy.
- First read `RecoveredCopyCatalog` and `RecoveryManifest` for the folder name and manifest that a copy needs. Hint, from the test fixtures only: a
  folder like `2026-11-09T10-00-00Z-0000000a` with `default.store` (and its `-wal`, `-shm`), and no manifest is needed.
- **Practise with synthetic data first.** Use the real copy only when that works.
- Expected: Drinks 218, New Drinks 218, Already in the App 0. After Restore: Added 218, Skipped 0. Second visit: 0 new. Then the owner deletes 2
  drinks in History and opens the copy again: New Drinks 2, Already in the App 216.
- Only the owner looks at the screens. No screenshot and no UI hierarchy of that simulator, and no reading of drinks. Counts are allowed.
- Work on a working copy only. Delete it and the simulator after the rehearsal, also after an error. `git status` must show no new file.
- A wrong number or a crash: stop, reproduce it with a failing synthetic test, fix, repeat.
- The container holds real health data. **Ask the owner for its path.** Never write the path or any data into the repo, a commit or a log, and
  never give them to a subagent.

## 3. Task 5: iPhone, by the owner (changes to the plan)

There is nothing to restore there, so skip the steps about the card, Restore and the Health question.

1. The owner runs Export All Data first, then installs the new build over the existing app.
2. The owner checks that the app works normally and shows no recovery card.
3. **Remind the owner not to use Delete Data… on the iPhone, neither option.** Both remove all drinks, the samples in Apple Health, the copies
   and the backups. Delete Drinks Only keeps nothing but the profile and the settings.
4. After the acceptance the owner deletes the container from the Mac, also from the Trash. Then check that the path is gone.
5. Only then tick REC-13 and REC-14, and write `15-05-SUMMARY.md` from `15-05-NOTES.md`.

## 4. After 15-05, before the phase closes

- **Accessibility exemptions, a separate task.** The owner accepts none of them: D11-31 on Today without a profile, `dynamicType`, findings
  without an element at AX5, the accent in Dark. Find the causes. The fix of the accent is outside of the phase (existing todo on contrast, with
  "Set Up Profile", 4.28:1 in Light and 2.95:1 in Dark), so ask the owner what happens with that one exemption at the close.
- **Live store with one shared `uuid`:** check with a test whether `StoreOpenCoordinator` protects it from `RecordDeduplicator` after an
  interrupted first migration (`deferred-items.md`). If not, it is a data-loss bug.
- **`NoProfileUITests/test_noProfile_accessibilityAudit_ax5` is red** (contrast): on 2026-12-23 three runs named "Calories" and "Drinks". One
  run on `3d3f2888`, before the delete with a choice of scope, named only "Calories". That work changed nothing on Today. It belongs to the task on the exemptions above.
- Two minor review findings stay open in `deferred-items.md`: backups left by a crash between two steps, and the text for low storage.
- **Full suite:** recommended (`Domain/`, all tabs, many test classes). The owner wants it after 15-05 and before the close. Ask again right
  before the run.
- Then the closing steps of `/gsd-execute-phase` for the phase: the wave hooks, the regression gate and the phase verification. None of them has run
  for wave 4.

## Working rules of the owner for this phase

- Chat in Polish, files in simple English. Opus 5.6, effort at most `high`, never `xhigh`.
- Executor on the main tree, no worktree. The one independent review of the phase is done. Tasks 4 and 5 are led by the main session.
- Xcode MCP lists the project twice: use the entry whose active destination is the iPhone 18 Pro simulator, not "Any iOS Device". Resolve the
  identifier at runtime. One UI test class per run, never the physical iPhone.
- `appintentsmetadataprocessor ... Metadata extraction skipped` and the 13 warnings in `HistorySegmentBarFitUITests.swift` are known.
- No AI attribution in commits. No push without permission for that push.
