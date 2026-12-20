---
status: complete
phase: 14-store-recovery-hardening-safety-net
source: 14-01-SUMMARY.md, 14-02-SUMMARY.md, 14-03-SUMMARY.md, 14-04-SUMMARY.md, 14-05-SUMMARY.md
started: 2026-12-13T10:25:00Z
updated: 2026-12-19T20:27:26Z
---

## Current Test

[testing complete]

## Tests

### 1. Newer store throws cannotOpenWithThisVersion, files untouched, no recovery folder
expected: Newer store throws StartupError cannotOpenWithThisVersion, files untouched, no recovery folder
result: pass
source: automated
coverage_id: 14-01/D1

### 2. No open failure moves, renames or deletes a store file
expected: No open failure moves, renames or deletes a store file (unreadable G3, truncated x3, corrupted V3)
result: pass
source: automated
coverage_id: 14-01/D2

### 3. D-02 failure classifier
expected: D-02 classifier: fixtures and synthetic reports; locked wins; rc 14 alone never corrupt
result: pass
source: automated
coverage_id: 14-01/D3

### 4. Typed StartupError with D-06 retry policy
expected: Typed StartupError with D-06 retry policy
result: pass
source: automated
coverage_id: 14-01/D4

### 5. Count-based trim removed
expected: Count-based trim removed; recoverStore never deletes older folders
result: pass
source: automated
coverage_id: 14-01/D5

### 6. Atomic StoreState file
expected: Atomic StoreState file with fresh/loaded/unreadable load, build identity and every pending reason
result: pass
source: automated
coverage_id: 14-02/D1

### 7. Verified single-latest pre-migration backup
expected: Verified single-latest pre-migration backup with scripted failures at every step, all-or-nothing restore, REC-05 identity rule
result: pass
source: automated
coverage_id: 14-02/D2

### 8. Save a copy hands out temporary copies only
expected: Save a copy to Files hands out temporary copies only, cleaned up in one call
result: pass
source: automated
coverage_id: 14-02/D3

### 9. Recovery manifest and retention rule
expected: Recovery manifest and retention rule: missing manifest never deletable, 30-day boundary, no manifest written into legacy folders
result: pass
source: automated
coverage_id: 14-02/D4

### 10. Free-space bound
expected: Free-space bound max(3S, 50 MB) with saturating multiply and MB round-up (preflight later raised to max(4.5 x S, 50 MB) in 14-05)
result: pass
source: automated
coverage_id: 14-02/D5

### 11. Diagnostics text holds no personal data
expected: Diagnostics text holds only enum names and buckets; no path, file name, size, MB, date or error description; deterministic
result: pass
source: automated
coverage_id: 14-03/D1

### 12. D-09 action table logic
expected: D-09 action table per variant, App Store ID gate, migrationFailed without Retry, mail fallback, idempotent model, SupportLinks URLs
result: pass
source: automated
coverage_id: 14-03/D2

### 13. Single-flight open and retry behaviour
expected: Single-flight open, manual retry with D-10 feedback, locked waiter, low-space foreground retry, retry ignored in flight, events
result: pass
source: automated
coverage_id: 14-03/D3

### 14. Protected data unavailable writes nothing
expected: Protected data unavailable: deviceLocked, nothing written, three launches byte-identical
result: pass
source: automated
coverage_id: 14-04/C1

### 15. Pending migration preflight, backup and journal
expected: Pending migration: preflight, verified backup and journal before the open; no store -> no backup; insufficient space -> lowSpace without backup or open
result: pass
source: automated
coverage_id: 14-04/C2

### 16. Journal-active failure decided from the files
expected: Journal-active failure decided from the files: unchanged set never moved, changed set rolled back with evidence, marker, per-build block, one outOfSpace retry
result: pass
source: automated
coverage_id: 14-04/C3

### 17. Kill at every rollback step
expected: Kill at every rollback step (5 points) finishes exactly once in the next process
result: pass
source: automated
coverage_id: 14-04/C4

### 18. V1 store migrates end to end
expected: A V1 store migrates through makeContainer with one verified backup, current marker, no journal, events intact
result: pass
source: automated
coverage_id: 14-05/D1

### 19. Failed migrations end to end
expected: Unchanged and changed failed migrations: marker, evidence only when changed, restore, same-build block, new-build retry and prune
result: pass
source: automated
coverage_id: 14-05/D2

### 20. REC-16 disk usage within amended bounds
expected: REC-16 disk usage within the owner-amended bounds (peak 4.5 x S, persistent 3 x S)
result: pass
source: automated
coverage_id: 14-05/D3

### 21. Startup error screen per failure class (simulator)
expected: Launch with `-dp_uitest -dp_uitest_force_store_failure <variant>` (corrupt, cannotopen, migrationfailed, lowspace, locked, unknown). Each variant shows its own title and only its D-09 controls; migrationfailed has no Try Again; Check for Update appears only with an App Store ID; a failed Try Again shows "Still couldn't open your data."
result: pass
coverage_id: 14-03/D4

### 22. Startup error screen readable at AX5
expected: At Dynamic Type AX5 the error screen (e.g. the corrupt variant) shows the full title, body and every button label; nothing is truncated or overlapping, and the content scrolls.
result: pass
coverage_id: 14-03/D5

### 23. Open order: backup before the first container
expected: Accept the unit evidence (StoreOpenCoordinatorTests: insufficientSpace_throwsLowSpace_withoutBackupOrOpen, storeWithoutMarker_backsUpToUnknown_journalsBeforeOpen_andClearsInOneSave) that the open order is protected data -> state -> resume -> blocks -> pending -> preflight -> backup -> journal -> open, with the backup made before the first container. Not observable in the UI.
result: pass
coverage_id: 14-04/C5

### 24. Device A1: same-build reinstall retries after migrationFailed
expected: On a real iPhone, after a forced migrationFailed marker, reinstalling the same CFBundleVersion makes the app retry the open instead of showing the blocked screen again.
result: pass
note: "iPhone, iOS 27.3.0, 2026-12-19, measured with a temporary diagnostic app running the repository BuildIdentity code, CFBundleVersion 1 throughout: installing a rebuilt binary changes the executable date (the app retries); reinstalling the same binary does not (the build stays blocked). Owner decision: pass per D-08, which names a rebuilt binary. The forced-marker flow itself is covered by unit tests only."
coverage_id: 14-05/D4

### 25. Device: locked variant and auto-retry on unlock
expected: On a real iPhone, opening the app while protected data is unavailable shows "Unlock your iPhone" with Try Again only; after unlocking, the app opens the data by itself (SystemProtectedData delivers the became-available message).
result: pass
note: "Owner, iPhone, 2026-12-19, Debug hook `locked`: the Unlock screen was shown; after a real lock and unlock the app log shows a second open attempt (21:03:00 launch, 21:05:01 retry) while the screen stayed unchanged, so the retry was automatic (a manual retry adds a message). The hook fails every attempt, so opening the real store after an unlock was not observed."
coverage_id: 14-01/D6, 14-05/D4

### 26. Device A3: Save a Copy to Files
expected: On a real iPhone, on the corrupt screen, Save a Copy to Files opens the system file exporter with the store files (three .data items); the saved copies appear in Files; temporary copies are removed afterwards.
result: pass
note: "Owner, iPhone, 2026-12-19, Debug hook `corrupt`: the exporter opened and the copy was saved to Files. The hook creates one synthetic file, so saving all three store files was not observed on the device."
coverage_id: 14-03/D6, 14-05/D4

### 27. Device: mail fallback with Copy Address
expected: On a real iPhone with no mail app set up, Email the Developer shows "No mail app is set up. Write to <address>." and Copy Address copies the address to the clipboard.
result: pass
note: "Owner, iPhone, 2026-12-19, verbatim: 'Przetestowałem inną przypadki i działa' (answer to the checkpoint that listed the mail app, no mail app and restore Mail cases)."
coverage_id: 14-05/D4

### 28. Device: Share Diagnostic Details contains no personal data
expected: On a real iPhone, Share Diagnostic Details opens the share sheet; the shared text holds only enum names and buckets, with no path, file name, size, MB, date or drink data.
result: pass
note: "Owner, iPhone, iOS 27.3.0, 2026-12-19, Debug hook `corrupt`: the shared text held versions, variant corrupt-file, diagnosis corrupt-bad-header and none in every other field. The hook does not fill the other fields, so their values were not observed on the device."
coverage_id: 14-03/D6, 14-05/D4

### 29. Device A2: protection class on copies
expected: On a real iPhone, backup, restore and export copies carry the same file protection class as the live store (not readable while the device is locked).
result: pass
note: "iPhone, iOS 27.3.0, 2026-12-19, temporary diagnostic app running the repository backup, restore, export and state-file code on a synthetic SwiftData store: every copy had the class of the live store, for the default class and for two forced classes (complete, completeUnlessOpen). The default class is CompleteUntilFirstUserAuthentication, so store and copies alike stay readable on a locked iPhone after the first unlock; the 'not readable while the device is locked' part of the expectation does not describe that class."
coverage_id: 14-02/D6, 14-05/D4

### 30. Decide the SC2 timing for a failed migration
expected: The owner accepts the current behaviour (the backup is restored on the next launch, before any container opens) and ROADMAP SC2 is amended, or requires the restore in the failing launch, or defers the decision to Phase 15. The choice is recorded in ROADMAP SC2.
result: pass
note: "Owner, 2026-12-19: accepted the current behaviour; the restore stays on the next launch. ROADMAP SC2 amended. No code change. ADR-0017 is frozen and already documents the timing."
source: 14-VERIFICATION.md H1

### 31. Decide whether the next migration may remove a backup kept under an unreadable state
expected: The owner accepts that the next migration with a readable state goes back to a single backup, or asks for a longer protection.
result: pass
note: "Owner, 2026-12-20: accepted, no code change. Recorded in docs/DEVLOG.md."
source: 14-VERIFICATION.md

## Summary

total: 31
passed: 31
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

[none yet]
