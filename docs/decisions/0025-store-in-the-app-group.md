# 0025 — The store lives in the App Group

**Status**: Proposed (draft of 2027-01-01, waits for the owner)  
**Date**: 2027-01-01  
**Supersedes**: [ADR-0024](0024-widget-summary-file-in-an-app-group.md), once accepted. Amends [ADR-0017](0017-store-recovery-safety-net.md), decisions 1, 3 and 6.

## Context

Widgets that the user can configure ("beer on weekends") need to query the history. A summary file would have to hold every combination in advance. A widget is a separate process and cannot read the
container of the app, so the store has to be in the App Group. The simulator trial of 2027-01-01 (`docs/DEVLOG.md`, 19:49) showed that reading works and that every problem found has a guard.

Three facts shape the decision:

- **The history has no server copy.** The move has to be safe at every point of interruption, without the help of the user.
- **The recovery code of ADR 0017 assumes one process.** In the trial, a restore failed in 2 of 2 runs while a widget was reading, and no store was left at the live path. With a lock 60 of 60 worked.
- **Two risks exist only on an iPhone:** the protection class of files that the widget creates, and a "File Lock" termination (`0xdead10cc`) of a process that is suspended while it holds a lock.

## Decision

### Location

1. **The store is `Store/default.store` in `group.com.haniewicz.drinkpulse`,** opened with an explicit URL. Its state file is next to it. A new installation creates it there.
2. **Migration backups, recovered copies and the receipt of the move stay in the app container.** The widget does not need them, so they do not go where it can read.
3. **The full history may be in the App Group for the app and its widget** (owner, 2027-01-01). The store stays in iPhone backups.

### Move

4. **The app moves the store by itself, before any container opens in the process:** it copies the main file, the `-wal` and the state file into `Store.incoming-<id>`, compares them byte by byte, forces them to
   disk and renames the folder to `Store`. **The rename is the only switch.** Without `Store` the old store is the truth, with it the new one. An interrupted move leaves only an incoming folder, which the next launch
   deletes before it starts again.
5. **Only a settled store moves:** no migration journal and no failure marker. Otherwise the app first works on the old store, as before, and moves it at a later launch. A pending migration does not stop the move; it
   runs afterwards, at the new place.
6. **A move that cannot be done never blocks the app.** Without the lock, without space or after a failed copy, the app opens the old store and tries again in the next process. The widget then says "open the app".
7. **The old store stays** until the new one is confirmed: it opened, and the number of drinks, templates and profiles equals that of the old one. It is removed 3 days after that (owner, 2027-01-01), if at least two later launches
   opened the new store and the old files did not change. Delete Data removes it at once. A changed old store (an older build wrote to it) is never deleted; it becomes a recovered copy, which the user can merge.
8. **A lost group is not a new installation.** If the receipt in the app container says that the store was moved or created in the group, and it is missing there, the app shows the blocking screen and creates no empty store.

### Two processes

9. **One lock file, `store.lock`, with `flock`.** The app takes it exclusively for the move, a migration, a backup, a restore and a rollback. The widget takes it shared for each read. An ordinary launch takes no lock,
   because SQLite handles one writer and several readers.
10. **Without the lock after 5 seconds** the app shows the blocking screen "history is in use" with Try Again, and tries again by itself when it returns to the foreground. It never restructures files without the lock. The
    wait does not block the main thread.
11. **The marker `store-ready.json` says "ready, schema N".** The app writes it after a successful open and removes it, under the lock, before it changes files. The widget opens the store only if N is its own schema.
12. **The widget opens with `allowsSave: false` and without a `MigrationPlan`,** and only when the main file, `-wal` and `-shm` all exist. So it never migrates and never creates a file. Without the marker, the lock or one of
    the files it says "open the app", never 0.

### iPhone

13. **Every store file has the class `completeUntilFirstUserAuthentication`,** as today. The app sets it on the folder and on all files at each open. Together with decision 12 no `-shm` with the class of the widget can appear.
14. **The extension keeps `NSFileProtectionComplete`,** so WidgetKit shows a placeholder on a locked iPhone.
15. **Work under the lock, and the saves when the app goes to the background, run in a background task** (`beginBackgroundTask`), as Apple asks for `0xdead10cc`. The widget reads inside `performExpiringActivity` and stops when it expires.

### Kept from ADR 0024

16. The Today widget keeps the summary file, with all its rules: numbers from `DashboardViewModel`, complete protection, no backup, 30 days. The link scheme stays unregistered.

## Consequences

- Widgets can ask new questions without a change in the app.
- A change of the schema now affects the widget too. Until the app was opened after such an update, the widget says "open the app".
- The history exists twice for at least 3 days. A single drink that the user deletes stays in the old copy until then, as it does in a migration backup.
- Disk: 1 x the store size more while the old store exists. The bounds of ADR 0017 become 5.5 x at peak (4.5 x before) and 4 x persistent (3 x before). The free-space check before a migration stays at 4.5 x, because it
  is measured after the move (owner, 2027-01-01).
- **Going back to an older build is not supported.** It opens the old store and shows the history of the day of the move; after the removal it shows an empty app. The new store is not touched in either case. A retreat is
  therefore a new build that moves the store back into the app container with the same code.
- The first App Store release already has the store in the group. The move itself serves the iPhone of the owner and test builds, and still has to be safe for every user.
- Any later code that replaces or moves store files has to take the lock.

## To be confirmed on an iPhone before the release

If one of these fails, the owner decides between a fix and the retreat above.

1. The app is not ended with `0xdead10cc` while it is suspended with the store open.
2. All three store files keep their class while the widget reads, and the app reads and saves on a locked iPhone.
3. The store in the App Group is part of an iPhone backup. Apple's documentation does not say so for group containers.

## Alternatives rejected

- **A larger summary file** with fixed periods and types: no free choice, and every new widget changes the app.
- **Moving the files instead of copying them:** three renames are not one step, and nothing is left to compare with.
- **SwiftData's own `groupContainer` option:** it picks the place but does not move an existing store, so the app would open an empty one.
- **A blocking screen when the move fails:** the old store still works, so there is no reason to keep the user out.
- **The lock at every launch:** a suspended widget could then delay an ordinary start.
- **No lock, or `allowsSave: false` alone as the guard:** both failed or are undocumented, see the trial.
- **Removing the data protection of the extension:** it would solve the class of the `-shm`, but show the history on a locked iPhone.

## Sources

Apple documentation in Xcode, 2027-01-01: `ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)`; "EXC_CRASH (SIGKILL)" (`0xdead10cc`); "Reducing terminations in your app" (File Lock);
`UIApplication.beginBackgroundTask(withName:expirationHandler:)`; `ProcessInfo.performExpiringActivity(withReason:using:)`; "Encrypting Your App's Files"; "Creating a widget extension" (hide sensitive content);
`FileManager.containerURL(forSecurityApplicationGroupIdentifier:)`; "Reducing your app's disk usage" (`copyItem` clones on APFS).
Not documented by Apple: which class a file gets that an extension creates in a shared folder, and whether an idle open WAL store counts as a "SQLite database lock".
