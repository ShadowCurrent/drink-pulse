# Phase 14: Store recovery hardening: safety net - Context

**Gathered:** 2026-12-06
**Status:** Ready for planning (two pending owner actions, see "Pending owner actions")

<domain>
## Phase Boundary

Opening or migrating the store can never silently lose data. Phase 14 delivers:

- a pure, typed open-failure classifier backed by read-only SQLite3 probes;
- a pre-migration backup of the full file set (`.sqlite`, `-wal`, `-shm`) with rollback on a failed migration;
- a persistent recovery and failure marker on disk (survives a killed process and a failed second open);
- a retry policy for each failure class, and a free-space preflight;
- a reworked blocking screen (`StartupErrorView`) with a variant for each failure class;
- a value-based retention rule that replaces the count-based trim.

Requirements: REC-01 (amended, see D-14), REC-02, REC-03, REC-04, REC-05, REC-06, REC-11, REC-15, REC-16.

Not in this phase:
- the recovered-data card and the Settings section, snapshot preview, merge restore and export (Phase 15);
- automatic local backups (new Phase 15.1, see Deferred);
- SchemaV6 (Phase 17).

**Key principle (owner):** nothing ever moves or deletes the live store. The app waits for a fixing update. There is no "use the app now" escape hatch and no "start fresh" action, for any failure class, proven corruption included.

</domain>

<decisions>
## Implementation Decisions

### Error diagnosis
- **D-01 (D1 resolved):** Probes use **`import SQLite3` read-only only**. No Core Data types: no `NSPersistentStoreCoordinator.metadataForPersistentStore` and no `NSManagedObjectModel`. This keeps the AGENTS.md "no Core Data" rule. The probe set:
  - SQLite header magic check;
  - empty or truncated file check;
  - `PRAGMA quick_check`;
  - a read of the `Z_METADATA` plist (`NSStoreModelVersionIdentifiers`) through `PropertyListSerialization`.

  `Z_METADATA` is an undocumented Core Data storage format. Use it only for the message choice, for diagnostics, and to trigger a backup (D-04). It must never authorize moving or deleting a file. ARCHITECTURE.md Decision 3 (UserDefaults marker instead of probes) is superseded.
- **D-02:** **"Proven corrupt"** has two parts.
  - Preconditions, all required: the file exists, the file is readable, and `UIApplication.isProtectedDataAvailable == true`.
  - Evidence, any one: bad SQLite header, an empty or truncated file, or `PRAGMA quick_check` ≠ `ok`.

  The check runs once per failed open, with no second-launch confirmation. If a precondition fails, the result is locked or unknown, never corrupt.
  - Researcher must verify: a read-only open of a WAL-mode database may need the `-shm` file. Confirm whether `quick_check` sees WAL content. Do not use `immutable=1`, because it ignores the WAL.
- **D-03:** A healthy store the app cannot read maps to one blocking variant, "this version can't open your data". This covers `unknownDataStoreSchema`, `backwardMigration`, an amended schema, a newer store, an unreadable `Z_METADATA`, and a failed migration. The variant has **one text** and never promises that a fix exists. Diagnostics keep the exact cause. (An earlier "two texts" decision was replaced during this discussion.) Apple doc: `unknownDataStoreSchema` is thrown when the store schema matches neither the current schema nor any schema in the plan. A newer store and an amended schema are therefore indistinguishable from the error alone. That is why both share the outcome "do not move, wait for an update".
- **D-04:** **Pending-migration detection** (the trigger for the REC-04 backup) runs before `ModelContainer.init`. Take the backup if **either** of these shows a schema version different from the app's current version, **or** if either cannot be read:
  - a marker file next to the store (the schema version written after each successful open);
  - the `Z_METADATA` probe.

  The only possible error is one unneeded copy of a few MB.

### Retry and free space (REC-16)
- **D-05:** Free-space preflight before any migration: `volumeAvailableCapacityForImportantUsage` ≥ **max(3 × S, 50 MB)**. S is the combined size of `.sqlite` + `-wal` + `-shm`. Rationale:
  - The peak is original + backup + the migration's temporary data and WAL growth, about 3S.
  - The 50 MB floor stops a migration on a nearly full phone. Owner measurement: about 120 B per entry, so a real S is about 1–5 MB.
  - The REC-16 test must prove that peak extra disk usage stays ≤ 3 × S, during a migration and during repeated retries.
  - Apple doc ("Checking Volume Storage Capacity"): use the important-usage key for data the app needs to function.
- **D-06:** Retry policy per class:

  | Class | Automatic retry | Manual Retry |
  |---|---|---|
  | Locked (protected data unavailable) | On `UIApplication.ProtectedDataDidBecomeAvailableMessage` (iOS 26+), behind a `Services/` protocol | Yes |
  | Low space | On return to the foreground (`scenePhase == .active`), no polling | Yes |
  | Failed migration | Never in the same build; automatically on the first launch of a new build (REC-05) | No |
  | Proven corrupt | No | Yes (re-runs the probes) |
  | Cannot open with this version | No | Yes (harmless) |
  | Unknown | No | Yes |

  Detect "locked" with `isProtectedDataAvailable`, not with error codes (C13: the locked-device error shapes are unverified).
- **D-07:** Interpretation of REC-05: if a migration fails and free space is below the D-05 bound after rollback, the marker records the kind `outOfSpace`. The low-space policy then applies, with **at most 1 retry per build**. Otherwise the kind is `migrationFailed` and the build is blocked. Retries reuse the existing pre-migration backup for the same source version, so they add no new disk usage.
- **D-08:** The "new build" identity in the REC-05 marker is `CFBundleVersion` **plus an executable identity** (for example, the modification date of the main executable). A rebuilt binary installed from Xcode with the same build number then also counts as a new build and retries.

### Blocking screen (REC-15)
- **D-09:** One `StartupErrorView` driven by a variant enum. `StartupError` gains typed cases and stops discarding `underlying`. Visible variants:

  | Variant | Primary action | Other actions |
  |---|---|---|
  | `lowSpace` (shows roughly how many MB to free) | Retry | Share Diagnostic Details |
  | `cannotOpenWithThisVersion` | Check for update | Email the developer, Share |
  | `corruptFile` | Save a copy to Files | Email the developer, Share, Retry |
  | `unknown` | Retry | Email the developer, Check for update, Share |

  Details:
  - `lowSpace`: there is no public deep link to iPhone Storage, so the screen gives instructions in text only.
  - `cannotOpenWithThisVersion` text: "data is safe and untouched; this version can't open it; update, and the app retries automatically after the update; if the App Store has no newer version, email the developer".
  - `corruptFile`: "Save a copy to Files" is a `fileExporter` started by the user. Text: "the data file is damaged, nothing was changed".
  - Locked is **not** a visible error. The app stays in `.loading` and retries automatically. An "Unlock your iPhone" variant appears only if the state persists while `scenePhase == .active`.
- **D-10:** After a manual Retry fails, show an inline "Still couldn't open your data" text and post a VoiceOver announcement.
- **D-11:** "Check for update" opens the DrinkPulse App Store page through the `openURL` environment action. The app makes no network request.
- **D-12:** "Email the developer":
  - Use `openURL` with a `mailto:` URL: a subject plus short diagnostics in the body.
  - If the `OpenURLAction` completion returns `false` (no mail app), show the address with a "Copy address" button. Diagnostics then go through Share.
  - Do not use `MFMailComposeViewController`: it would be new UIKit, which AGENTS.md does not allow without approval.
  - Recipient: the **App Store support address**. The owner supplies it before planning (pending).
- **D-13:** Diagnostics for both mail and Share contain no personal or health data:
  - app version and build, iOS version;
  - the variant and the classifier case (enum names);
  - probe results (header ok or bad, quick_check ok or failed, protected data available or not);
  - the schema version identifier read from the file, compared with the versions the app knows;
  - the marker kind and its build;
  - free space in buckets only (<50 MB / 50–500 MB / >500 MB);
  - store size **only relative to the bound** (below or above 3 × S).

  Never include exact store size or MB (at about 120 B per entry this reveals the number of drinks), device model, timestamps, paths or `localizedDescription`.

### Store moves, REC-01 amendment
- **D-14:** **No set-aside action at all.** The owner removed it during this discussion. It would be a "use the app now" escape hatch, and Phase 15 restore cannot open a corrupt SQLite file through SwiftData anyway. The corrupt variant offers a user-started copy to Files instead (D-09).
  - **REC-01 must be amended:** "never moves the store aside; when the store file is proven corrupt, the blocking screen explains it and lets the user save a copy to Files".
  - Salvaging a corrupt file is deferred.
  - The planner must remove the automatic move-aside path in `StoreBootstrap.makeContainerReportingRecovery` completely. Rewrite the existing G3 test so the chmod 000 fixture no longer recovers.
  — **Reversibility:** costly — re-adding a set-aside needs new UI, a confirmation flow and a requirement change.

### Backups and retention (REC-11, REC-16, D3, D6)
- **D-15 (D3 resolved):** `RecoveredStores/` and `PreMigrationBackups/` stay **included** in device backups. Never set `isExcludedFromBackup`. Apple doc: that flag is "only useful for excluding cache and other application support files which are not needed in a backup… should not be used on user documents", and it is not a guarantee. Use the same file protection class as the live store.
- **D-16:** Each recovery folder has a `manifest.json` with `kind`: `evidence` or `snapshot`.
  - Failed-migration evidence (REC-05) is `kind=evidence`. It never counts as recovered data for Phase 15 (no card, no Settings section). Keep only the latest one. It is **deleted automatically after the first successful open on a newer build**, because the data is safely in the live store by then.
  - A folder without a manifest (for example, the owner's existing pre-v1.5 snapshot) is `kind=snapshot` in the pending state.
  - REC-11 applies to `kind=snapshot` only.
- **D-17 (D6 resolved):** A `snapshot` is never deleted automatically before the user has handled it (REC-11). Handling it (restore, export or dismiss, built in Phase 15) starts a **30-day** expiry, or the user deletes it at once. **Remove** the count-based trim: `maxRecoveredStores = 3` with eviction by modification date (pitfall L1-f). Document the retention rule (REC-11).
- **D-18:** Pre-migration backups follow a **single latest copy** rule. Keep one backup in `PreMigrationBackups/<fromVersion>/` until a verified backup from the next migration replaces it. This is stricter than "one per source version" and satisfies REC-16. Create, verify and only then remove the old one. All-or-nothing over the three files.
- **D-19:** Delete All Data already clears `RecoveredStores/`. Extending it to `PreMigrationBackups/` is REC-14 (Phase 15), but new code must make that possible (an injectable root).

### Claude's Discretion
- The order in which the probes run, and the classifier's internal case names.
- The marker file format, its location (next to the store) and its write order relative to file moves. REC-06 holds in every case: write the marker before any move, and no recovery event may be lost.
- Single-flight guarding of concurrent open or retry attempts (pitfall L1-i).
- The exact English copy for each variant, following the meaning fixed above.
- How "Save a copy to Files" packages the file set: a folder or an archive of the three files.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Milestone scope and requirements
- `.planning/REQUIREMENTS.md`: REC-01…REC-16 (note: the REC-01 amendment in D-14 is pending)
- `.planning/ROADMAP.md`: Phase 14 goal, success criteria and owner decisions

### Research (v1.5)
- `.planning/research/SUMMARY.md`: owner decisions D1–D15 and contradictions C1–C15. This CONTEXT resolves D1, D2, D3, D6, D8, D9, C4, C6, C12, C13 and C14 for Phase 14.
- `.planning/research/STACK.md`: §1 (SwiftDataError identity, probes), §1.6 (backup and recovery files; the file-swap restore is superseded), §4 (transient failures)
- `.planning/research/ARCHITECTURE.md`: Decision 1 (classifier; the chain-based rules are not implementable, C2), Decision 3 (superseded by D-01 and D-04), the snapshot catalog and manifest
- `.planning/research/PITFALLS.md`: L1-a, L1-b, L1-c, L1-d (copy all three files), L1-f (retention), L1-i (single-flight), M-4 (300-line split)
- `.planning/research/FEATURES.md`: Cat. 1, 2 and 5

### Project rules and ADRs
- `AGENTS.md`: no Core Data, no network, no UIKit extension without approval, logging rules, 300-line limit
- `docs/decisions/0009-versioned-schema-and-migration-plan.md`: schema versioning contract
- `docs/decisions/0008-services-layer.md`: protocol-backed services (the protected-data trigger)
- `docs/decisions/0012-onboarding-single-source-of-truth.md`: context for later recovery work (Phase 15)
- `docs/architecture.md`: persistence and recovery section (must be updated, C11)

### Apple documentation (consulted via Xcode MCP DocumentationSearch, 2026-12-06)
- `SwiftDataError.unknownDataStoreSchema` (iOS 27+): thrown when the store schema matches neither the current schema nor any plan schema. `backwardMigration`, `unknownSchema` and `loadIssueModelContainer` are titles only.
- `URLResourceValues.volumeAvailableCapacityForImportantUsage`, and the article "Checking Volume Storage Capacity"
- `URLResourceValues.isExcludedFromBackup`, the article "Optimizing Your App's Data for iCloud Backup", and "Using the file system effectively" (Application Support is backed up)
- `UIApplication.ProtectedDataDidBecomeAvailableMessage` (iOS 26), and "Encrypting Your App's Files" (default protection is complete until first user authentication)
- SwiftUI `OpenURLAction`, including `callAsFunction(_:completion:)` (Bool accepted)
- HIG "Action sheets": destructive choices, confirmation (relevant only to the removed set-aside, kept for the record)

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `StoreBootstrap.storeFiles(of:)`: three-file enumeration, reusable for the backup copy and the restore.
- `StoreBootstrap.recoverStore` and `rollBack`: an injectable `moveItem` closure and all-or-nothing rollback over the file set. This pattern carries over to the pre-migration backup and restore. The move-aside call path itself is removed (D-14).
- `StoreBootstrap.defaultRecoveryRoot()` / `clearRecoveredStores(root:)`: an injectable root for tests and Delete All Data.
- `Domain/DataTransfer/` (`DataExporter`, `DataImporter`, `BackupExport`): not used in Phase 14; the base for Phase 15 restore and Phase 15.1 automatic backups.
- `StartupErrorView` (`ContentUnavailableView` + `ShareLink`) and `StartupErrorUITests`: extend them; do not rewrite.

### Established Patterns
- `nonisolated` FileManager-only helpers with injected closures, tested with failing movers (`StoreBootstrapTests+Rollback`).
- `ContainerLoadState` keeps its three cases (`loading`, `ready`, `failed`). Locked maps to `loading` (D-09).
- `os.Logger` subsystem `com.drinkpulse.app`, category `persistence`. Log enum case names; drop the constant domain and code fields (C11).
- Services behind protocols, injected through the environment (ADR-0008).

### Integration Points
- `drinkpulseApp.loadContainerIfNeeded()` / `retryContainerLoad()`: the orchestration entry point, and where the D-06 automatic triggers hook in.
- `StoreBootstrap.makeContainerReportingRecovery`: replaced by backup, open, classify and rollback. Split into `StoreBootstrap+…` files (M-4).
- `StartupError` (currently `storeUnavailable` / `unknown`, discards `underlying`): becomes typed per D-09.
- `Features/Settings/DeleteAllData.swift:67`: clears the recovery root; must also reach the backup root later (D-19).
- Migration tests (`MigrationChain*`, `MigrationSweepTests`) use `didRecover` to assert that no silent move-aside happened. Adapt them to the new API.

</code_context>

<specifics>
## Specific Ideas

- Owner measurement: about **120 B per drink entry**. A real store is a few MB, which is why D-05 has the 50 MB floor and D-13 hides exact sizes.
- The owner has a real pre-v1.5 snapshot in `RecoveredStores/` on their device. It must survive Phase 14 untouched (no trim) and show up as a pending `snapshot` (D-16) for the Phase 15 acceptance run (D15).
- Owner testing uses Xcode builds on the device with an unchanged `CFBundleVersion`, hence D-08.

</specifics>

<deferred>
## Deferred Ideas

- **Automatic local backups (owner-approved, new Phase 15.1, after 15 and before 17):**
  - a periodic logical JSON backup through `DataExporter`, independent of the SQLite format and the schema version;
  - rotation (for example, the last 3);
  - verify that a new backup decodes before an older good one is rotated out;
  - restore by `uuid` merge through `DataImporter` (reuses Phase 15);
  - Delete All Data clears them;
  - kept in their own folder, not in `RecoveredStores/`.

  Afterwards the `corruptFile` variant gains "Restore automatic backup from <date>". Needs a new requirement (REC-17) and `/gsd-phase` insert. This protects against corruption, in-place schema amendment and failed migration alike.
- **Salvaging readable rows from a corrupt SQLite file** (SQLite-level recovery): a future requirement. Removed from REC-01 by D-14.
- **StartupErrorView visual design and copy polish** (owner scope change at plan time, 2026-12-11): later phase; the owner designs it in a separate UI project. Phase 14 ships a functional-only blocking screen (plain SwiftUI, standard layout, short plain English copy, every D-09..D-14 action wired). The view takes a value-type screen model and an event closure from the logic layer, so the redesign touches only the view. No requirement ID is dropped.

### Pending owner actions (before planning)
1. Provide the App Store support email address (D-12).
2. Approve the REQUIREMENTS/ROADMAP updates: amend REC-01 (D-14); interpret REC-05 per D-07; record REC-16 per D-18; add REC-17 and Phase 15.1.

</deferred>

---

*Phase: 14-store-recovery-hardening-safety-net*
*Context gathered: 2026-12-06*
