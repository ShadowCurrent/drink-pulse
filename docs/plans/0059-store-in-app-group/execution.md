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
