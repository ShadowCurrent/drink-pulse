# 0059 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2027-01-01 — Start: plan frozen, rulings before the first task

### Done
- Branch `plan-0059-store-in-app-group` from `gsd/v1.5-reliability-hardening` (`17744e06`), in the main checkout, because Xcode MCP builds that one.
- Agents as in the plan: Opus, effort high, one implementer at a time, a fresh reviewer after each task.

### Rulings of the main session, from checking the tasks against each other
1. **`StoreSchemaName` gets its own file** in `Domain/Persistence/Shared/`, because the file table names none and the rule is one concept per file.
2. **The receipt in Task 3.** The launch table needs to know whether a receipt exists, but `StoreMoveReceipt` comes in Task 4. Task 3 only asks whether a file exists at `receiptURL`; an unreadable receipt therefore counts as
   existing and blocks, which is the safe side. Task 4 writes it.
3. **The protection class in Task 2.** `StoreMover` has to set the class, but `FileProtection.apply` comes in Task 6. Task 2 adds the call that sets the class of one file; Task 6 builds on it.
4. **"Check on locked iPhone" moves from Task 5 to Task 6,** because the button needs the background task and `FileProtection.apply` of Task 6. The rest of `StoreStatusSection` stays in Task 5.
5. **Background task around asynchronous work (Task 6).** The wait for the lock is asynchronous and the background task has to begin before it, so `BackgroundTaskProviding` also needs an asynchronous form of `run`.

## 2027-01-01 — Task 1: location, lock and marker

### Done
- `StoreLocation`, `StoreLock`, `StoreReadyMarker` and `StoreSchemaName` in `Domain/Persistence/Shared/`, in the app and in the extension. Nothing calls them yet. Commits `7a0710e1`, `0c0a3298`, `329c8806`.
- `acquire` is `@concurrent`, because both targets run a nonisolated async function on the actor of the caller. A test blocks the main thread and fails without it.
- A cancelled wait throws `.busy`, and the lock may be free by then. A caller that shows "in use" checks `Task.isCancelled` first.

### Review
- The code had no finding that needed a change. One test did not prove its name: with the polling removed it still passed in about 96 % of the runs. It now keeps the lock for 0.3 s; with the polling removed it failed in 3 of 3 runs.
- The fix brought a compiler warning in a test file, which a build without the tests did not show. **From now on the check for warnings uses a build that includes the tests.**

### Rules for the later tasks
1. End the lock with `release()` in a `defer`. `deinit` can run before the end of the scope.
2. Nobody deletes `store.lock`, Delete Data included: two processes could then lock two different files.
3. An atomic write of the marker makes a new file, so Task 6 sets the protection class after each write.

### Verification
- iPhone 18 Pro simulator, iOS 27.3: the three classes 36 of 36, before that also with `StoreBootstrapTests`, `MigrationPlanTests` and `WidgetSummaryFileTests`. No compiler warnings in a build with the tests and the extension.
- Coverage 100 %, except two places that no test can reach: the brace after `while true` in `StoreLock`, and `return nil` in `StoreLocation.production()`, because the test host has both folders.

### Sources
- flock(2) and open(2) (man pages); `Mutex`, `ContinuousClock.sleep(until:tolerance:)`, `containerURL(forSecurityApplicationGroupIdentifier:)`, `Data.WritingOptions.atomic`, and "nonisolated(nonsending) By Default" in the build settings reference
  (Xcode documentation). The search results gave no iOS versions; all compile for iOS 27.0 without an availability check.

## 2027-01-01 — Task 2: `StoreMover`

### Done
- `StoreMover` in `Domain/Persistence/Move/`, and `FileProtection.setUntilFirstUnlock` for one file. Nothing calls them yet. Commits `3293fea8`, `50b56119`.

### Deviations from the plan, both towards more safety
1. `run()` looks for the target and the source before it removes leftovers, not after. Without a source, a leftover could be the last copy.
2. For the same reason neither the cleanup after an error nor `removeLeftovers()` deletes an incoming folder while no main file exists in the source or the target.

### Rulings
- An error after the rename (the last flush of the parent folder) is logged and does not fail the move. The app would otherwise open the old store although the new one is the truth.
- **For Task 4:** after a loss of power the rename may be gone if that flush failed. A receipt that says "moved" must therefore not reach the disk before the rename does; otherwise a complete old store ends in the blocking screen.
- **For Task 5:** `removeLeftovers()` gives no result and does nothing without a main file. Delete Data has to call it while a main file exists and has to check for remaining folders itself.

### Review
- No finding that loses a store or lets an incomplete one count. Three small ones were fixed (a wrong comment about errors, deviation 2, `errno` read too late).

### Verification
- iPhone 18 Pro simulator: `StoreMoverTests` and `FileProtectionTests`, 33 of 33. No compiler warnings in a build with the tests.
- The move is stopped before, during and after every operation that a clean run records, and a second time in the repair. After one stop a container is opened and every field compared; after two stops the bytes are compared.
- 11 deliberate errors in the code were each found by a test.
- Not proven: that the mover sets the protection class. The simulator does not keep it; the seam of Task 6 and check A4 on the iPhone cover it. Two fallbacks have no test: an unknown `errno`, and a failing `fsync` on a file system without `F_FULLFSYNC`.

### Sources
- `FileManager.moveItem(at:to:)`, `copyItem(at:to:)`, `FileProtectionType.completeUntilFirstUserAuthentication` (Xcode documentation); fsync(2) and fcntl(2) (`F_FULLFSYNC`), man pages.

## 2027-01-01 — Rulings before Task 3

The launch table leaves some cases open. Decided in favour of "never an empty store while data may exist":
1. An old store whose state file has a journal or a failure marker, or cannot be read, stays at the old place for this launch, also when its main file is away (an unfinished rollback).
2. `Store` without its main file and with an unreadable state file: blocking screen, nothing is changed.
3. No store in either place and no receipt, but an incoming folder with a main file: blocking screen, because that folder could be the last copy.
4. The marker is removed only under the lock. An ordinary launch leaves it and writes it only if it says something else, so that the widget does not blink.
5. While protected data is unavailable no place is decided at all.

## 2027-01-01 — Task 3: placement and the lock in the open pipeline

### Done
- `StorePlacement` decides the place and runs the move, `ExclusiveStoreAccess` holds the lock for one open and removes the marker, `StoreOpenPipeline` joins placement, lock, coordinator and marker. `makeOpen` only calls it.
- The coordinator refuses a backup, a migration, a restore and a rollback without exclusive access (`storeBusy`). New blocking screen "Your history is in use".
- **From here on the app moves the store at launch.** Commits `0bf7f33f` to `f479909f`.
- **Do not install this state:** until Task 4 writes receipts, a group that is missing after a move leads to the old store.

### The launch table as built
It differs from the frozen table in `plan.md` in these rows, each time towards "never an empty or an older store while another one may exist":

| Case | `plan.md` | As built |
|---|---|---|
| `Store` without its main file, no receipt | removed, decided again | only if the folder is empty. With a journal: the group, the coordinator goes on. With any other content, or not listable: blocking screen |
| No `Store`, state file at the old place without a main file | new installation | a rollback goes on; a journal or failure marker reaches the coordinator, which blocks; everything else: blocking screen |
| No store anywhere, an incoming folder with a main file | new installation | blocking screen |

This also changes rulings 1 and 2 of the entry before Task 3. The reason is the same for all: the app writes the state file only for a store that existed.

### Further decisions
- The marker cannot be removed and there is an old store: the app opens the old one (ADR 0025, decision 6). Without one: blocking screen.
- The coordinator blocks when a journal or a failure marker names a store that is not there. Before, it opened an empty one.
- Without an old store, everything waits 5 s for the lock; 2 s apply only while the old store is an alternative.
- The first open runs in a task of its own, because a wait for the lock that SwiftUI cancels would look like a store in use.
- `productionConfiguration(schema:url:)` keeps `cloudKitDatabase: .automatic`, the value that the old call had by default. A test pins it.
- `StoreBootstrap.makeContainer` had no caller in the app any more and moved into the test helpers.

### Review
- No Critical or Important finding. Nine small ones: seven are fixed. The lost return to the foreground during an open goes to Task 6, diagnostics that tell the causes apart go to Task 5.
- Three tests for the marker could not show that the marker stopped the work; they now lock only the marker itself.

### Verification
- iPhone 18 Pro simulator: all 17 classes around the open, 279 tests in 582 runs, 0 failed. No compiler warnings in a build with the tests. `StorePlacement` and `ExclusiveStoreAccess` at 100 %.
- The app itself, started by the tests, moved its own store in the simulator. The old files are still there.
- The new screen has no UI test yet (Task 6).

### Sources
- SwiftData `ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)` (Xcode documentation): `cloudKitDatabase` is `.automatic` by default.

## 2027-01-01 — Task 4: receipt, confirmation, end of the old store

### Done
- `StoreMoveReceipt`, `OldStoreRetention` (the pure rule), `StoreFingerprint`, `StoreRecordCounts` and `StoreMoveFollowUp`, which the pipeline calls before and after the open. Commits `e696b296`, `7b731258`, `3edec53f`, `b41e27c4`.
- The receipt has more fields than the plan: the result of the comparison, `removalStartedAt` and `copyFolderName`. They let the next launch finish a removal or a copy that was cut off.

### How it differs from the plan
1. **Counts are read after the rename, not before it.** One place makes the receipt, also after a kill. This needs proof that the old store is still the one that moved: the old main file and `-wal` are compared byte by byte with the new ones before the
   first open. If they differ, an older build was there in between, and the old store becomes a recovered copy.
2. **The receipt is written only after the rename was forced to disk.** Otherwise a loss of power could leave a receipt without a store, and the app would block.
3. **The comparison counts only while nobody has used the new store.** If its result could not be saved, a later launch stores "unreadable" and the old store stays until Delete Data. The price: a kill between a migration at the new place and the saved
   result keeps the old store for good. On the iPhone of the owner no migration is pending.

### Found and fixed in older code
- `StoreBootstrap.recoverStore`: when a move failed after the file had arrived, the cleanup could delete the folder with the main file in it. It now removes only an empty folder. The rollback of a failed migration uses it too.

### Review
- One Important finding, caused by a ruling of the main session: without the byte comparison, a drink edited in an older build before the receipt existed would have been deleted after 3 days. Fixed as in point 1. Four small findings fixed.

### Disk, 3000 drinks, move and failing migration
| | Measured | Bound |
|---|---|---|
| Peak | 5.38 to 5.39 x | 5.5 x |
| Persistent | 3.57 x | 4.0 x |

Little room is left at the peak. A task that adds a copy has to measure again.

### Verification
- iPhone 18 Pro simulator: 26 classes, 439 tests in 846 runs, 0 failed. No compiler warnings in a build with the tests. New files at 100 %. 18 deliberate errors in the code were each found.
- Xcode MCP ended several runs with an unknown outcome or a result bundle without some of the cases. **The proof is the case list in the bundle, compared with the sources,** not the count and not the presence of `Info.plist`.

### Known limits
- A kill while the old store moves into the recovered copies, between main file and `-wal`, followed by a start of an older build: drinks that were only in that `-wal` are lost. Both have to happen within milliseconds and with an old build.
- Restoring an iPhone backup can change file times. The old store then becomes a recovered copy without need.

### Open, before the release
- `PrivacyInfo.xcprivacy` probably needs the file time reason `C617.1`, and an entry for free disk space, which was missing before this plan. Task 9 checks it on developer.apple.com.

### Sources
- lstat(2), rmdir(2) (man pages); `sqlite3_busy_timeout` (SQLite); `NSPrivacyAccessedAPITypes` (Xcode documentation, which does not list the reasons).

## 2027-01-01 — Task 5: the places that assume the old location (fix round open)

### Done
- Delete Data removes the old store, confirmed or not, and folders of interrupted moves (`OldStoreRemoval`), only when the open container is the one in the group. The result is read from the disk and goes into `copiesRemain`.
- `StoreStatusSection` in Settings > Developer (Debug only). The startup diagnostics name the step where a launch stopped. Tests for backups, restore and `StoreCopyExport` with the store in the group.
- Commits `c22e90ea`, `6c588501`, `47044af7`, `998edf04`, `f4a96639`, `5b3035f3`. The list of search hits is in the report of the task, `.superpowers/sdd/plan/task-5-report.md` (not in git), and still has to be copied here.

### Found and fixed: a defect of Task 4
- A new installation never got a receipt, because iOS does not create `Library/Application Support` and the write failed. A store lost later would have looked like a new installation. The fixtures always created the folder, so no test and no review saw it.
  Fixed in `5b3035f3` with a whole-launch test; checked on a new simulator.

### Review
Approved, no Critical or Important finding. Five small ones are **not fixed yet**:
1. `OldStoreRetention.swift:25`: Delete Data is killed after it wrote its intent, and the old store was not confirmed: the next launch keeps it for good. Return `remove` for `isRemoving` before the check of the comparison, with a launch test.
2. `OldStoreRemoval.swift:105`: without a receipt there is no intent, so after a kill the deleted drinks can come back as a recovered copy. Write a receipt with the intent.
3. `OldStoreRemoval.swift:36`: with the live store at the old place, a store in the group is not reported as a remaining copy. No launch reaches this.
4. `OldStoreRemovalTests.swift:183`: also test `/private/var`, percent encoding and a directory hint.
5. `StoreStatus.swift:5,23,32`: "gone" ignores the state file, and the comment "changes nothing" is not exact (`-shm`).

### Verification
- iPhone 18 Pro simulator: 517 test functions including `DeleteAllDataUITests`, and after the last fix 187 in 7 classes, 0 failed; case lists compared with the sources. No compiler warnings in Debug with tests; the Release build is clean too (CLI, because Xcode MCP has no Release build).

## 2027-01-02 — Task 5: the five findings of the review

### Done
1. A removal that Delete Data started is finished by the next launch, also without a confirmation. A store that somebody changed in between still becomes a recovered copy.
2. Without a receipt, Delete Data writes one with its intent before the first file goes, and forces the App Group to disk before that, so that a receipt never exists without its store.
3. With the live store at the old place, a store in the group counts as a remaining copy. It is reported, not deleted.
4. The comparison of the live URL is tested with dots, percent encoding, a directory hint and with and without `/private`. The code was right already.
5. The Developer status counts the state file as part of the old store, and its comment is exact.

- Nine cases failed before the change, each for the expected reason. After it the six classes around it pass, 263 runs, with a new whole-launch test for finding 1.

### Search of Task 5, copied from its report
`default.store`, `applicationSupportDirectory`, `groupContainer` and `storeURL` in the app, the widget and the tests. The widget and the UI tests have no hit. Nothing had to change: the gap was a missing call in Delete Data, not a wrong path.

| Hit | Verdict |
|---|---|
| `StoreLocation` | right: the one definition of both places |
| `StoreOpenPipeline` | right: the old place without an App Group |
| `PreMigrationBackup`, `StoreBootstrap` | right: backups and copies stay in the app container, tested |
| `RecoveredCopyCatalog` | right: a file name inside a copy folder |
| `UITestSeed*`, `StartupErrorView+Previews` | right: temporary folders and preview data |
| `Move/*`, `StoreOpenCoordinator*`, `StoreOpenEnvironment`, `StoreRollback`, `StoreProbe`, `StoreStateFile`, `StoreFileSet`, `QuiescentStoreReader` | right: the URL is passed in |
| `StartupError`, `ContainerLoader`, `StoreCopyExport` | right: the store that failed, tested for the group |
| `RecoveredCopyReader`, `RecoveredDataModel*` | right: the store inside a recovered copy |
| Tests | right: temporary folders, or they pin the two places |

## 2027-01-02 — Task 6: file protection, background tasks, UI test of the move; Stage A reviewed

### Done
- **Protection class.** Each successful open in the group ends with `FileProtection.apply`: folder, main file, `-wal`, `-shm`, state file, lock and marker get `completeUntilFirstUserAuthentication`.
- **Background tasks.** `BackgroundTaskProviding` in `Services/`. Every open runs inside one, begun before the wait for the lock and ended after its release. A second one covers the time from `.inactive` until 2 s after `.background`, and the first work of the shell.
- **Return to the foreground.** A return from the background while an open was running was lost. It now brings one more attempt.
- **Developer check.** "Check on Locked iPhone" in Settings > Developer waits 20 s and then reads the store (Debug only, for the one installation).
- **UI tests** over real files: `-dp_uitest_store_move <seed|keep|busy>` and `StoreMoveUITests` with the three cases of the plan, and a fourth for Delete Data with a restart.

### Rulings
- The protocol has only an asynchronous `run`, because all work under the lock is asynchronous. The plan showed a synchronous one.
- The class is applied only in the group, as the last step of an open, after the last atomic write, which makes a new file.
- No explicit save when the app goes to the background. SwiftData saves on its own around that moment, and the 2 s are for it. Apple does not document the exact moment.
- Delete Data has no background task of its own. A kill during it is covered by its intent.

### Real kills
- The Debug app on the iPhone 18 Pro simulator, with 3003 made-up drinks that were almost all only in the `-wal` (86 KB main file, 519 KB `-wal`). Each round restored the files, started the app, sent SIGKILL 0 to 80 ms after the lock file appeared, started it again and compared all rows of the three tables.
- **60 rounds with 90 kills (every second round had two in a row), 0 lost or changed rows.** The old store was unchanged after the kills of every round, no round left a folder of an interrupted move or made a recovered copy, and each ended with the comparison `equal`.
- State after the first kill: before the copy 3, during the copy 7, after the rename without a receipt 8, with a receipt but without a marker 13, complete 29. An earlier run of 8 rounds with kills at any moment of the launch had the same result.
- CLI (`simctl`), because Xcode MCP cannot kill a process at a chosen moment.

### Review of Stage A
Approved by a fresh reviewer, no Critical or Important finding. Three small ones, all fixed:
1. Delete Data removed the old store last. A process that ended before that left it without the intent. It is now the first removal after the save.
2. A shell that appears while the app is already in the background had no background task, because no change of the phase comes.
3. The UI test of Delete Data cleared another backup folder than the one its launch had written, so it did not check the backup.

**Accepted limit:** a process that ends between the save of Delete Data and the next statement still leaves the old store without the intent. Writing the intent before the save would be worse: a save that fails would then cost the old store.

### Sources
Xcode documentation, 2027-01-02: `beginBackgroundTask(withName:expirationHandler:)` and `endBackgroundTask(_:)` (UIKit, iOS 4), "Extending your app's background execution time" (begin early, one end for each begin), `ModelContext.autosaveEnabled` (SwiftData, iOS 17).

### Verification of Task 6
- iPhone 18 Pro simulator, 46 classes around the store, the launch and Delete Data, with `StoreMoveUITests`: 1054 runs, 1 failed. The cause was the first version of fix 2, which also refreshed the widget. Narrowed to the background task alone; after that the two shell classes and `DeleteAllDataUITests` passed, 40 runs, 0 failed.
  The case list of the large run was compared with the sources: nothing is missing.
- Each of the three fixes with unit tests (two for finding 2) failed before the change. Finding 3 is a correction of the test itself.
- Line coverage of the 13 changed app files: 97.6 %. `FileProtection` is at 62 % in that run: the simulator does not report a class, so its copy cannot run there. A test for the failure to set a class came after it.
- No compiler warnings in Debug with the tests and in Release (CLI: Xcode MCP has no Release build). The Release binary contains no launch argument or drink name of the new test hook.

**Full suite:** recommended, because shared persistence code changed. Waiting for the owner's choice.

## 2027-01-02 — The owner's choice on the full suite, and the start of Stage B

- **Full suite after Task 6: postponed by the owner to the end of the plan.** It is proposed again after Task 9.
- Tasks 7 to 9 run in one session, in the same way as Tasks 1 to 4. The owner checks the numbers in the widget by hand at the end, with a short instruction. No push and no installation on the iPhone.

### Rulings of the main session before Task 7
1. **`DrinksByDayReader.read` stays synchronous, as in the plan,** because `performExpiringActivity` runs a synchronous block and ends when that block returns. `StoreLock` therefore needs a wait that does not suspend.
2. **Periods are whole days in the calendar of the iPhone and end as in Your Drinks.** Last 30 Days is today and the 29 days before it; This Month and This Year start on their first day.
3. **What counts as a drink, a type and a weekend comes from the existing types,** not from a second copy of the rules. The calculation module does not change.

## 2027-01-02 — Task 7: the reader for the widget

### Done
- `DrinksByDayReader` with `DrinksByDayChoice`, `DrinksByDayResult` and `DrinksByDayTally` in `Domain/Widget/`, and a blocking wait in `StoreLock`. Commits `1b6c139e` to `25a80e40`. No change to the calculation module or the schema; the schema digest is the same.
- 19 files more in the exception set of the extension, none of them from `Features/`.
- Any doubt ends as "open the app" with a reason, never as a number.

### Decisions
- **A save of the app during a read.** The shared lock does not stop ordinary saves, and a save between two batches would skip or double a drink. `StoreChangeCheck` compares SQLite's `PRAGMA data_version` before and after the read. After a change the reader starts again once with a new container, then it gives up (`storeChanged`).
  Rejected: SwiftData history (its behaviour with `allowsSave: false` is not clear) and file dates (they can lag behind the `-wal`).
- **`read` cannot be called from async code** (`noasync`), because it blocks its thread.
- The reader looks for the end of the activity and for the time limit before it opens the store, before each batch and before it returns the number.

### The Mac ran out of memory
A test of this task caused it. In a run with an unfinished reader, three threads read without a pause and kept every outcome; the test process reached 27 GB. The tests now count outcomes, pause, and have limits for reads and time; the highest sampled value is 90 MB. The runs that were cut off do not count.

### Review
Approved, no Critical or Important finding; five small ones fixed and checked again. The reviewer also ran the reader in the simulator: no file of the store was open after it returned, also after a cancelled read and with a damaged file.
One small one is left for Task 8: a limit of 200 ms in two tests is too short for a busy Mac.

### Verification
- iPhone 18 Pro simulator: 27 classes, 286 cases, 0 failed; after the fixes 70 cases in the classes around the reader, and the parallel class 5 of 5 times. No compiler warnings in Debug with the tests and in Release; the Release build was not repeated after the fixes. New files at 100 %.
- 12 deliberate errors in the code: 11 were found at once. The second sort key had no visible effect, and a check of the sort order now pins it.

### Known limits
- A single fetch that hangs is not interrupted by the limit of 10 s.
- The parallel tests use threads in one process. The real extension, a locked iPhone and the memory limit stay for the checklist.

### Sources
Xcode documentation, 2027-01-02: `FetchDescriptor`, `ModelConfiguration` (`allowsSave`, `cloudKitDatabase`), "Syncing model data across a person's devices" (`autoreleasepool` ends a container), `ProcessInfo.performExpiringActivity(withReason:using:)`. Not Apple: sqlite.org, "PRAGMA data_version".
The search shows no availability; all compile for iOS 27.0 without a check.

### Rulings of the main session before Task 8
1. After `storeChanged` the widget waits a second and reads once more, because the user may be logging at that moment. The last number is not kept in a file: that would be a second copy of health data.
2. The intent lives only in the extension, so the app gets no entry in Siri or Shortcuts.
3. The first check by hand runs on a temporary simulator, so that the data on the usual one stays.

## 2027-01-02 — Task 8: the widget "Drinks by Day"

### Done
- A small widget with three choices (drinks, days, period), only in the extension and not in Siri or Shortcuts. It shows the choice, the number of drinks, the days and the period. Commits `b15fa7c1` to `e65367d6`.
- The read runs inside `performExpiringActivity`. Every order of its calls gives exactly one answer, and the block returns only after the store and the lock are free. After `storeChanged` it reads once more.
- New timeline at the next midnight, or after 15 minutes when there is no number. `StoreWidgetReloadService` reloads the widget after each save in the background, for a save in the foreground when the app leaves it, once when the app becomes active, and as the last step of Delete Data. The Today widget keeps its rules.
- Settings > Developer shows the result of the same reader for the default choice (Debug only).

### Found and fixed: an older fault of Delete Data (`5bd04a24`, not in the plan)
Deleting the profile makes the form shorter. The row with the button could leave the screen for a moment, and the alert about something that could not be removed closed with it. The app then stayed under "Deleting Data…" until the next launch. The deletion itself was complete.
It happened at the largest text size, also without the Debug sections. The alerts now belong to the form; their logic and texts are the same. A UI test failed before the change.
The alerts for import and export are on rows too. Nothing gets stuck there, but a message could close unseen. Not changed here; recorded in `CONCERNS.md`.

### Decisions
- At 0 drinks there is no line with the days.
- Text stops growing at XX Large. From the accessibility sizes on, the line with the days goes and the number grows. From 100 drinks on, the word moves to the last line ("drinks · Last 90 Days"). VoiceOver always says the whole sentence.
- A save in the background reloads without a delay, because the background time ends 2 s after the app has left. The price is one reload for each such save.
- The mapping of the intent to `DrinksByDayChoice` has no unit test, because App Intents stay out of the app. Two reviews read it, and the menus were checked by hand.

### Review
Approved, no Critical or Important finding. Seven small ones: five fixed, one accepted (the mapping), one recorded (import and export). A second round put the word "drinks" back where the number had no unit.

### Verification
- iPhone 18 Pro simulator: 179 unit test functions, `DrinksByDayUITests` 1 of 1, `DeleteAllDataUITests` 19 of 19, `StoreMoveUITests` 4 of 4, 0 failed. After round 2 the three classes around the texts again. No compiler warnings in Debug with the tests and in Release.
- `DrinksByDay*` in `Domain/` and the new service at 100 %. Eight deliberate errors were each found; two of them needed a stronger test first.
- By hand in the simulator: add, configure, two widgets side by side, log a beer ("1 drink, on 1 day"), delete the drinks (0), reinstalled and not opened ("Open DrinkPulse to update"). First read 80 ms, peak memory of the extension 18 to 21 MB with few drinks. **The limit of B4 in the checklist is 20 MB,** so this needs a look on the iPhone.
- Not checked: StandBy, spoken VoiceOver, a real midnight, a large history inside the extension.

### Sources
Xcode documentation, 2027-01-02: "Making a configurable widget", `AppIntentConfiguration`, `AppIntentTimelineProvider`, `WidgetConfigurationIntent`, `AppEnum`, `AppIntent.isDiscoverable`, `ProcessInfo.performExpiringActivity(withReason:using:)`, `ModelContext.didSave`, "Keeping a widget up to date",
"Presenting Alerts and Dialogs with Data Binding" (SwiftUI), HIG "Widgets". The search shows no availability; all compile for iOS 27.0 without a check.

## 2027-01-02 — Task 9: living docs, privacy manifest, coverage

### Done
- The living docs describe the store in the App Group, the lock, the reader and the widget. `AGENTS.md` states its store rules as in force. Commits `5db11d3f` to `54886009`.
- `PrivacyInfo.xcprivacy`: file times are declared with `C617.1` (`DDA9.1` was wrong), and free disk space with `E174.1` and `7D9E.1`. The extension uses no API of the list and needs no manifest.
- The plan stays in-progress until the checks on the iPhone are done, because they can still lead to a retreat. The retrospective comes after them.

### Review
Three Important findings, all in the docs, fixed and checked again: a wrong statement about what the user sees before sending diagnostics, a check on the locked iPhone that covers less than the docs said, and a second installation for plan 0058. The entries of the manifest are right.

### Open for the owner
1. **Saving on a locked iPhone has no check.** ADR 0025 requires it before the release, and A4 and B3 only read.
2. **The diagnostics hold values that come from the free disk space.** Apple wants such data to be shown to the user in the report. The app does not show the text before Share or Email. To decide before the App Store release; recommended: show it.
3. The rule about the lock in `AGENTS.md` is wider than the code: work on a store at the old place runs without the lock, because no widget reads there.

### Verification
- iPhone 18 Pro simulator: 88 classes around store, launch, widget, shell and Delete Data, 1019 unit test functions, 0 failed, the case list compared with the sources. No compiler warnings in Debug with the tests and in Release.
- Coverage of the changed files: `Services/` 100 %, `Domain/` 96.9 %. Below the target of 100 % because of older failure paths, preview data, and the protection class, which the simulator does not report. Of the lines of this branch only three are open: two in `FileProtection`, one in `StoreLock`.

### Sources
developer.apple.com, 2027-01-02: `NSPrivacyAccessedAPIType`, `NSPrivacyAccessedAPITypeReasons`, "Describing use of required reason API", "Adding a privacy manifest to your app or third-party SDK".

## 2027-01-02 — Review of the whole branch, its fixes, and the checklist to use

### Result
A fresh reviewer read the whole branch (`17744e06` to `de4467b6`). No Critical finding, and no realistic way to lose, hide or double a drink beyond the accepted limits. Four Important ones:

| # | Finding | Result |
|---|---|---|
| 1 | Setting the protection class on the open store could cancel SQLite's locks | **Wrong for iOS 27.3.** The warning of sqlite.org is about POSIX locks. Apple's library uses open file description locks (`F_OFD_SETLK`), which a close of another descriptor does not cancel. Measured on the Mac and in the simulator, read in the libraries of iOS 27.3 and 27.3.1, and confirmed by the reviewer. Not measured on an iPhone; 27.0 to 27.2 not examined |
| 2 | "Check on Locked iPhone" repaired the class before it was read | Fixed (`4ed2329f`): the check only measures. A launch logs a wrong class before its repair, and the Developer section shows it |
| 3 | Nothing tested a save on a locked iPhone | Fixed: on a locked iPhone the check saves one template, "Locked Check (delete me)", and deletes it again. Debug only, no drink is touched |
| 4 | A5 proves nothing when the app was started from Xcode | In the checklist below |

The fixes were reviewed again, without an open finding.

### Rulings of the main session
1. **The order of the protection class stays.** Setting it after the open also covers files that the open has made. To do before the App Store release: check iOS 27.0 to 27.2, or also set the class before the open.
2. **The save check uses the real store,** because only that answers the question of ADR 0025 for the app itself.
3. **Before the release, not now:** the alerts for import and export on rows, the text of the diagnostics before Share, a restore of an iPhone backup on a second iPhone.

### Checklist for the iPhone: changes to the one in `plan.md`
`plan.md` is frozen. Its table and its "Emergency order" stay valid; where they differ, this list wins.

**Before the installation**
1. Export a backup in the app and save it outside the iPhone. Write down the number of drinks, the newest and the oldest one, and the profile.
2. Also copy the app container to the Mac, with Xcode or `devicectl`. It is an exact copy and still helps after day 3. Delete it when all checks are done: it holds the whole history.
3. Install, stop the Xcode session, and **start the app from the Home Screen, for every check.** With the debugger of Xcode iOS does not suspend the app, and A5 would prove nothing. Read the log in Console.

**Changed checks**

| # | Change |
|---|---|
| A1 | The comparison must say `equal`. Look at it before you log a new drink. If a blocking screen appears: change nothing, do not delete the app, share the diagnostics |
| A4 | Tap "Check on Locked iPhone", lock within a few seconds, wait a minute, unlock. Passed only with "locked", a number of drinks, "save ok, delete ok" and three times `CompleteUntilFirstUserAuthentication`. "Wrong class at launch" names none of `default.store`, `-wal`, `-shm`. "not locked" or "save not tried": repeat. Then look for a leftover template in Settings > Drink List. Note the time: a crash report from that minute does not count for A5 |
| A5 | Also save right before locking the iPhone, not only before leaving the app |
| A7 (new) | After day 3 and two later launches: the old store is gone, Today offers no recovered copy, the number of drinks is right |
| Before B1 | Make a new export. The old store lacks everything since the move |
| B3 | Let the widget read once after the app was ended, then repeat A4 |
| B4 | Use This Year. The simulator already showed 18 to 21 MB with few drinks, so a little over 20 MB is a reason to look, not a fault |
| B5 | "Open DrinkPulse to update" for up to 15 minutes after the first unlock is no fault |

Do not try Delete Data on this iPhone.

### Verification of the fixes
iPhone 18 Pro simulator: 24 unit classes, 667 runs, `StoreMoveUITests` 5 of 5, `DeveloperMenuUITests` 2 of 2, 0 failed. No compiler warnings in Debug with the tests and in Release; the Release build contains nothing of the check.

### Sources
sqlite.org, "How To Corrupt An SQLite Database File", 2.2; fcntl(2) and getattrlist(2); `sys/fcntl.h` of the iOS 27.3 SDK; swift-foundation (`FileManager+Utilities.swift`, `FileManager+Files.swift`); Xcode documentation: `ModelContext.rollback()`, "Encrypting Your App's Files".

**Full suite:** recommended, because shared persistence code, the launch and the widget changed. The owner postponed it to the end of the plan; it waits for the choice now.

## 2027-01-02 — Decisions of the owner after the final review

1. **Full suite: not for now.** It stays recommended.
2. **The installation on the iPhone comes next.** The owner has a current backup.
3. **The app will show the text of the diagnostics before Share or Email,** before the App Store release. It is not part of the build for this installation, so that the reviewed code is what gets installed.
4. The rule about the lock in `AGENTS.md` now says "in the App Group".

## 2027-01-02, 14:31 — Installed on the iPhone of the owner (iOS 27.3.1)

- Debug build of `752aed14`, at the owner's request. Before it the app container was copied to the Mac, outside the repo: all drinks, 1 profile, no template, `integrity_check` ok, no journal and no failure marker. The build before had no App Group, so plan 0058 was not on this iPhone.
- **First launch:** moved 3 files in 33 ms, place App Group, receipt `moved`, comparison `equal` (drinks, templates, profile), container open after 130 ms. No error and no wrong protection class in the log.
- After the move the old main file and `-wal` are byte-identical to the copy made before the installation.
- The app was started with `devicectl` to read the log. For A5 it has to be started again from the Home Screen.

### The emergency order in `plan.md` has a gap
Step 2 says to copy the group container with Xcode or `devicectl`. **`devicectl` cannot do that:** it lists and copies only `Library` of an App Group ("outside the directories the container access policy allows"), and the store is in `Store/`. Not tried: Xcode itself. The ways that remain are an export in the app, the old store in the app container
until it is removed, the copy on the Mac, and a build that copies `Store` into the app container. For the same reason the new store could not be compared row by row from outside; the comparison of the app and A2 stand for it.

Open: A1 (look at the Developer section), A2 to A7, B1 to B5.

## 2027-01-02, 14:45 — iPhone: A1 passed

Screenshots of the owner: place App Group, origin moved, confirmed, comparison `equal`, both stores all drinks, 0 templates, 1 profile, marker `SchemaV7`, three times `CompleteUntilFirstUserAuthentication`, no wrong class at launch, lock wait 3 ms.
The Developer section counts 38 drinks on 22 days for the last 90 days. A separate count with SQL and Python on the copy of the Mac, without code of the app, gives the same. There was no 0 % drink in that period, so this does not test that rule.

## 2027-01-02, about 15:02 — iPhone: A4 passed

"locked, all drinks, save ok, delete ok", three times `CompleteUntilFirstUserAuthentication`, no wrong class at launch, and afterwards 0 templates, so nothing was left behind. The app reads and saves on the locked iPhone (ADR 0025, "To be confirmed", point 2), so far without a widget that reads beside it: B3 repeats the check with one.
A crash report from about this minute does not count for A5.

## 2027-01-02, afternoon — iPhone: A2 and A3 passed, A6 declined by the owner

- A2 and A3: the owner reports that both are right.
- **A6 is not done, by the owner's decision.** Whether the store in the App Group is part of an iPhone backup stays unknown. ADR 0025 names it as a condition before the release, so it stays open there.
- Observation of the owner: after the add button of the Today widget opened the app and the owner went back to the Home Screen, the widget showed its loading state without numbers for up to a second. Under investigation.

## 2027-01-02 — The empty widget after a return from the app: cause found, decision open

- **Seen by the owner:** after a tap on the Today widget and a return to the Home Screen the widget has no data for about half a second. Always, and only with our widget.
- **Cause:** the Data Protection entitlement of the extension (`NSFileProtectionComplete`, ADR 0024 and 0025). WidgetKit drops the content as soon as the widget leaves the screen
  (`PLACEHOLDER ... reasons: [timelineArchiveDataProtected], dropping protected content`) and loads it again on the return. Our timeline, the reload on activation and the file are not involved.
- **Measured on the iPhone 18 Pro simulator, iOS 27.3, large widget, three returns each, one line of the entitlement changed:**

  | Class | Content dropped | Empty widget visible |
  |---|---|---|
  | `NSFileProtectionComplete` (now) | 6 times (two widgets) | 2 of 3 returns, about 0.5 s |
  | `NSFileProtectionCompleteUnlessOpen` | 6 times | 2 of 3 returns |
  | `NSFileProtectionCompleteUntilFirstUserAuthentication` | never | never |

  The one return without it came after about 1 s in the app. The Calendar widget of Apple never dropped its content.
- **Ruled out:** the reload on activation (opened from the icon: reload, no empty widget), CPU load, a missing cached picture.
- **Not a fault in the data:** nothing is lost or wrong, it is only visible for a moment.
- **No fix yet.** Only the third class removes it, and it would show the amounts on a locked iPhone after the first unlock. That is a privacy decision of the owner and would need a new ADR. The entitlement is unchanged.
- Source: Apple, "Creating a widget extension", "Hide sensitive content".

## 2027-01-02 — The widgets keep their content (ADR 0026)

- **Owner's decision:** the default protection class of iOS for the widgets, without a setting. They first asked for a switch in Settings; the class is part of the signed build and cannot be switched while the app runs.
  Their reason: amounts only show on a locked iPhone if somebody puts a widget there.
- **Change:** one value in `DrinkPulseWidgets.entitlements`, now `NSFileProtectionCompleteUntilFirstUserAuthentication`. This replaces decision 14 of ADR 0025 and the sentence about the placeholder on a locked iPhone in `plan.md`.
- **Test:** `WidgetEntitlementsTests` reads the class from the built extension. It failed with `NSFileProtectionComplete` before the change. It cannot see the flash itself.
- **Measured with the final build** on the iPhone 18 Pro simulator, iOS 27.3: three returns to Drinks by Day and three to the large Today widget. WidgetKit dropped no content, and the recording shows no empty widget.
- 85 tests of the widget area passed, no compiler warnings. Full suite not run.
- **Open, only on an iPhone:** the return inside a stack, and what Today View and StandBy show while it is locked. B2 of the checklist expects a placeholder there; that no longer holds. Amounts are right now, and "Open DrinkPulse to update" can show if WidgetKit
  asks for new content while the iPhone is locked, because `widget-summary.json` keeps complete protection. B3 matters more than before: it shows whether the store files keep their class.

## 2027-01-02 16:41 — The Data Protection entry of the extension is removed

- The build for the iPhone failed: the profile of the extension has `NSFileProtectionComplete`, the entitlements file had `NSFileProtectionCompleteUntilFirstUserAuthentication`. Xcode fetched a new profile during the build, and it still had the old value.
- **Change:** the entry is gone from `DrinkPulseWidgets.entitlements`. Decision 1 of ADR 0026 stays in effect: Apple describes this class as the default behaviour of WidgetKit ("Creating a widget extension", hide sensitive content). `WidgetEntitlementsTests` now checks that the entry is missing. The return to the Home Screen was not measured again without the entry; check it on the iPhone.
- The simulator does not check profiles, so only a device build could show this.

## 2027-01-02 17:38 — Accepted by the owner, plan completed

Installed on the iPhone at 16:46 (`e386bfe4`). The owner: everything is fine, no more trial days. The checks were not reported one by one; see `retrospective.md`.
