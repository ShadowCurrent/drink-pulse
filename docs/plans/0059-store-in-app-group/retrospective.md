# 0059 — Retrospective

**Completed**: 2027-01-02, accepted by the owner on the iPhone

## What went well
- The store of the owner moved on the first launch: 3 files in 33 ms, comparison `equal`. Reading, saving and deleting on the locked iPhone work with the right protection class.
- A fresh reviewer per task and one for the whole branch found faults that only show between tasks, for example a check that repaired the protection class before it measured it.
- The app container was copied before the one-way step, and its store was checked.

## What went wrong / surprises
- `NSFileProtectionComplete` on the extension emptied the widget for half a second after every return to the Home Screen. No test and no review saw it; the owner did, on the first day (ADR 0026).
- The fix built in the simulator and not for the iPhone: the provisioning profile kept the old class, and only a device build checks profiles. The entry is removed, which means the same class.
- The owner's number of drinks was written into logs of a public repository and had to be taken out before the push.

## Accepted without a check (owner, 2027-01-02)
- A5: the two days of normal use were ended early, so a termination with `0xdead10cc` is not ruled out.
- A6: whether the store is in an iPhone backup. A7: the removal of the old store after three days.
- B1 to B5 were not reported one by one: memory with a long history, a restart, a real midnight, VoiceOver, and A4 again after the widget has read.
- The full suite was not run.

What matters before the App Store release is in `.claude/context/open-questions.md`.
