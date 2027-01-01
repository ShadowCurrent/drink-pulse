# 0059 — The Store Moves to the App Group, and the First Configurable Widget

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans with superpowers:test-driven-development to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status**: draft
**Size**: large
**Created**: 2027-01-01

**Goal:** The SwiftData store moves by itself and without loss into the App Group, and one configurable widget reads it.

**Architecture:** Before the first container opens, `StoreMover` copies the old store into the App Group and switches with one rename. `StoreLock` (`flock`) keeps the widget away while files change, and a marker tells it
which schema is ready. The existing `StoreOpenCoordinator` stays and works at the new place. If the move cannot be done, the app works on the old store as before.

**Tech Stack:** Swift 6, SwiftData, WidgetKit, App Intents (widget configuration only), Swift Testing (unit), XCTest (UI). iOS 27.0, Xcode 27.3.

**Spec:** [ADR-0025](../../decisions/0025-store-in-the-app-group.md) (draft). It holds the rules and reasons; this plan does not repeat them.

## Context

Decision and evidence: `docs/DEVLOG.md`, 2027-01-01, 19:49 and 20:02. The store is at `Library/Application Support/default.store`, on `SchemaV7`. This plan does not change a model, so the schema stays V7.

## Scope

### In
- The automatic move, the lock, the marker, and every place that assumes the old location.
- File protection, background tasks.
- One small widget, "Drinks by Day".
- A Debug-only status of the store in Settings > Developer, for the checks on the iPhone.

### Out
- The Today widget stays on its file. No drinks logged from a widget, no Siri or Shortcuts, no Lock Screen widget, no CloudKit, no schema change.
- No code for the retreat. `StoreMover` takes a source and a target, and a test moves a store in the opposite direction, so that the retreat is a small build.

## Global Constraints

- `AGENTS.md` wins over this plan. It changes in Task 1, with the acceptance of ADR 0025, not earlier. Read a source file in full before changing it.
- App Group `group.com.haniewicz.drinkpulse`. Names: `Store/default.store`, `Store.incoming-<id>`, `store.lock`, `store-ready.json` in the group; `store-move.json` in Application Support.
- No change to the calculation module. Task 8 adds a count beside it; the owner checks that count by hand.
- Apple documentation through Xcode MCP before using or changing an Apple API. Builds and tests through Xcode MCP on the iPhone 18 Pro simulator.
- No push, no full suite and no installation on the iPhone without the owner. At most one UI class per run.
- Log step names, durations, counts and error types. Never contents, paths or dates.
- 300 lines per Swift file, no force-unwraps, zero warnings. Commits start with `[plan-0059]`, no AI attribution.
- Tests use temporary folders for the old place, the group and the app container. No test touches the real ones.

## Review Focus

1. **The app is killed twice in a row,** in the move and again in its repair: still one complete store. Task 2.
2. **The iPhone is locked at the first launch after the update** (iOS can start the app in the background): nothing is touched, and the move runs after unlocking. Task 3.
3. **The user logs a drink while the app still works on the old store** because a move failed: the next move takes that drink along. Task 3.
4. **Delete Data while the app still works on the old store:** it must not delete the live files as the "old copy". Task 5.
5. **The widget is on the Home Screen during an app update with a new schema:** "open the app", no migration by the widget, no 0. Task 7.

## How a launch decides

| `Store` in the group | Old store | Receipt | The app |
|---|---|---|---|
| yes | any | any | opens the new store; deletes leftover incoming folders |
| yes, but without its main file, and no rollback is pending | any | exists | blocking screen (`unknown`), nothing is created or changed |
| yes, but without its main file | any | none | a first launch was cut off: removes the empty folder and decides again |
| no | settled | none | moves, then opens the new store; if the move fails, opens the old one |
| no | with a journal or a failure marker | none | opens the old one through the coordinator; moves at a later launch |
| no | none | none | new installation: creates the store in the group |
| no | any | exists | blocking screen (`unknown`), nothing is created or changed |

Without an App Group URL: a receipt blocks; otherwise the app works at the old place. All of this runs only while protected data is available and while `RollbackGate.didAttemptOpen` is false.

## Files

| File | Action |
|------|--------|
| `drinkpulse/Domain/Persistence/Shared/StoreLocation.swift` (both targets) | Create: all URLs |
| `drinkpulse/Domain/Persistence/Shared/StoreLock.swift` (both targets) | Create: `flock` |
| `drinkpulse/Domain/Persistence/Shared/StoreReadyMarker.swift` (both targets) | Create: "ready, schema N" |
| `drinkpulse/Domain/Persistence/Move/StoreMover.swift` | Create: copy, compare, rename |
| `drinkpulse/Domain/Persistence/Move/StoreMoveReceipt.swift` | Create: receipt and confirmation |
| `drinkpulse/Domain/Persistence/Move/StorePlacement.swift` | Create: the table above |
| `drinkpulse/Domain/Persistence/Move/OldStoreRetention.swift` | Create: when the old store goes |
| `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `StoreOpenCoordinator*.swift`, `StoreOpenEnvironment.swift` | Modify: explicit URL, lock, marker |
| `drinkpulse/Domain/Persistence/StoreDiagnosis.swift`, `StartupError.swift`, screen model | Modify: `storeBusy` |
| `drinkpulse/Domain/Persistence/FileProtection.swift` | Modify: set and read the class |
| `drinkpulse/Services/BackgroundTaskService.swift` | Create: `beginBackgroundTask` behind a protocol |
| `drinkpulse/drinkpulseApp.swift` | Modify: placement before the open |
| `drinkpulse/Features/Settings/DeleteAllData.swift`, `Components/DeleteAllDataSection.swift` | Modify: the old store |
| `drinkpulse/Features/Settings/Components/StoreStatusSection.swift` | Create: Debug only |
| `drinkpulse/UITestSeed+StoreMove.swift` | Create: real files for the UI test |
| `drinkpulse/Domain/ConsumptionEvent+Name.swift` | Create: `displayName` moves out, so the model compiles without `Features/` |
| `drinkpulse/Domain/Widget/DrinksByDay*.swift` (both targets) | Create: choice, count, store reader |
| `DrinkPulseWidgets/DrinksByDay*.swift` | Create: intent, provider, views |
| `drinkpulse.xcodeproj/project.pbxproj` | Modify: exception set of the extension |

Tests mirror these paths.

## Stage A — the move

### Task 1: Location, lock and marker

**Interfaces — produces:**
- `nonisolated struct StoreLocation: Sendable` — `init(groupRoot: URL, appSupport: URL)`, `static func production() -> StoreLocation?`, `storeFolder`, `storeURL`, `lockURL`, `markerURL`, `oldStoreURL`, `receiptURL`.
- `nonisolated final class StoreLock: Sendable` — `enum Mode { case shared, exclusive }`, `static func tryAcquire(_ mode: Mode, at: URL, creating: Bool) throws(StoreLockError) -> StoreLock`,
  `static func acquire(_ mode: Mode, at: URL, creating: Bool, timeout: Duration) async throws(StoreLockError) -> StoreLock`, `func release()`. `StoreLockError`: `.busy`, `.missing`, `.failed(Int32)`.
- `nonisolated struct StoreReadyMarker: Codable, Equatable` — `formatVersion`, `schema`; `static func read(at: URL) -> StoreReadyMarker?`, `func write(to: URL) throws`, `static func remove(at: URL) throws`. An unreadable or newer one reads as nil.
- `nonisolated enum StoreSchemaName { static let current = "SchemaV7" }`, for both targets.

  The wait polls with `LOCK_NB` every 50 ms, off the main thread. `deinit` releases. Only the app creates the file.

- [ ] Branch `plan-0059-store-in-app-group` from `gsd/v1.5-reliability-hardening`. Status in-progress, `Frozen:`, `execution.md`, `INDEX.md`. ADR 0025 to Accepted, ADR 0024 to Superseded (status lines only), and the AGENTS.md text below. Commit.
- [ ] Failing tests `StoreLocationTests`, `StoreReadyMarkerTests` (also: `StoreSchemaName.current` equals the name of `MigrationPlan.schemas.last`), `StoreLockTests`: two shared locks at once; exclusive excludes shared and the other way round; `.busy` after the timeout and not before; release by `release()` and by `deinit`; `.missing` when
      `creating` is false and there is no file. `flock` works per open file, so two locks in one process are a real test; the trial covered killed processes.
- [ ] Implement, run, commit.

### Task 2: `StoreMover`

**Interfaces — consumes:** `StoreFileOps`, `StoreFileSet`, `StoreStateFile`. **Produces:**
- `nonisolated struct StoreMover` — `init(source: URL, targetFolder: URL, ops: StoreFileOps, available: Int64?, sync: (URL) throws -> Void)`, `func run() throws(StoreMoveError)`, `func removeLeftovers()`.
- `StoreMoveError`: `.sourceMissing`, `.targetExists`, `.outOfSpace`, `.copyFailed`, `.different`, `.renameFailed`.

Steps of `run()`: remove leftovers; check the free space (2 x the store size, at least 50 MB, through `StorageCapacityProviding`, passed as `available: Int64?`; unknown proceeds); create the incoming folder; copy main, `-wal`, state file; compare each with its source; set the protection class; `sync` (`F_FULLFSYNC`) on each file and on the folder; rename; `sync` on the
parent. `-shm` is not copied, because SQLite builds it from the `-wal`. An error removes the incoming folder and leaves the source alone.

- [ ] Failing tests `StoreMoverTests`, with real stores of 300 drinks:
  - `test_move_keepsEveryDrink_whenAllAreOnlyInTheWAL`: the main file alone has 0 of them; after the move a new container returns all, equal in every field.
  - `test_move_isCompleteAfterNextRun_whenStoppedAtAnyStep`, one case for each step above, the rename and the time after it: `ops` or `sync` throws there and the cleanup does not run, as after a kill. Then either `targetFolder` is
    missing and the source is byte-identical, or it is complete. A second run finishes. The same with a second stop in the second run.
  - `test_move_failsAndKeepsTheSource_whenACopyDiffers`, `…_whenTheDiskIsFull`, `…_whenTheTargetExists`.
  - `test_move_worksInTheOppositeDirection`: from a group folder into an app folder.
- [ ] Implement, run, commit.

### Task 3: Placement and the lock in the open pipeline

**Interfaces — produces:**
- `enum StorePlacement { case group(URL), old(URL), lost }` and `static func resolve(_ location: StoreLocation?, oldStoreURL: URL, environment: …) async -> StorePlacement`, which runs the move.
- `StoreBootstrap.productionConfiguration(schema:url:)`. `cloudKitDatabase` keeps its present value.
- `StoreOpenEnvironment.holdsExclusiveAccess: Bool`. It is always true at the old place, because no widget reads there.
- `StoreOpenCoordinator.needsExclusiveAccess() -> Bool`: true with a journal, a failure marker, a pending migration or an unreadable state file.
- `StoreDiagnosis.storeBusy`, `StartupErrorVariant.storeBusy`, automatic retry `.returnToForeground`, Try Again allowed. Text: "Your history is in use" / "A widget is reading it. Try again in a moment."

Order in `makeOpen`: protected data; placement (lock for the move: 2 s, then the old store); `needsExclusiveAccess`, if so the lock (5 s, then `storeBusy`); remove the marker; coordinator; write the marker; release. The coordinator checks
`holdsExclusiveAccess` again before each backup, restore and rollback, and throws `storeBusy` without it. So no later change can forget the lock.

- [ ] Failing tests `StorePlacementTests`: one per row of the table, no App Group URL, a second open in the same process does not move, protected data not available, lock busy means old store.
- [ ] Failing tests `StoreMoveEndToEndTests`:
  - `test_launch_movesAndMigrates_whenAMigrationIsPending` for the fixtures V1 to V6: all rows at the new place on V7, backup in the app container, old files byte-identical.
  - `test_launch_keepsTheOldStore_whenItsMigrationFailed`; the next build retries there and a later launch moves.
  - `test_nextLaunch_movesADrinkLoggedAfterAFailedMove`.
  - `test_newInstallation_createsTheStoreInTheGroup`; no file appears at the old place.
- [ ] Failing tests `StoreOpenCoordinatorLockTests`: a shared lock is held; a pending migration, a restore after a kill and a rollback each give `storeBusy` with every file byte-identical; an ordinary launch opens.
- [ ] `StoreBootstrapTests+Location` and the comment in `StoreBootstrap` say the new rule: an explicit URL, never `.automatic`.
- [ ] Implement, run, also the existing `StoreOpenCoordinator*`, `StoreBootstrap*`, `KilledMigrationRestore*` tests. Commit.

### Task 4: Confirmation, retention, disk

**Interfaces — produces:**
- `StoreMoveReceipt: Codable` — `formatVersion`, `origin` (`moved`, `created`), `movedAt`, `counts` (drinks, templates, profiles; nil when not readable), `oldFiles` (size and modification time of main and `-wal`), `confirmedAt`,
  `launchesSinceConfirmed`, `oldStoreRemovedAt`. Written after the rename; a missing one is rebuilt from the untouched old store.
- `OldStoreRetention.decision(receipt:oldFiles:now:) -> Decision` — `keep`, `remove`, `preserveAsCopy`.

Rules: counts are read with `StoreMetadataReader` before the move and compared right after the first open, before `RecordDeduplicator.sweep` runs. Different or unreadable counts: not confirmed, logged, the old store stays and is never removed
automatically. `remove` after 30 days and at least 2 later launches. `preserveAsCopy` when the old files changed: `StoreBootstrap.recoverStore` moves them to `RecoveredStores/` as a snapshot, and the existing card on Today offers to merge them.

- [ ] Failing tests `StoreMoveReceiptTests`, `OldStoreRetentionTests`: 29 and 30 days, 1 and 2 launches, unconfirmed, different counts, changed files, a clock set back, a removal that stops half-way and is finished by the next launch.
- [ ] `StoreDiskUsageTests`: a case with the move and a failing migration. Bounds 5.5 at peak and 4.0 persistent; also report the measured values. If a value is higher, stop and ask the owner.
- [ ] Implement, run, commit.

### Task 5: The places that assume the old location

- [ ] `DeleteAllData.run` gets `removeOldStore: () -> Bool`. It removes the old set, its state file and incoming folders, only when the live store is in the group; the result goes into `copiesRemain`. Tests: both scopes; a failure is reported;
      **with the live store at the old place nothing of it is removed**; order after the save.
- [ ] `PreMigrationBackup.defaultRoot()` and `defaultRecoveryRoot()` stay in the app container. Test: evidence and restore between two different parent folders. `losesTrackOfCopies` works with the new live path.
- [ ] `StoreCopyExport` for a damaged store at the new place, including one with an unconfirmed move.
- [ ] `StoreStatusSection` (Debug): place, origin, confirmed or not, schema of the marker, the class of each of the three files, counts old and new, last lock wait, and the button "Check on locked iPhone": in a background task it waits
      20 s, opens a second read-only connection, counts drinks, sets the class again and shows the result later.
- [ ] Search for `default.store`, `applicationSupportDirectory`, `groupContainer` and `storeURL`; each hit is right or changed, with the list in `execution.md`. Commit.

### Task 6: File protection, background tasks, UI test of the move

- [ ] `FileProtection.apply(to: StoreFileSet, folder:)` sets `completeUntilFirstUserAuthentication` on the folder, main, `-wal`, `-shm`, state file, lock and marker at each open. Tests with a recording seam, because the simulator does not keep the class.
- [ ] `BackgroundTaskProviding` with `func run<T>(_ name: String, _ work: () throws -> T) rethrows -> T`. Used for all work under the exclusive lock, and from `.inactive` until the last save and refresh after `.background`. Tests with a fake: begun
      before the lock, ended on success and on error, ended on expiry.
- [ ] `UITestSeed+StoreMove`: `-dp_uitest_store_move seed` makes an old store with three named, made-up drinks in private test folders, leaves them in the `-wal`, and runs the real placement and pipeline; `keep` uses the same folders again; `busy` has a pending migration
      and holds a shared lock that the app lets go after the first failed attempt.
- [ ] `StoreMoveUITests` (XCTest):
  - `testFirstLaunchAfterTheUpdateShowsTheWholeHistory`: with `seed`, History shows the three drinks and no onboarding, error or question appears.
  - `testADrinkLoggedAfterTheMoveIsThereAfterARestart`: log a fourth, end the app, start with `keep`, all four are there.
  - `testBusyHistoryShowsTryAgain`: the blocking screen of `storeBusy`, then Try Again opens the app.
- [ ] Implement, run, check in the log that the tests ran. Commit.
- [ ] Real kills: a small loop with `simctl` launches the Debug app with `-dp_uitest_store_move` and kills it at random moments, at least 50 times, and compares the rows. Record the numbers in `execution.md`. CLI, because Xcode MCP cannot kill a
      process at a chosen moment.
- [ ] A fresh reviewer for Stage A. Fix the findings. Propose the full suite (recommended: shared persistence code changed).

**Stop. The owner decides about installation A (checklist below).**

## Stage B — the widget

### Proposed scope: "Drinks by Day"

- **Size:** small only. Home Screen and StandBy, not the Lock Screen.
- **Choices:** *Drinks*: All, Beer, Wine, Spirits, Mixed (the types and names of Your Drinks; Beer includes cider). *Days*: Every Day, Weekends (Friday to Sunday, as in Your Drinks), Monday to Thursday. *Period*: This Month, Last 30 Days, Last 90 Days
  (default), This Year.
- **Shows:** the number of drinks, large, and "on 12 days", with the choice as a title. Example: "Beer · Weekends", "18 drinks", "on 12 days", "Last 90 Days". No limits, colours of risk or comparison.
- **Counts like Your Drinks:** portions count, drinks with 0 % do not, and each drink belongs to the day of its own time zone. No grams, so no density and no profile.
- A real 0 is shown as "0 drinks", and only after a successful read.
- A tap opens the app.

### Task 7: The reader

**Interfaces — consumes:** `StoreLocation`, `StoreLock`, `StoreReadyMarker`, `StoreSchemaName` from Task 1. **Produces:**
- `DrinksByDayChoice` (type, days, period), `DrinksByDayResult` (`drinks: Int`, `days: Int`).
- `nonisolated struct DrinksByDayReader` — `func read(_ choice:, now: Date, calendar: Calendar, isCancelled: () -> Bool) -> Outcome`, with `.result(DrinksByDayResult)` and `.openApp(Reason)`.

Reader: marker; shared lock (1 s); marker again; all three files exist; `ModelConfiguration(schema:url:allowsSave: false, cloudKitDatabase: .none)` without a plan; batches of 500, sorted by date, filtered by date in the predicate with
`Calendar.zoneMargin`, `propertiesToFetch` (it saved no memory in the trial; here it keeps the promise to read only what is needed) only date, zone, category, strength, volume and quantity; a new context per batch; stop after 10 s. Then release the container, then the lock.

- [ ] Add the models and the files they need to the exception set; move `displayName` and the previews out of `ConsumptionEvent.swift`. The golden schema digest test must stay unchanged.
- [ ] Failing tests `DrinksByDayReaderTests`, with real stores: correct with 5000 drinks in several batches, against an independent count; no marker, older and newer schema, lock busy, no `-wal`, no `-shm`, cancelled: each `.openApp`, and **the folder is
      byte-identical and no file is new**; a V6 store is not migrated; a drink from another time zone at midnight; equal to `LoggedDrink` and `WeekendShare` for the type, the 0 % rule and the weekend.
- [ ] A test with the app writing and migrating while readers run in parallel: no wrong count, no damaged store.
- [ ] Implement, run, commit.

### Task 8: The widget

- [ ] `DrinksByDayIntent: WidgetConfigurationIntent` with three `AppEnum` parameters and `isDiscoverable = false`; `AppIntentTimelineProvider`; one entry, new timeline at the next midnight, after 15 minutes for `.openApp`. The read runs in
      `performExpiringActivity`. Placeholder when redacted, as in `TodayWidget`. Log duration, batches and peak memory.
- [ ] Reload: when the app goes to the background after a save, and once when it becomes active, like Today. Delete Data reloads too.
- [ ] Views with previews: number, real 0, "Open DrinkPulse to update", placeholder; AX5, VoiceOver as one sentence, 4.5:1. Strings in `Localizable.xcstrings`.
- [ ] Tests of the timeline and the texts. A UI test of a Home Screen widget would have to match texts of the system, which AGENTS.md forbids. Instead: `DrinksByDayUITests` logs a drink in the real app with files on disk, and the Debug section shows
      the result of the real reader before and after. The widget itself is checked by hand in the simulator: add, configure, log, delete all data.
- [ ] The owner checks the count by hand. Commit.

### Task 9: Close

- [ ] Living docs: `architecture.md` (persistence, widget, Delete Data, disk bounds), `README.md`, `PROJECT.md`, `current-focus.md`, `open-questions.md`, `CONCERNS.md`. DEVLOG. Coverage and the 300-line check.
- [ ] A fresh reviewer for the whole branch. Propose the full suite.

**Stop. The owner decides about installation B.**

## Checklist on the iPhone

Before each installation: export a new backup in the app, save it outside the iPhone, and write down the number of drinks, the newest and the oldest drink and the profile. Keep the iPhone connected to the Mac so that the log can be read.

| # | Check | Passed when | If not |
|---|---|---|---|
| A1 | First launch | The app opens without a question. Developer: App Group, confirmed, counts equal | "Old": the history is complete, read the log, fix in a new build. Counts differ: log no new drink, do not delete the app, keep the iPhone as it is |
| A2 | Number, newest, oldest, profile, a time zone drink | Equal to the notes | The same |
| A3 | Log, edit and delete a drink, end the app, open it | All changes are there | The same |
| A4 | Locked: "Check on locked iPhone", lock, wait a minute, unlock | The read worked; three times the class "until first unlock" | Fix the class before Stage B |
| A5 | Background: use the app normally for two days, with saves right before leaving it | No crash report with `0xdead10cc` in Settings > Privacy & Security > Analytics Data | No data is lost by it. First extend the background task; if the idle store is the cause, decide about the retreat |
| A6 | iPhone backup to the Mac | `Manifest.db` lists `Store/default.store` for the group | No release. Decide about the retreat |
| B1 | Widget in two configurations | Equal to a count by hand; equal after a new drink | Remove the widget; the app is not affected |
| B2 | Widget on the locked iPhone and in StandBy | Placeholder only, no number | Remove the widget, no release |
| B3 | A4 again with the widget on the Home Screen | As A4 | Remove the widget, fix the class |
| B4 | Memory and time from the log | Under 20 MB and under 2 s | Smaller batches or a shorter longest period |
| B5 | Restart the iPhone, look at the widget before and after the first unlock | Placeholder, then the number | Fix in the widget only |

**Emergency order, if drinks are missing:** (1) do not delete the app and do not use Delete Data; (2) copy the app container and the group container with Xcode or `devicectl`; (3) the old store still has everything up to the move; a new build
can use it; (4) only if both are damaged, import the backup of the owner. Never install an older build as a repair.

A6 makes an unencrypted copy of the history on the Mac; delete that backup afterwards. It shows that the store is in the backup, not that it comes back. A real restore needs a second or an erased iPhone; it is a check before the App Store release.

## AGENTS.md, with the acceptance of ADR 0025

- *Privacy and logging*, second bullet: "Do not weaken file protection. App data stays in the app container and in the App Group, which only the app and its widget can read (ADR-0025). The widget only reads, fetches only the fields it needs, logs no contents
  and shows none on a locked iPhone. Export files hold the full history: never upload or cache them automatically."
- Third bullet: "Every on-disk `ModelConfiguration` gets an explicit URL. Why: SwiftData's default picks a place by entitlement and would open an empty store. Code that moves, replaces or migrates store files holds the exclusive `StoreLock`. Only the app
  migrates; the extension opens with `allowsSave: false`, without a `MigrationPlan`, and only after the ready marker."
- *SwiftData schema changes*: "A new schema also changes `StoreSchemaName.current`."

## Open questions

Recommended answer first.

- [ ] 1. **When is the old store removed?** A: by itself, 30 days after the confirmation and 2 later launches. B: only in a later release. C: at the next launch.
- [ ] 2. **One or two installations?** A: two, first the move, then the widget, with two days between them, so that a problem has one possible cause. B: one.
- [ ] 3. **Scope of the widget as proposed?** Number of drinks and days, small, four types, Friday to Sunday, 0 % not counted. Alternative: also pure alcohol, which needs the profile and the density rules in the widget.
- [ ] 4. **`beginBackgroundTask`** is UIKit API without a UIKit view, behind a protocol in `Services/`, as with `ProtectedDataService` (ADR 0017). A: yes; Apple names it for `0xdead10cc`. B: only Foundation's `performExpiringActivity`, which is made for
      extensions and runs work on another queue.
- [ ] 5. **Higher disk bounds** while the old store exists: 5.5 x and 4 x the store size instead of 4.5 x and 3 x. A: yes. B: remove the old store before a migration, which takes away the safety copy.
- [ ] 6. **Moved store missing in the group:** A: blocking screen. B: show the old copy, which lacks every drink since the move.
- [ ] 7. **How to run the plan:** A: in the main session, one task after another, with one fresh reviewer after Stage A and one at the end. B: a fresh agent and a fresh reviewer per task.

## Apple sources for the widget

Xcode documentation, 2027-01-01: "Making a configurable widget", `AppIntentConfiguration`, `WidgetConfigurationIntent`, `AppEnum` (WidgetKit and App Intents, since iOS 17), `AppIntent.isDiscoverable`, `TimelineProvider` ("Refresh widgets
efficiently"). Sources for the move: ADR 0025. Check availability again in the task that uses the API.

## Tests required

Listed in each task. Beyond that: `Domain/` 100 %, `Services/` at least 85 %. Cannot be tested in the simulator: protection classes, the locked iPhone, `0xdead10cc`, the memory limit, iPhone backups.
