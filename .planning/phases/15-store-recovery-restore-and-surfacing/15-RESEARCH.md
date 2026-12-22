# Phase 15: Store recovery: restore and surfacing - Research

**Researched:** 2026-12-22
**Domain:** SwiftData snapshot reading, additive merge, SwiftUI surfacing, onboarding and profile state (iOS 27)
**Confidence:** HIGH for code behaviour and the measured SwiftData behaviour; MEDIUM for the owner's real snapshot, which nobody has opened yet

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Scope
- **D-01:** Build the full roadmap scope. Design the preview, merge and summary so that Phase 15.1 can feed them from a JSON backup as well as from a store snapshot: the screens and the merge must not depend on the data coming from a SQLite file.

#### Card and navigation (D10 resolved)
- **D-02:** The recovery card is the first item on Today, above the hero card. It is visible only while unhandled recovered data exists.
- **D-03:** A tap pushes the recovered-data screen inside the Today navigation stack, like Your Drinks in Insights. Settings pushes the same screen in its own stack.
- **D-04:** The card has no close button and cannot be hidden. It stays until the data is handled.
- **D-05:** Settings shows a separate recovered-data section as its first section, only while unhandled data exists.

#### Snapshot lifecycle
- **D-06:** Handling is one of: restore, successful export, dismiss (14 D-17). Each writes `handledAt` and starts the 30-day expiry. Manual delete works at once, after a destructive confirmation. A failed or cancelled export or restore is not handling.
- **D-07:** After handling, the Today card and the top Settings section disappear. A quiet row with the deletion date stays in the Settings Data section until the snapshot expires. It opens the same screen, so the user can restore again, export or delete at once. This clarifies success criterion 1.
- **D-08:** A snapshot that cannot be opened (corrupt, or a schema this build cannot read) still shows the card and the section. The screen explains that the data cannot be read and offers: save the raw files to Files, dismiss, delete. No restore and no counts. Do not claim a cause that the probes did not prove (14 D-03).
- **D-09:** A snapshot that opens and holds no drinks, no templates and no profile is not shown anywhere and is not deleted automatically. Delete All Data removes it. A snapshot with only a profile is not empty.

#### Preview and merge
- **D-10:** The preview shows numbers only: number of drinks, date range, how many are new, how many already exist, and whether the snapshot holds a profile. No list of drinks.
- **D-11:** Restore only adds what is missing. When the same `uuid` exists in current data, the current record always stays, also when the snapshot has a newer `modifiedDate`. `DataImporter` uses last-writer-wins today, so restore needs its own merge policy. The normal JSON import keeps last-writer-wins.
- **D-12 (D12 resolved):** The loss of the event-to-template link on restore is accepted. The app shows that link nowhere and creates no templates outside the import.
- **D-13:** The result appears on the same screen: the preview turns into a summary (added, skipped, rejected). VoiceOver announces it. No result alert.
- **D-14:** When Apple Health writing is on, the summary is followed by a question whether to write the restored drinks to Health, like the existing backfill question. Without a yes, nothing is written. Only the drinks added by this restore are offered. An existing sample for the same event `uuid` is reused, never duplicated.

#### Profile and onboarding (D4, D11 resolved)
- **D-15:** The app never creates a default profile after a recovery or a restore. Restore takes the profile from the snapshot only when no current profile exists. An existing profile is never changed by a restore.
- **D-16:** With onboarding done and no profile, Today and Insights keep everything that does not depend on the profile (drinks, calories, streaks). Limits, percentages and risk are replaced by a prompt to set up the profile. No number may come from the current WHO, male or 100 g fallbacks.
- **D-17:** Without a profile, amounts of alcohol are shown in grams of pure alcohol (density 0.789, independent of any guideline). Example: 500 ml at 5 % is 19.7 g. Display only; no formula changes. The owner confirmed this; the owner hand-verifies the values.
- **D-18:** The prompt opens a short profile sheet with sex, guideline and units, built from the existing onboarding parts. No welcome step and no Health step. Today, Insights and Settings use the same sheet. Settings shows the prompt instead of the endless spinner (OBS-C, REC-12).
- **D-19:** Delete All Data deletes the profile, sets `onboardingDone = false` in its own flow and shows onboarding, as ADR-0012 decision 3 requires. It no longer resets the profile to male, 70 kg and WHO. The flag changes only after the delete was saved. — **Reversibility:** costly — changes shipped behaviour, its tests and the confirmation text
- **D-20:** Delete All Data also clears `RecoveredStores/` and `PreMigrationBackups/` (REC-14), only after the delete was saved.

#### Device acceptance (D15 resolved)
- **D-21:** The restore is first rehearsed on a copy of the owner's app container on the simulator. Then the owner runs the real restore on the iPhone, after exporting a backup. The agent never runs it on the physical device.
- **D-22:** The container copy holds real health data. Keep it outside the repository, never commit it, never log its contents, and delete it after acceptance.
- **D-23:** Rehearse opening the copied snapshot at the start of the phase, before the restore UI is built. The snapshot may come from an in-place schema amendment, so the current `MigrationPlan` may refuse to open it. If it does, stop and ask the owner: the restore path would then not work for the only known real snapshot.

### Claude's Discretion

- Layout for several snapshots at once (each one is handled on its own) and how the card words it.
- The exact English copy, icons and tint, within existing design-system parts.
- How the work is split into types and services, the scratch-copy location and its cleanup.
- How other screens (Add Drink, Edit Drink, History) treat a missing profile, as long as D-16 and D-17 hold.
- Export format for a readable snapshot: the existing JSON backup is the default, so the normal import can read it.

### Deferred Ideas (OUT OF SCOPE)

- **Phase 15.1, automatic local backups (REC-17):** approved by the owner on 2026-12-22. Details in 14-CONTEXT "Deferred Ideas".
- Restore that keeps the drink-to-template link (REC-F01).
- Salvaging rows from a corrupt SQLite file.

#### Reviewed Todos (not folded)
- Diagnose Dashboard flash after sheet dismissal: Phase 18.
- The other matches (plan 0044 gate run, port device checks, contrast, dead code, chart cost and the rest) matched on generic words only and are unrelated to recovery.

`15-UI-SPEC.md` is approved and also locked, including its five owner decisions.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research support |
|----|-------------|------------------|
| REC-07 | While recovered data exists that the user has not handled, a non-modal notice is shown (Dashboard card and a Settings section) | Q2 (catalog), Q8 (navigation ownership), Pattern 4 |
| REC-08 | User can preview a recovered snapshot before restoring it (number of drinks, date range, how many are new and how many already exist) | Q1 (scratch reader), Q3 (merge plan) |
| REC-09 | User can restore a recovered snapshot by merging it into current data (deduplicated by `uuid`, nothing overwritten) and sees a summary of what was restored and skipped | Q3 (identity of old rows), Q4 (save and rollback), Q5 (Health) |
| REC-10 | User can export a recovered snapshot as a backup file | Q3 (common record type), "Export" under Q1 |
| REC-12 | Settings shows an explicit state instead of an endless spinner when no user profile exists (OBS-C) | Q6, Q9 (view identity in Settings) |
| REC-13 | After a recovery or restore, the onboarding flag and the user profile are consistent (ADR-0012); guideline numbers are never silently computed from a profile the user did not set or restore | Q6 (full fallback list), Q7 |
| REC-14 | Delete All Data also clears the recovery snapshots and pre-migration backups | Q9 |
</phase_requirements>

## Project Constraints (from CLAUDE.md / AGENTS.md)

- Apple documentation through Xcode MCP first; Xcode MCP for builds and tests, always with a `workspaceIdentifier` resolved at run time. No command-line `xcodebuild` in the main checkout without the owner.
- Never start the full test suite. Propose it. This phase meets the "recommended" criteria (more than 3 test classes, shared data layer).
- Simulator only. The agent never runs anything on the physical iPhone.
- SwiftUI only. No new UIKit. The shell tab bar may be maintained, not extended.
- `@Observable`, SwiftData, no repository layer (ADR-0004). System capabilities behind a protocol (ADR-0008).
- No schema change in this phase. If one appears necessary, it is a new `SchemaVN` plus a stage, never an edit.
- No network, no third-party SDK, no health data in logs. `os.Logger`, subsystem `com.drinkpulse.app`. Every `try?` needs a reason comment; no empty `catch`.
- No force-unwrap or `try!` in production. Zero warnings. Files at most 300 lines, one concept per file.
- Strings through `String(localized:)`, English only. Accessibility labels, AX5, Reduce Motion.
- Tests: Domain 100%, view models at least 90%, services at least 85%. At least one UI test per user-facing feature. UI tests that launch the app use XCTest (FB25692723). Test folders mirror the source tree.
- The owner hand-verifies every calculation change. D-17 changes display only; say so in the plan.
- Living docs are part of the change. No push without explicit approval. No AI attribution in commits.

## Summary

Phase 14 left almost everything needed on disk: the folder layout, the manifest with an unused `handledAt`, the 30-day expiry, the raw-file export and the diagnosis tools. What is missing is a reader that opens a **copy** of a snapshot, a merge that only adds, and the screens. Measurements in this session show that the reader works: a second `ModelContainer` on a scratch copy coexists with the live one, can run off the main actor, leaves the original folder unchanged, and must be writable, because `allowsSave: false` fails when a migration is pending.

Three findings change the plan. **First, rows from schema V1 get a new random `uuid` on every opening**, because the V1 to V2 stage assigns `UUID()`. Preview, restore, second restore and export would each see different identities, and a second restore would duplicate every drink. V2 and later are stable. **Second, SwiftData traps the process when a stored enum value is unknown** (measured, crash report read). Because D-04 and D-09 make the app read the snapshot at every launch, one such row would crash the app at every launch. A persisted "reading" marker is needed. **Third, `uuid` matching cannot find drinks that came back by another route**, such as a JSON or CSV import after the loss. That may apply to the owner's data and must be counted in the rehearsal.

**Primary recommendation:** Rehearse the owner's snapshot first with a throwaway snippet, then build one `nonisolated` scratch reader that returns `ExportBundle`-style records, one pure merge plan used by both preview and restore, and one shared `@MainActor @Observable` recovery model that owns catalog, previews and the running restore.

## Architectural Responsibility Map

This is a single-process app, so the tiers are its own layers.

| Capability | Primary tier | Secondary tier | Rationale |
|------------|-------------|----------------|-----------|
| List, classify, mark handled, delete snapshot folders | `Domain/Persistence` (`nonisolated`, `StoreFileOps`) | - | Same place as manifest and retention |
| Open a snapshot on a scratch copy | `Domain/Persistence` (`nonisolated`, background) | - | File and SwiftData work; returns plain values |
| Merge plan (new / existing / rejected) | `Domain/DataTransfer` (pure, `nonisolated`) | - | D-01: does not know where records come from |
| Apply the merge, save, roll back | `Domain/DataTransfer` (`@MainActor`, context passed in) | Recovery model | Matches `DataImporter`, `DeleteAllData` |
| Catalog state, running restore, result | Recovery model in `Services/` or `Features/Recovery/` (`@MainActor @Observable`) | Shell environment | Must outlive the screen (UI-SPEC section 3) |
| Health backfill of added drinks | `Services/HealthService` | Recovery screen | Existing service |
| No-profile rules | View models and `RowUnitContext` | Views | Views must not know fallbacks |
| Onboarding cover, tab selection | `RootShellView` | Environment action | ADR-0012, ADR-0014 |

## Standard Stack

No packages. Everything is in the iOS 27 SDK or in the app.

| Part | Use |
|------|-----|
| SwiftData `ModelContainer`, `ModelConfiguration(schema:url:allowsSave:cloudKitDatabase:)`, `SchemaMigrationPlan` | Open the scratch copy |
| SwiftUI `navigationDestination(item:)`, `fileExporter`, `confirmationDialog`, `ContentUnavailableView` | Screens (UI-SPEC) |
| `AccessibilityNotification.Announcement` | Results (already used in `InsightsView`) |
| CryptoKit `SHA256` | Stable identity for V1 rows. System framework, not used in the app yet (searched: no `import CryptoKit`) |

**Reuse as is:** `StoreFileSet`, `StoreFileOps`, `StoreCopyExport`, `FileProtection.copy`, `StoreMetadataReader`, `StorageCapacityService`, `RecoveryManifest.read`, `RecoveryRetention`, `ImportValidation`, `HealthService.backfill`, `BackupDocument`, `NavigationCard` styling, `OnboardingChoiceRow`, `OnboardingCard`, `RecordDeduplicator`.

**Rejected alternatives**

| Instead of | Could use | Why not |
|------------|-----------|---------|
| Scratch copy | Open the snapshot in place | Migration rewrites the file; a closing handle can touch `-wal`. L1-e forbids it |
| `allowsSave: false` | Read-only open | Measured: fails with `SwiftDataError ... loadIssueModelContainer` when a migration is pending |
| New merge type | Policy flag in `DataImporter` | `DataImporter` counts while mutating, swallows fetch errors, always overwrites the profile and merges templates by last-writer-wins. A flag would branch in four places |
| `@ModelActor` reader | Plain `nonisolated` function in a background task | One call, one result, then release. An actor would keep the container alive |

## Package Legitimacy Audit

Not applicable: this phase installs no external packages.

## Answers to the Planning Questions

### Q1. Opening a snapshot

**Confidence: HIGH (measured), except where marked.**

Measurements: `RunCodeSnippet`, iPhone 18 Pro simulator, iOS 27.3, synthetic stores, live V5 container open the whole time.

| Question | Result |
|----------|--------|
| V2 copy opened twice with `MigrationPlan` | 3 rows each time, **same** uuids, all distinct |
| V1 copy opened twice with `MigrationPlan` | 3 rows each time, **different** uuids |
| V1 copy without a plan | 3 rows, only **1** distinct uuid (shared default) |
| `allowsSave: false` with a pending migration | Throws `SwiftDataError ... loadIssueModelContainer` |
| Original folder after the openings | Unchanged |
| Unknown schema (V3 drinks + V1 profile) with the plan | Throws `unknownDataStoreSchema` |
| The same file without a plan | Opens: all rows, distinct uuids, profile kept |
| Live container afterwards | Insert, save and count correct |
| Open and count 5,000 rows in `Task.detached` | 0.012 s, not on the main thread |
| Insert and save 5,000 rows on the main context | 0.408 s (simulator; a device may be slower) |
| Stored category changed to a **known** value | Reads correctly |
| Stored category changed to an **unknown** value | Fetch works and other fields read. **Reading `category` traps** (`EXC_BREAKPOINT`, `_assertionFailure`, called from SwiftData) |

**Procedure**

1. Run in a background task. Everything is `nonisolated`; the app target defaults to `MainActor` isolation (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`), so new pure and background types must say `nonisolated`.
2. Read the schema version from the **original** main file with `StoreMetadataReader.read(at:)`. It returned `["1.0.0"]` for a V1 store.
3. Check free space. The copy needs 1 x S plus migration work. Use `StoragePreflight.check`; it is stricter than needed (max of 4.5 x S and 50 MB) but already tested. Not enough space gives the unreadable state with Try Again, as UI-SPEC section 3 foresees.
4. Create `tmp/RecoveredStoreScratch-<hex>/`. Copy every present file of the `StoreFileSet` (main, `-wal`, `-shm`). A copy without `-wal` loses recent drinks. Call `FileProtection.copy` for each file.
5. Open with `ModelConfiguration(schema:url:cloudKitDatabase: .none)`, `allowsSave` left at `true`, and `MigrationPlan`.
6. Fetch with `try` (never `try?`) and map to records.
7. Release context and container inside `autoreleasepool`, then delete the folder in `defer`. After release the folder still held `default.store`, `-shm` and `-wal`, and deletion worked.

`CurrentSchemaDigest.swift:16-33` is the in-repo precedent for a throwaway second container.

**Sendable:** `ModelContext` and models never leave the function. `ExportRecord`, `TemplateRecord` and `ProfileRecord` are internal `nonisolated` structs of plain values. Their `init(from:)` model mappers are `@MainActor` (`ExportRecord.swift:59-60`, `ProfileRecord.swift`), so the reader needs `nonisolated` versions. Making the existing ones `nonisolated` is the smaller change if the compiler accepts it `[ASSUMED]`.

**Location and cleanup.** Use the temporary directory: it is not backed up, and the system may purge it, but Apple gives no moment for that and says to delete temporary files as soon as they are not needed `[CITED: /documentation/Foundation/using-the-file-system-effectively#Store-short-lived-files]`. After a crash the folder stays, so sweep `RecoveredStoreScratch-*` and leftover `StoreCopyExport-*` once at launch, before the first read.

**Protection.** The default class is complete until first user authentication `[CITED: /documentation/UIKit/encrypting-your-app-s-files]`. Carry the source class; do not weaken it. If the device locks during a read, the read may fail; treat it as unreadable with Try Again.

**Crash-loop guard (new requirement for the plan).** Before a read, store the folder name in `UserDefaults`; clear it when the read returns or throws. If the marker is present at launch, do not read that folder automatically: show it as unreadable. Try Again on the screen may read it again. The unknown-enum case is unlikely in practice (the category list was only extended in commit `7bb9951e`), but a trap cannot be caught, and this code runs at every launch.

**Unknown-schema fallback.** Measured to work on a scratch copy without a plan. Limits: V1-shaped rows share one uuid, and `creationDate` stays 1970 because `v2ToV3.didMigrate` does not run (repair: `creationDate = consumptionDate`). Do not build it unless the rehearsal needs it: D-23 says stop and ask.

**Reuse of the Phase 14 tools.** `StoreProbe`, `StoreDiagnosis` and `QuiescentStoreReader` work on a scratch copy, but the screen names no cause, so they are only useful for the log category. `quick_check` rc 14 on a WAL store without sidecars is not proof of corruption.

**Export.** `BackupExport.init` accepts models only (`BackupExport.swift:14`). Add an initializer from records with a custom file name.
- Keep the `leftOutCount` rule for non-finite amounts.
- Also drop unusable prices. `JSONEncoder` throws on a non-finite price too, and the current filter checks only volume and strength (`BackupExport.swift:16`). From code reading; not run.
- Use `BackupDocument` with `fileExporter`, not `writeTempFile`, whose file is never removed.

### Q2. Snapshot catalog

**Confidence: HIGH.**

- Root: `Application Support/RecoveredStores` (`StoreBootstrap.swift:50-53`).
- Folder names in circulation:
  - `<timestamp>-<8 hex>`: `folderName ?? "\(timestamp)-\(UUID().uuidString.prefix(8))"` (`StoreBootstrap.swift:79-81`);
  - `<timestamp>` only, written by builds before commit `9c360ca1`;
  - `<timestamp>-evidence-<id>` (`StoreRollback.swift:154-157`).
- `timestamp` is ISO 8601 UTC with `:` replaced by `-`, for example `2026-11-09T12-34-56Z`. Parse the first 20 characters, put the colons back at positions 13 and 16, use `ISO8601DateFormatter`. Anything else gives no date, and UI-SPEC then shows no detail line.
- Files keep their names, normally `default.store`. Find the main file through the known store name, not by "first file in the folder", because `manifest.json` lies next to it.

Manifest `[VERIFIED: drinkpulse/Domain/Persistence/RecoveryManifest.swift:6-18]`:

```swift
enum Kind: String, Codable, Sendable {
    /// Failed-migration files kept for diagnosis; not user data.
    case evidence
    /// A data-bearing copy the user still has to handle.
    case snapshot
}
static let fileName = "manifest.json"
var formatVersion = 1
var kind: Kind
var createdBuild: BuildIdentity?
var handledAt: Date?
```

- `read(in:)` returns `RecoveryManifest(kind: .snapshot, createdBuild: nil, handledAt: nil)` for a missing or undecodable file and never writes (`:22-29`).
- **Handling a folder without a manifest:** read, set `handledAt = now`, `write(to:)`. This creates `manifest.json` with kind `snapshot`. The write is atomic. If it fails, the copy stays unhandled and the screen shows the failure text.
- Afterwards `prune` deletes the folder when `now >= handledAt.addingTimeInterval(snapshotRetention)`, with `snapshotRetention: TimeInterval = 30 * 86_400` (`RecoveryRetention.swift:10,32-34`). `prune` runs only after a successful open, before the UI exists, so it cannot race a preview.
- The comments at `RecoveryManifest.swift:20-21` and `:31` become wrong and must change.
- Hide evidence with `manifest.kind == .evidence`, never by folder name. A failed evidence manifest write makes evidence look like a snapshot; 15-CONTEXT accepts that.
- `prune` treats a stray file in the root as a snapshot. The catalog must skip entries that are not directories or hold no main store file. **Recommendation:** ignore a folder without a main store file, because there is nothing to save or restore. Log only a count.
- Paths come only from `listDirectory` of the root. Views receive an opaque id, never a URL.

### Q3. Merge

**Confidence: HIGH for code and uuid stability; MEDIUM for the V1 proposal, which is a design.**

**Today (`DataImporter.swift`)**

| Step | Behaviour | Restore needs |
|------|-----------|---------------|
| Same uuid (:47-56) | Newer `modifiedDate` wins | Current record always stays (D-11) |
| uuid missing (:58-63) | Skip when the content matches | Same idea for V1 rows, see below |
| Existing fetch (:30, :130) | `(try? ...) ?? []` | Must throw: an empty list would make every drink "new" |
| Templates (:128-155) | Last-writer-wins, invalid ones skipped silently | Insert missing only |
| Profile (:158-166) | Always overwritten or created | Only when none exists (D-15) |
| Save | None; caller saves | Explicit save, rollback on failure |

**Common value (D-01).** `ExportBundle` with `ExportRecord`, `TemplateRecord`, `ProfileRecord` already describes everything restore needs. The SQLite reader produces it, and Phase 15.1 decodes it from JSON. `ExportRecord` has no `healthKitUUID`, so restored drinks start unlinked, which is what the HealthKit rule in AGENTS.md wants.

**One plan for preview and restore.** A pure function takes the records and the set of existing uuids and returns new, existing and rejected. Preview shows its counts. Restore computes it again against fresh data and applies it. The summary shows the applied counts (UI-SPEC section 3).

**Counting so that the numbers add up**
1. Normalize identity (V1 rows).
2. Collapse duplicate uuids inside the snapshot to the newest `modifiedDate` (ADR-0010 rule).
3. `Drinks` is the count after step 2.
4. Existing uuid: "already in the app", also when the snapshot record is invalid.
5. Otherwise an unknown category or a non-nil `invalidField`: "can't be restored".
6. Otherwise new. An unusable price drops only the price (`hasUnusablePrice`, `ExportRecord.swift:48`).

Checking "existing" before "invalid" differs from `DataImporter`, which validates first. It is right here: that drink is in the app already.

**uuid of old rows (critical)**

| Source | uuid | Stable between openings |
|--------|------|-------------------------|
| V2 to V5 | Stored | Yes (measured for V2) |
| V1 | `event.uuid = UUID()` in `v1ToV2.didMigrate` (`MigrationPlan.swift:30-33`) | **No** (measured) |
| V1 without a plan | Shared default | All rows equal (measured) |

Do not change the frozen migration stage. In the reader, when the original metadata says V1, replace each uuid with a deterministic one: SHA-256 over date, volume, strength, quantity and category, plus an ordinal among identical rows, first 16 bytes as the uuid. Use fixed encodings (`timeIntervalSinceReferenceDate.bitPattern`). Never use `Hasher`; it is seeded per process. The same rule covers a JSON record without a uuid. Give templates the same treatment with name, category, volume and strength.

For V1 rows, additionally apply `DataImporter.isDuplicate` against current data (within 1 s, same volume, strength within 0.001, same quantity). Without it, drinks from the same V1 store that were migrated in place earlier (random uuids) would appear twice.

**Drinks that returned by another route.** D-11 and REC-09 match by uuid. If the user re-imported an old backup without uuids, or a DrinkControl CSV, the same drinks exist with other uuids, and a restore adds them again. The preview would honestly say "new", but the result is a duplicated history. Count this in the rehearsal and ask the owner only if the number is above 0 (Open Question 1).

**Origin of the owner's snapshot (inference).** Commit `cce2cb70` (2026-06-28) says V2 was amended in place and the store was then moved aside. The original V2 was frozen afterwards as `SchemaV2`, so the snapshot is probably an exact V2 store, which opens and has stable uuids. The move-aside code is older than versioned schemas, so an older shape is possible. Only the rehearsal can tell.

### Q4. Save and rollback

**Confidence: HIGH for code and documentation.**

- `mainContext` autosaves by default; a manual `ModelContext(container)` does not `[CITED: /documentation/SwiftData/ModelContext/autosaveEnabled]`. The app never sets it.
- `rollback()` discards pending inserts and deletes and restores changed models `[CITED: /documentation/SwiftData/ModelContext]`. It would also discard unsaved user edits. So flush first, as `DeleteAllData.swift:34` does: `if context.hasChanges { try save(context) }`.
- Then insert everything and `try context.save()` with **no `await` in between**, so neither autosave nor another main-actor task can run in the middle. On error: `rollback()`, return the failure, do not write `handledAt`.
- Write `handledAt` only after the save. If that write fails after a good save, the drinks are in the app and the copy stays unhandled. Show the summary, keep Dismiss available, and log the error category. A second restore then adds nothing.
- After a restore `RecordDeduplicator.sweep` is not needed: only unknown uuids are inserted, and a profile only when none exists. The sweep at the next launch (`ShellStartup.run`) finds nothing.
- Other work on `.active`: `reminderService.scheduleIfEnabled()` and `weeklySummaryService.scheduleIfEnabled(context:)` (`RootShellView`). Neither reads the profile or saves. Restored drinks can change the next weekly summary; that is correct.
- Inject `save` as a closure, as `DeleteAllData.run` does, so that tests can force a failure.

### Q5. Apple Health after a restore

**Confidence: HIGH.**

- `backfill(_:)` writes the events it gets, one after another, and returns nothing (`HealthService.swift:68-72`). Restricting it means passing only the events inserted by this restore. Keep their uuids in the restore result and fetch them again when the user taps Add.
- `performWrite` skips 0% drinks (`guard LowAlcoholChoice(abv: event.abv) != .zero`), reuses `store.sampleUUID(forEventUUID:)` and otherwise saves a sample (`:91-107`). So D-14's "reused, never duplicated" already holds, provided the uuid is stable. For V1 rows that depends on the deterministic uuid.
- Offer only drinks where `LowAlcoholChoice(abv:) != .zero`; otherwise the success check can never pass.
- After `backfill`, save the context, because it sets `healthKitUUID` (pattern: `HealthSection.swift:76-100`). Success means that every offered drink has a `healthKitUUID`.
- Show the question only when `HealthWriteHooks.isEnabled` and `authorizationStatus() == .authorized`. Without the second check, `performWrite` could open the system permission sheet.
- `performWrite` logs `error.localizedDescription`. Do not add more detail in new code.

### Q6. Every place that needs a profile

**Confidence: HIGH. Found by a search of the app target. There is no widget target and no app group.**

| Location | Without a profile today | Required |
|----------|-------------------------|----------|
| `DashboardViewModel.swift:21` | 20 g / 100 g limits | No limits, percent or risk |
| `DashboardViewModel.swift:155-156` | `.standardDrinks`, `.who`, so density 0.8 | `.grams`, density 0.789 |
| `DashboardView.swift:32,38,80-84` | Limits card, weekly alert card, guideline in subtitle | Prompt card; no alert; date only |
| `TodayHeroCard.swift:65-67,85,88-99` | Limit line, status, gauge, spoken status | Removed |
| `ThisWeekCard.swift:13,17,43-55,71-81` | Limit 20, risk colours, percents, rule | Accent bars, no percent or rule, scale by highest day |
| `LogFeedback.swift:21-25` | Warning from default limits | Always `.success` |
| `InsightsViewModel.swift:14,122,123,126,129-135,185-188,192-203` | 0.8, `.male`, `.who`, 100, six-guideline comparison | 0.789, no limits; comparison becomes the prompt (`InsightsView.swift:59`) |
| `InsightsViewModel+Formatting.swift:8` | `"%.0f g"` | One decimal: `AlcoholUnit.grams.formattedValue` |
| `InsightsViewModel+Formatting.swift:14,19,27,37` | Mixed unit fallbacks | Grams |
| `InsightsViewModel+Formatting.swift:41` | `?? "EUR"` | `CurrencyCatalog.defaultCode`, for consistency (not required by D-16) |
| `InsightsViewModel+Formatting.swift:59,64` | Check mark on WHO | None |
| `InsightsViewModel+Announcement.swift:14` | `.standardDrinks` | Grams |
| `InsightsViewModel+HealthMetrics.swift:17` | Calories | No change; independent of density |
| `InsightsViewModel+YourDrinksText.swift:128,196` | Through `modeDensity`; `.metric` | Grams; volume unit may stay metric |
| `RowUnitContext.swift:9-11` | `.standardDrinks`, `.who`, `.metric` | `.grams`; rest unused in grams |
| `HistoryCalendarQueryView.swift:46-51` | 20 g | 0; `HistoryCalendarMarks` then returns no marks |
| `DrinkDetailInputView.swift:55,56,67,75,76`, `EditEventView.swift:56-61`, `DrinkTypeListView.swift:24` | Step 5, metric, default currency, `.standardDrinks`, `.who` | `.grams`; input defaults may stay |
| `SettingsView.swift:9-13` | `ProgressView()` | Full form with the prompt section |
| `WeeklySummaryService`, `HealthService` | Do not read a profile | No change |

**Make it structural.** Set `modeDensity` and `alcoholUnit` from `profile == nil ? .grams : ...`, and make the limits optional (`GuidelineLimits?`). Then the compiler shows each reader. `effectiveDailyLimitGrams == 0` already hides the rule in `AlcoholAreaChart` and gives `.safe`, but `.safe` is still a risk colour (green), so the views need an explicit branch.

`AlcoholUnit.grams` uses density 0.789 and one decimal, so 500 ml at 5% shows `19.7 g`. No formula changes.

**`fetchOrCreate`** (`UserProfileStore.swift:10-19`) has no caller in the app, only `UserProfileStoreTests` (42-108). Remove it with those tests: it is the one function that would break D-15.

**Creators of a profile:** `OnboardingViewModel.swift:50`, `DataImporter.swift:162`, `UserProfileStore.swift:15` (unused), `UITestSeed.swift:105`, previews. New ones: restore and the profile sheet. Both must check again at save time that no profile exists.

**Several profiles:** `deduplicated(in:)` keeps the newest `modifiedDate`, deletes the others and does not save (`:21-35`). It never creates one.

### Q7. Onboarding and shell

**Confidence: HIGH for code; two points are marked as assumptions.**

- The flag is `@AppStorage(AppStorageKeys.onboardingDone)`, key `"dp_onboarding_done"` (`AppStorageKeys.swift:4`). `showsOnboarding` is `@State`, set once at start (`RootShellView.swift:189`), and is what presents the cover. `onFinish` sets the flag, then hides the cover.
- `replayOnboarding()` (Debug, `RootShellView.swift:214-219`) is the pattern: `selectedTab = .home`, `firstRunRevealed = false`, `showsOnboarding = true`.
- **Add a "restart onboarding" action** next to `OnboardingReplayAction`, not Debug-only, and pass it through `ShellEnvironment`. Tab pages are separate hosting controllers and do not inherit the environment (`ShellEnvironment.swift:6-10`).
- **Order after a saved delete:** set `onboardingDone = false` at once; clear files; if something remains, show the one alert and call the action from its OK button; otherwise call it at once. With the flag written first, a kill during the alert still leads to onboarding. No `@Query` observer writes the flag (ADR-0012 decision 4).
- The flag write belongs to the delete flow, which gets it as an injected closure or `UserDefaults`, so that a unit test can prove "only after the save".
- Presenting a cover while an alert is still closing can fail. Present from the alert's action and pin it with a UI test `[ASSUMED risk]`.
- `OnboardingView` keeps its view model in `@State`. A cover that is presented again should get a new one `[ASSUMED]`; the second-run UI test must prove it.
- `complete(into:)` inserts a profile and saves; a failed save is only logged (`OnboardingViewModel.swift:47-61`). That can create "setup done, no profile", which the new prompt now covers.
- In the second run the Health step shows the stored toggles (`healthWriteEnabled`, `weeklySummaryEnabled`), because UI-SPEC section 8 leaves app settings alone.
- The completion haptic fires again on the second run. That is correct.
- Pending notification actions already wait while `showsOnboarding` is true.

### Q8. Navigation stability

**Confidence: HIGH for code and Apple guidance.**

- Each tab is `NavigationStack { content().syncsTabBarVisibility() }` without a path. `TabBarVisibility` reads the UIKit stack, so a pushed screen hides the tab bar with no extra work.
- `NavigationCard` uses `NavigationLink { destination() }`. If the card disappears, its destination goes too. So the recovery card must be a button with the same look, and the push must be state.
- Put `@State private var openCopy: ...?` in `DashboardView` and `SettingsView`, and attach `navigationDestination(item:)` to the root content, outside the `Form`. Apple: do not put this modifier inside a lazy container such as `List` or `LazyVStack` `[CITED: /documentation/SwiftUI/View/navigationDestination(item:destination:)]`.
- Use one enum value for both targets (list, or one copy by id). The list pushes a copy with its own destination, attached outside its `Form`.
- The list closes only when it is visible and no unhandled copy is left. It must not close under an open copy, so check in `onAppear`, not in a plain `onChange`.
- The pushed value is a plain id. Apple advises against model types in navigation state `[CITED: /documentation/SwiftUI/Understanding-the-navigation-stack]`.

### Q9. Delete All Data

**Confidence: HIGH.**

**Today (`DeleteAllData.swift`):** flush (:34), fetch, remove Health samples (:41), delete drinks and templates, **reset** the profile (:49-59), save, `rollback()` on error, then `StoreBootstrap.clearRecoveredStores` (:67), which hides errors with `try?` (`StoreBootstrap.swift:112-115`).

**Changes**
1. Before step 1: stop new previews and restores, and wait for a running one. The merge itself has no `await`, so the wait is for the reader. Then remove scratch folders.
2. Delete **all** `UserProfile` rows instead of resetting one. The `profile:` parameter goes away.
3. After the save: set the flag, clear `RecoveredStores` and `PreMigrationBackups`, and return whether something remains. Extend the outcome to `.deleted(healthRemovalIncomplete:copiesRemain:)`.
4. `clearRecoveredStores` must throw or return a result. A missing folder is success. This also settles 14-REVIEW IN-02.
5. Tell the recovery model to reload, so that the card disappears.

**`PreMigrationBackups` and the state file.** Deleting the folder is safe. `ensureBackup` checks that the recorded backup exists (`:40-43`), so an old `state.lastBackup` only leads to a new backup. A leftover `.opening` journal with a missing backup is handled as "Journal names a missing backup — no rollback" and cleared (`StoreOpenCoordinator+Failure.swift:40-44`). After a successful launch no journal is active. Do not delete the state file.

**View identity trap.** `SettingsView.swift:9-13` switches between `SettingsForm` and `ProgressView` on `profiles.first`. When the profile is deleted, that switch destroys `DeleteAllDataSection` with its alert state while its task runs, and the "copies remain" alert is never shown. Use **one** `Form` with conditions inside, and keep `DataSection` and `DeleteAllDataSection` at a stable position.

**Second run.** "Choose Delete All Data again" must work with zero drinks and no profile. The code has no guard against that; keep it so.

### Q10. UI tests and seeds

**Confidence: HIGH.**

- `-dp_uitest` gives an in-memory store (`UITestSeed.swift:91-97`). Fixtures always insert a profile (`:101-111`) and are skipped with `-dp_force_onboarding YES`. "Setup done, no profile" exists only through `-dp_uitest_delete_profile_midsession YES`.
- `prune` does not run for the in-memory container.
- Launch arguments override values the app writes `[CITED: /documentation/Foundation/UserDefaults/argumentDomain]`. With `-dp_onboarding_done YES`, a later `onboardingDone = false` still reads `true`. So the cover must depend on `showsOnboarding`. A test of "onboarding after relaunch" must start the second launch without the argument.
- `ShellStartup` seeds again when the store has no drinks. If `onAppear` runs again after the cover closes, the data comes back. Seed once per process `[ASSUMED risk]`.

**New file `UITestSeed+Recovery.swift`** (`UITestSeed.swift` has 285 lines). Point the recovery root to a temporary folder that is reset at each launch, and build the state from one argument, for example `-dp_uitest_recovery <readable|unreadable|several|handled|empty>`:

| Seed | Content |
|------|---------|
| readable | On-disk store with synthetic drinks: some with uuids of the live fixtures, some new, one invalid |
| unreadable | Garbage bytes as `default.store` (idea from `UITestSeed+StoreFailure`) |
| several | Two readable, one unreadable |
| handled | Readable plus a manifest with `handledAt` |
| no profile | Separate argument: fixtures without a profile |

Fixture drinks need fixed uuids, or "already in the app" cannot be tested. Every hook needs the Release stub at the end of `UITestSeed.swift`.

**Tests that D-19 and D-20 change**
- `DeleteAllDataTests`: `run_resetsProfileToDefaults_andTouchesIt` (becomes "deletes the profile"), `run_clearsRecoverySnapshots_onlyAfterTheSave` (add backups and flag), `run_deletesEventsAndTemplates_whenProfileIsNil`, and every call with `profile:`.
- `DeleteAllDataTests+Failures.run_restoresProfile_whenSaveThrows`: the deleted profile must be back after rollback.
- `ConsumptionEvent+DetachedTests.swift:49`: call signature.
- `DeleteAllDataUITests`: `test_deleteAll_confirm_emptiesHistory_andLeavesNoAlert` and `test_deleteAll_healthFailure_showsHealthWarning_andStillEmptiesHistory` now end in onboarding. `test_deleteAll_storeFailure_showsErrorAlert_andKeepsHistory` stays.

**Tests that D-16 and D-17 change**
- `DashboardViewModelTests+Formatting`: `alcoholUnit_fallsBackToStandardDrinks_whenNoProfile` (:28), `guidelineChoice_fallsBackToWHO_whenNoProfile` (:34), `heroEyebrow_isStandardDrinksToday_whenNoProfile` (:130).
- `InsightsViewModelTests`: `limits_custom_usesDefaultWeeklyGoalWhenNoProfile` (+Aggregates:210), `formattedValue_noProfile_returnsGramsString` (+Navigation:135; "42 g" becomes "42.0 g"), `test_comparisonRowMarker_defaultsToWHO_whenProfileIsNil` (+GuidelineRowLabels:49).
- `RowUnitContextTests.init_nilProfile_usesEventRowFallbacks` (:16).
- `LogFeedbackTests.test_feedback_isWarning_withoutProfile_usesViewModelDefaults` (:57).
- Check for hidden use of the fallbacks: `DashboardViewModelTests` :164-262, `+Metrics` :13-49 and :84, `+PeriodWindows` :22, :30, :89, and `ScreenComputePerformanceTests`.

**Must stay green:** `OnboardingAuthorityUITests.test_midSessionProfileDeletion_staysOnRootShell_doesNotResetToOnboarding`, `RecoveryRetentionTests.prune_keepsFolderWithoutManifest_andWritesNoManifest`, `HistoryCalendarMarksTests.test_marks_zeroLimit_isEmpty`.

**Fixtures to reuse:** `MigrationFixtures` (V1 to V5 stores, `seedV1IdenticalEventsStore`), `StoreFailureFixture`, `E2EStore`, `OnboardingWalk` for the second run.

### Q11. Rehearsal (D-21 to D-23)

**Confidence: MEDIUM. The steps come from documentation and code. Nothing was run on real data.**

**Copy, by the owner**
1. Export a backup in the app (Settings > Export All Data) and keep it.
2. Download the app's container from the iPhone. Apple describes this for the Devices and Simulators window and calls the result an `.xcappdata` package `[CITED: /documentation/Xcode/customizing-the-build-schemes-for-a-project#Configure-the-runtime-environment-for-built-products]`. Current Xcode documentation manages devices in **Device Hub**, and its pages do not mention a container download. The owner should look in both places. If neither offers it, stop and agree on another way.
3. Save it outside the repository, in a folder that is not synced to a cloud. Avoid Documents and Desktop, which macOS may guard and iCloud may sync. Apple's page suggests adding the package to the project: **do not** (D-22).

**Open it without showing content.** First task of the phase; needs no new production code. Use `RunCodeSnippet` with the folder path typed into the snippet, so nothing enters the repository. The snippet copies the file set to a temporary folder, opens the copy, and prints **only**:
- version identifiers from the metadata;
- opened yes or no, and the error **type and case name**, never the full error or its `userInfo`;
- number of drinks, templates and profiles, and number of distinct uuids;
- number of rows with invalid values;
- number new and existing by uuid against a copy of the live store from the same container;
- number of "new" drinks that match a current drink by content (Q3).

No dates, amounts, names, notes or prices. A simulator process can normally read Mac paths `[ASSUMED]`; if not, copy the files into the simulator's container. A trap ends the snippet with "Preview service no longer running" and leaves its temporary folder behind in the previews device; remove it. That leftover would hold **real health data**, so delete it before anything else.

**Decision point:** if it does not open, stop and ask (D-23). Offer the measured fallback without a plan.

**Full rehearsal at the end:** put the container into the simulator app, either with the scheme option Run > Options > App Data (do not commit the scheme change), or by copying the files into the folder given by `xcrun simctl get_app_container <udid> com.haniewicz.drinkpulse data` with the app stopped. Then restore, compare counts, restore again (0 new expected) and export. Take no screenshots into the repository.

**Afterwards:** delete the container copy, erase the simulator app data and the previews copy. The owner then runs the restore on the iPhone.

### Q12. File sizes

| File | Lines | Advice |
|------|-------|--------|
| `UITestSeed.swift` | 285 | Only add the Release stub; new code in `+Recovery` |
| `RootShellView.swift` | 263 | Move the restart action to its own file |
| `EditEventView.swift` | 248 | One-line change only |
| `HealthService.swift` | 221 | No change expected |
| `DataSection.swift` | 214 | Quiet rows as a separate view |
| `InsightsViewModel.swift` | 205 | Room for the optional limits |
| `DrinkDetailInputView.swift` | 200 | One-line change |
| `DashboardViewModel.swift` | 182 | Fine |
| `RecordDeduplicatorTests` | 298 | Do not add tests here |
| `DashboardViewModelTests` | 273 | New `+NoProfile` file |
| `InsightsViewModelTests` | 263 | New `+NoProfile` file |
| `SettingsUITests` | 263 | New `RecoveredDataUITests` |
| `HealthWriteHooksUITests` | 259 | New file for the restore question |

### Q13. Documents that will be wrong

- `docs/architecture.md`: Delete All Data "resets and touches the profile" (~162-166); onboarding flag "in the future" (~261-268); `clearRecoveredStores` (~585-587); retention "handling it (Phase 15)" (~668-673); `UserProfileStore` fetch-or-create (~684-700); data transfer (~752-769); Today, Insights, Settings.
- `docs/domain.md`: UserProfile and fetch-or-create (:287-303); resolving limits (:447); profile upsert (:550-555). Add the display rule without a profile.
- `README.md` :57-58, :97. `.planning/PROJECT.md` :215-228, :368, :489. REQUIREMENTS, ROADMAP, STATE.
- `.claude/context/open-questions.md` :186-202, `current-focus.md`, `docs/DEVLOG.md`.
- **New ADR 0018:** additive restore policy (current record always wins), stable identity for V1 rows, no default profile, Delete All Data restarts onboarding. ADR-0010, 0012 and 0017 are accepted and frozen, so the new ADR refers to them.

## Architecture Patterns

### Data flow

```
RecoveredStores/<folder>          (15.1) JSON backup
        |                                 |
  Catalog: list, manifest, date           |
        |                                 |
  Scratch reader (background)             |
  copy -> open -> map -> release -> delete|
        |                                 |
        +-----> ExportBundle records <----+
                      |
        +-------------+---------------+
        |                             |
   MergePlan (pure)               BackupExport -> fileExporter
   new / existing / rejected          |
        |                             v
   Preview values                 mark handled
        |
   [Restore] -> new plan on fresh data -> insert -> save
        |                                    | fails
        |                                    v
        |                                rollback, preview stays
        v
   mark handled -> summary -> Health question -> backfill(added only) -> save
```

### Recommended structure

```
Domain/Persistence/Recovery/
  RecoveredCopyCatalog.swift        list, date, mark handled, delete
  RecoveredCopyReader.swift         scratch copy to records
  RecoveredScratch.swift            folder names, sweep, read marker
Domain/DataTransfer/
  MergePlan.swift                   pure classification
  MergePlan+LegacyIdentity.swift    stable uuid for old rows
  RestoreMerge.swift                @MainActor apply, save, rollback
Features/Recovery/
  RecoveredDataModel.swift          shared state
  RecoveredDataView.swift, RecoveredDataListView.swift
  Components/                       card, sections, summary, Health, unreadable
Features/ProfileSetup/
  ProfilePromptCard.swift, ProfileSetupSheet.swift, ProfileSetupViewModel.swift
```

New folders in existing layers. `docs/architecture.md` must describe `Features/Recovery` and `Features/ProfileSetup`.

### Patterns

1. **Copy, read, release.** No container or model outlives the reader function.
2. **Plan, then apply.** One pure function decides; preview and restore both use it.
3. **State above the screen.** The recovery model is created at shell level and passed through `ShellEnvironment`. The restore task belongs to it.
4. **Push by state.** The pushed value belongs to the tab's root view.
5. **Lazy reading at launch.** Read copies after the first frame, one at a time, at low priority. Handled copies need reading too, because the quiet row shows their number of drinks. Cache results in memory only.
6. **Absent, not zero.** Without a profile, limits are `nil`.

### Anti-patterns

- Opening or migrating the original folder.
- Replacing the live store file with the snapshot.
- Reading a snapshot on the main actor, or in a view's `body` or `init`.
- Building a profile with default values to simplify a view.
- Writing the drink count into `manifest.json`: health data in a file that exists to be simple.
- Passing URLs or `ModelContext` to the recovered-data screen (breaks D-01).

## Don't Hand-Roll

| Problem | Do not build | Use |
|---------|--------------|-----|
| Copying a SQLite file set | Own list of suffixes | `StoreFileSet`, `StoreFileOps` |
| Reading old schemas | SQL queries | `MigrationPlan` on the copy |
| Raw file export | New exporter | `StoreCopyExport` plus the "all files saved" check of `StartupErrorScreenModel.exportEvent(for:)` |
| JSON backup | New format | `ExportBundle`, `BackupExport`, `BackupDocument` |
| Value limits | New checks | `ImportValidation`, `ExportRecord.invalidField`, `PriceLimits` |
| Expiry | New timer | `RecoveryRetention.prune` |
| Health duplicates | New query | `HealthService.backfill` |
| Hash | `Hasher` or own mixing | CryptoKit `SHA256` |

## Common Pitfalls

1. **Random uuids for V1 rows.** A second restore duplicates the history. Test: open a V1 fixture twice, expect equal uuids; restore twice, expect 0 new.
2. **Crash at every launch** when a snapshot traps SwiftData. Use the read marker. Test: with the marker set, the reader is not called.
3. **`allowsSave: false`.** Looks safer, fails for every older schema.
4. **Copy without `-wal`.** Newest drinks are missing, no error. Test with an open writer, so that the WAL has content.
5. **Swallowed fetch.** `(try? fetch) ?? []` makes everything new. Use `try`.
6. **Rollback eats user edits.** Flush first.
7. **`SettingsView` branch change** destroys the delete alert (Q9).
8. **The card pops its own screen** when the copy is handled (Q8).
9. **Launch arguments win over writes** in UI tests (Q10).
10. **`.safe` is green.** No limit must mean no colour, not "safe".
11. **Main-actor default isolation.** A helper without `nonisolated` silently moves the read to the main thread or fails to compile.
12. **Entrance order.** Cards on Today use `firstRunReveal(order)` starting at 0. The recovery card or prompt must not leave a gap or a duplicate.
13. **Scratch leftovers after a crash** contain the full history. Sweep at launch.
14. **`fileExporter` sets `isPresented` to false before `onCompletion`.** Do not clean up or mark handled from `isPresented`; use the completion and `onCancellation`.
15. **Two profiles.** Restore and the sheet each check again before inserting.

## Code Examples

Sketches. New names are proposals and have not been compiled in this form. The open, release and background parts were run as snippets.

### Read a copy

```swift
// Source: measured 2026-12-22; ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)
nonisolated enum RecoveredCopyReader {
    static func read(storeURL: URL, scratch: URL, ops: StoreFileOps = .live) throws -> ExportBundle {
        defer { removeScratch(scratch, ops: ops) }          // logs a category on failure
        try ops.makeDirectory(scratch)
        for file in StoreFileSet(storeURL: storeURL).presentFiles(using: ops) {
            let copy = scratch.appendingPathComponent(file.lastPathComponent)
            try ops.copy(file, copy)
            FileProtection.copy(from: file, to: copy)
        }
        let copyURL = scratch.appendingPathComponent(storeURL.lastPathComponent)
        return try autoreleasepool {
            let schema = Schema([ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self])
            let configuration = ModelConfiguration(schema: schema, url: copyURL, cloudKitDatabase: .none)
            let container = try ModelContainer(
                for: schema, migrationPlan: MigrationPlan.self, configurations: [configuration]
            )
            return try withExtendedLifetime(container) { try bundle(from: ModelContext(container)) }
        }
    }
}
```

### Merge plan

```swift
nonisolated struct MergePlan: Sendable {
    private(set) var new: [ExportRecord] = []
    private(set) var existingCount = 0
    private(set) var rejectedCount = 0
    var total: Int { new.count + existingCount + rejectedCount }

    /// `records` have a uuid each, and each uuid occurs once.
    init(records: [ExportRecord], existing: Set<UUID>) {
        for record in records {
            if let uuid = record.uuid, existing.contains(uuid) {
                existingCount += 1
            } else if DrinkCategory(rawValue: record.category) == nil || record.invalidField != nil {
                rejectedCount += 1
            } else {
                new.append(record)
            }
        }
    }
}
```

### Apply

```swift
@MainActor
static func apply(_ bundle: ExportBundle, in context: ModelContext,
                  save: (ModelContext) throws -> Void = { try $0.save() }) throws -> RestoreResult {
    if context.hasChanges { try save(context) }             // keep earlier user edits
    let current = try context.fetch(FetchDescriptor<ConsumptionEvent>())
    let plan = MergePlan(records: bundle.events, existing: Set(current.map(\.uuid)))
    do {
        // Insert plan.new, missing templates, and the profile only when none exists. No await here.
        try save(context)
    } catch {
        context.rollback()
        throw error
    }
    return RestoreResult(plan)                              // carries the added uuids for Health
}
```

### Mark as handled

```swift
var manifest = RecoveryManifest.read(in: folder)   // missing manifest reads as a snapshot
manifest.handledAt = now
try manifest.write(to: folder)                     // atomic; creates the file when missing
```

## State of the Art

| Old | Current | Effect here |
|-----|---------|-------------|
| Move the store aside on any open error | Typed blocking screen, verified backup, evidence (Phase 14, ADR-0017) | New snapshots appear only by accident; pre-v1.5 folders remain |
| Profile reset on Delete All Data | Profile deleted, onboarding again (D-19) | Settings and shell need the no-profile state |
| Devices and Simulators window | Device Hub in current Xcode documentation | Location of the container download must be checked by the owner |

## Recommended Plan Split

| Plan | Wave | Depends on | Content | Requirements |
|------|------|-----------|---------|--------------|
| **15-01** Rehearsal and reading | 1 | - | **Task 1: owner checkpoint, rehearsal by snippet (D-23). Stop if the copy does not open.** Then catalog, reader, scratch sweep, read marker, V1 identity, manifest handling | Base for REC-07 to REC-10 |
| **15-02** No profile | 1 | - | Fallback removal, grams, prompt card, profile sheet, single Settings form, remove `fetchOrCreate`, UI tests | REC-12, REC-13 |
| **15-03** Preview, restore, export | 2 | 15-01 | Merge plan, apply, recovery model, recovered-data screen with all states, export, dismiss, delete, unreadable. Reachable from the Settings section, so that it is a complete slice | REC-08, REC-09, REC-10 |
| **15-04** Surfacing and Health | 3 | 15-02, 15-03 | Today card, list, quiet row, navigation stability, Health question, accessibility audit | REC-07, D-14 |
| **15-05** Delete All Data and acceptance | 4 | 15-02, 15-03, 15-04 | Delete flow, alerts, onboarding restart, copies cleared, ADR 0018, living docs, simulator rehearsal, owner's restore on the iPhone | REC-13, REC-14, D-21 |

- 15-01 and 15-02 touch different files. If the rehearsal stops 15-01, 15-02 can continue.
- 15-02 and 15-03 both change `SettingsView`; the wave order avoids the conflict.
- 15-03 is the largest. If it grows, move export and the unreadable state to 15-04.
- Propose a full-suite run at the end of 15-05. The owner decides.

## Risks to Raise with the Owner

1. The only known real snapshot may not open. A tested way out exists, but it is a decision (D-23).
2. A restore may duplicate drinks that came back through an import (Open Question 1).
3. During the rehearsal, a crash can leave real health data in a simulator folder. The procedure includes the cleanup.
4. After a restore, a drink deleted on purpose comes back. Accepted in 15-CONTEXT and stated on the screen.
5. After Delete All Data, onboarding shows the old Health and weekly-summary switches.

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|-------|---------|---------------|
| A1 | The owner's snapshot is an exact V2 store | Q3 | The plan stops at the checkpoint; fallback or no restore |
| A2 | A cover that is presented again gets a new onboarding view model | Q7 | The second run starts at the last step; reset it by identity |
| A3 | Presenting the cover from the alert's OK works reliably | Q7 | Onboarding does not appear until relaunch; present after the alert has closed |
| A4 | `onAppear` of the shell may run again after a cover | Q10 | Only affects test seeding; the guard is harmless |
| A5 | A simulator process can read a Mac path outside the sandbox | Q11 | Copy the files into the simulator first |
| A6 | Xcode 27.3 still offers the container download | Q11 | Another way to copy is needed |
| A7 | The `@MainActor` record mappers can become `nonisolated` | Q1 | Write separate mappers |
| A8 | Timings on a device are acceptable | Q1 | Show the loading state longer; no design change |
| A9 | A non-finite price makes the JSON export throw | Q1 | The extra filter is harmless |
| A10 | V3 and V4 rows keep their uuid between openings, as V2 rows do | Q3 | From code: later stages do not write `uuid`. Cover with fixtures |

## Open Questions (RESOLVED)

Handled in the plans: 1, 2 and 4 in 15-01 Tasks 1 and 2 (owner checkpoint and rehearsal), 3 in 15-01 Task 5 (D-06 taken literally).

1. **Drinks that exist under another uuid.** Known: matching is by uuid (D-11, REC-09). Unclear: whether the owner re-imported data after the loss. Recommendation: count it in the rehearsal. If above 0, ask whether restore should also treat a content match (same second, volume, strength, quantity) as "already in the app". That extends D-11.
2. **The snapshot does not open.** Recommendation: offer the scratch-only opening without a migration plan (measured to work for one unknown schema).
3. **Handling a copy again.** D-06 says that each action writes `handledAt` and starts the 30 days. Recommendation: follow it literally, so a second restore or export moves the date. No question needed unless the owner disagrees.
4. **Content matching for V1 rows.** Needed so that a V1 copy does not duplicate drinks migrated in place. It is a narrow addition to D-11. Ask only if the rehearsal shows a V1 store; otherwise record it in ADR 0018.

## Environment Availability

| Dependency | Needed for | Available | Note |
|------------|-----------|-----------|------|
| Xcode with MCP, project open | Build, tests, snippets | Yes | Workspace found this session |
| iPhone 18 Pro simulator, iOS 27.3 | Tests, rehearsal | Yes | Active destination; two physical iPhones are also listed, check before each run |
| Owner's container copy | D-21 to D-23 | **No** | Owner must provide it. Blocks 15-01 task 1 and the acceptance |
| HealthKit | D-14 | Test double in UI tests | Real check on the owner's device |

## Security Domain

`security_enforcement: true`, ASVS level 1.

| ASVS category | Applies | Control |
|---------------|---------|---------|
| V2 Authentication, V3 Session, V4 Access control | No | No accounts, one user |
| V5 Input validation | Yes | `ImportValidation`, category check, tolerant manifest decoding, read marker |
| V6 Cryptography | Limited | System file protection only. SHA-256 gives an identity, not secrecy |
| V7 Errors and logging | Yes | Category and counts only |
| V8 Data protection | Yes | Copies in `tmp`, protection class carried over, deleted at once, swept at launch |
| V12 Files | Yes | Fixed roots, names only from the directory listing |

| Threat | STRIDE | Mitigation |
|--------|--------|------------|
| Scratch or export copy left in `tmp` with the full history | Information disclosure | `defer`, cleanup after success, failure and cancel, sweep at launch |
| Health data in logs or test output | Information disclosure | No records, dates, folder names or paths in logs. Error type only; a SwiftData error text may contain a path |
| Real container in the repository | Information disclosure | Outside the repository, deleted after acceptance, `git status` before each commit |
| Damaged snapshot traps the app at each launch | Denial of service | Read marker |
| Wrong folder deleted | Tampering | Delete only a direct child of the root that the catalog listed; confirm first |
| Copies remain after Delete All Data | Information disclosure | Returned failure, one alert, retry possible |
| Exported file | Information disclosure | The user chooses the place; privacy note shown; no automatic upload |

## Sources

### Primary (HIGH)
- App source, read this session; line numbers as of commit `cab87e9e`.
- Five `RunCodeSnippet` runs on 2026-12-22 with synthetic data, plus the crash report of the unknown-category run.
- Phase 14 documents, ADR-0004, 0008 (Decision section), 0010, 0012, 0017, `15-CONTEXT.md`, `15-UI-SPEC.md`.

### Apple documentation (Xcode MCP DocumentationSearch, 2026-12-22)
- `/documentation/SwiftData/ModelConfiguration/init(_:schema:url:allowsSave:cloudKitDatabase:)`
- `/documentation/SwiftData/ModelContext`, `/documentation/SwiftData/ModelContext/autosaveEnabled`
- `/documentation/SwiftData/ModelContainer`, `/documentation/SwiftData/Syncing-model-data-across-a-persons-devices` (`autoreleasepool` to release a container)
- `/documentation/SwiftUI/View/navigationDestination(item:destination:)`, `/documentation/SwiftUI/Understanding-the-navigation-stack`
- `/documentation/SwiftUI/View/fileExporter(isPresented:document:contentType:defaultFilename:onCompletion:onCancellation:)`
- `/documentation/UIKit/encrypting-your-app-s-files`, `/documentation/Foundation/URLFileProtection`
- `/documentation/Foundation/using-the-file-system-effectively#Store-short-lived-files`
- `/documentation/Foundation/UserDefaults/argumentDomain`
- `/documentation/Xcode/customizing-the-build-schemes-for-a-project`, `/documentation/Xcode/managing-apps-on-devices`, `/documentation/Xcode/device-hub`

### Not checked
- `fullScreenCover` presentation right after an alert (A3).
- No build, test, preview or UI run was done for this document.

## Metadata

**Confidence**
- Reading a snapshot: HIGH, measured on the simulator.
- Merge and save: HIGH for current code; MEDIUM for the V1 identity design.
- No-profile list: HIGH.
- Onboarding and shell: MEDIUM to HIGH; A2 and A3 need a UI test.
- Rehearsal: MEDIUM; depends on the owner's data and tools.

**Research date:** 2026-12-22
**Valid until:** 2027-01-21, or until the next Xcode or iOS release, or until the named files change
