# Technology Stack: v1.5 Reliability Hardening

**Project:** DrinkPulse (SwiftUI + SwiftData, iOS 27.0 minimum, Xcode 27.2 / Swift 6.4, Swift 6 strict concurrency)
**Researched:** 2026-12-06
**Mode:** Ecosystem (what Apple APIs, error types and tooling the five v1.5 items need)
**Overall confidence:** MEDIUM-HIGH. API surface and availability are HIGH (Apple docs and SDK headers). Several behaviors were measured empirically (marked EMPIRICAL); anything that needs a physical device is marked UNVERIFIED.

There is nothing to install. v1.5 adds zero packages, zero third-party SDKs, and no network use. Every API below ships in the iOS 27.2 SDK.

---

## Headline findings (these change the plan)

1. **`ModelContainer.init` errors carry no NSError domain or code to allowlist on.** On the iOS 27.2 simulator every open failure is a `SwiftDataError` whose NSError bridge is `domain = "SwiftData.SwiftDataError"`, `code = 1`, `userInfo = [:]`, with no `NSUnderlyingErrorKey` (EMPIRICAL, probe on iPhone 18 Pro simulator, 2026-12-06). `unknownDataStoreSchema` and `loadIssueModelContainer` both bridge to code 1, so the code cannot tell them apart. The only reliable discriminator is `SwiftDataError` value equality (`==`, or `~=` in a `catch` pattern). The Core Data codes named in the brief (134100, 134110, 134130, 134140, 134020) never reach app code through `ModelContainer.init`. The current log line in `StoreBootstrap.swift` (`domain`, `code`) therefore always prints the same two values and carries no diagnostic information.
2. **The allowlist must be keyed on `SwiftDataError` identity plus pre-open and post-failure file inspection, not on error codes.** `loadIssueModelContainer` is a catch-all: garbage bytes, a truncated header, an unreadable file (chmod 000) and a read-only directory all produce exactly the same value (EMPIRICAL). Classification has to come from looking at the files, not at the error.
3. **iOS 27 adds `SwiftDataError.unknownDataStoreSchema`.** This is the exact error class of the owner's lost store (a store whose schema hash matches nothing in the migration plan). Before iOS 27, the same condition throws `loadIssueModelContainer`. Apple's own guidance lists "consider whether the data store should be recreated" last, after "add the missing schema version" and "provide a custom migration stage". The app must never auto-move a store aside for this error.
4. **Silent-data-loss hazards exist that throw no error at all** (EMPIRICAL): a 0-byte main file opens as a fresh empty store; a copy of only the `.sqlite` file without its `-wal` opens fine with 0 of 200 events. Any restore or backup feature must treat main, `-wal` and `-shm` as one unit.
5. **A3-1 as written ("`#Index` as SchemaV6 plus a MigrationStage") would not create the index on existing stores.** Adding `#Index` does not change the entity version hash, so SwiftData sees no model change and runs no migration. Only fresh stores get the index. Pairing `#Index` with `@Attribute(hashModifier:)` changes the hash and makes the lightweight stage actually build the index (EMPIRICAL, macOS 27.2.1 host with the Xcode 27.2 SwiftData; see section 5). This must be re-confirmed on the iOS simulator in the phase.

---

## 1. SwiftData container-open errors (L1)

### 1.1 The errors, with availability

`SwiftDataError` is a struct (`Error, Hashable, Sendable`) of static constants, not an enum, and exposes no underlying error, code or userInfo. Source: Apple doc `/documentation/SwiftData/SwiftDataError` and the iOS 27.2 SDK `SwiftData.swiftinterface`.

| Value | Availability | Meaning for DrinkPulse | Safe to move store aside? |
|-------|--------------|------------------------|---------------------------|
| `.unknownDataStoreSchema` | iOS 27.0+ (doc: "only thrown on processes linked on or after iOS 27; on earlier versions `loadIssueModelContainer` is thrown instead") | Store schema matches neither the current schema nor any schema in the plan. The amended-`VersionedSchema` case. EMPIRICAL: thrown when opening a V5 store with a plan that only lists V1-V4. | **No.** Preserve the store, tell the user, offer explicit "start fresh" with a snapshot. |
| `.backwardMigration` | iOS 17.0+ (no discussion text in the doc) | Store is newer than the schema in this build (downgrade or older TestFlight build). EMPIRICAL: thrown when opening a V5 store with schema V4 and the full plan. | **No.** The data is healthy; the app build is old. |
| `.unknownSchema` | iOS 17.0+ (no discussion text) | Not reproduced. Meaning undocumented. | **No** (treat like the two above until proven otherwise). |
| `.loadIssueModelContainer` | iOS 17.0+ (no discussion text) | Catch-all. EMPIRICAL: garbage file, truncated file, chmod 000 file, read-only directory without a store all map here. | **Only after file inspection proves corruption** (see 1.3). |
| `.configurationFileNameTooLong`, `.configurationFileNameContainsInvalidCharacters`, `.configurationSchemaNotFoundInContainerSchema`, `.duplicateConfiguration` | iOS 17.0+ | Programmer errors in `ModelConfiguration`. Not data problems. | **No.** |

`static func ~= (SwiftDataError, any Error) -> Bool` exists since iOS 18.0 (SDK interface), so `catch SwiftDataError.unknownDataStoreSchema { ... }` works in a `do/catch`. On iOS 27.0 minimum there is no availability gate to worry about.

Apple docs: https://developer.apple.com/documentation/swiftdata/swiftdataerror and https://developer.apple.com/documentation/swiftdata/swiftdataerror/unknowndatastoreschema (availability read from the DocC JSON, iOS 27.0).

### 1.2 Core Data error codes (reference only, they do not surface from `ModelContainer`)

Verified against the iOS 27.2 SDK header `CoreData.framework/Headers/CoreDataErrors.h`. Useful only for the pre-open probe in 1.4 (`metadataForPersistentStore` and direct Core Data calls DO throw these).

| Constant | Value | Notes |
|----------|-------|-------|
| `NSPersistentStoreInvalidTypeError` | 134000 | Observed for a 0-byte file via `metadataForPersistentStore` |
| `NSPersistentStoreIncompatibleSchemaError` | 134020 | "database level errors i.e. missing table, no permissions" |
| `NSCoreDataError` | 134060 | Generic (appears in the v1.2 research as the typical `localizedDescription` leak) |
| `NSPersistentStoreOpenError` | 134080 | |
| `NSPersistentStoreIncompatibleVersionHashError` | 134100 | Hash mismatch |
| `NSMigrationError` | 134110 | |
| `NSMigrationMissingSourceModelError` | 134130 | |
| `NSMigrationMissingMappingModelError` | 134140 | |
| `NSSQLiteError` | 134180 | |
| `NSManagedObjectModelReferenceNotFoundError` | 134504 | |
| `NSStagedMigrationFrameworkVersionMismatchError` | 134505 | Store metadata needs updating for staged migration |
| `NSStagedMigrationBackwardMigrationError` | 134506 | Core Data twin of `backwardMigration` |

Also observed through the pre-open probe (EMPIRICAL): `NSCocoaErrorDomain 259` (`NSFileReadCorruptFileError`, garbage file), `NSCocoaErrorDomain 260` (`NSFileReadNoSuchFileError`, missing file AND, misleadingly, a chmod 000 file), `NSSQLiteErrorDomain 11` (`SQLITE_CORRUPT`, damaged data pages). `NSFileReadNoPermissionError` (257) and `NSFileWriteOutOfSpaceError` (640) are standard Foundation codes but were not observed (UNVERIFIED).

### 1.3 Allowlist design that the evidence supports

Do not allowlist by error code. Use a three-stage classifier owned by `Domain/Persistence/` and called from `StoreBootstrap`:

1. **Preflight (before `ModelContainer.init`)**: read-only checks on the three store files (see 1.4). Produces `StoreHealth`: `.absent`, `.healthyOrUnknown`, `.migrationPending`, `.unreadableNow` (permission or protection), `.lowSpace`, `.provenCorrupt`, `.foreignSchema`.
2. **Open**: `do { try ModelContainer(...) } catch SwiftDataError.unknownDataStoreSchema / .backwardMigration / .unknownSchema { -> preserve + typed failure } catch SwiftDataError.loadIssueModelContainer { -> run post-failure diagnostics } catch { -> typed .unknown failure }`.
3. **Post-failure diagnostics** (only for `loadIssueModelContainer`): re-run the file probes. Only `.provenCorrupt` (SQLite `SQLITE_NOTADB` 26 or `SQLITE_CORRUPT` 11 from a direct read-only open, or a non-empty file whose first 16 bytes are not `SQLite format 3\0`) may move the store aside automatically. Every other outcome keeps the store in place and routes to a typed failure with Retry.

This is a product decision for the roadmap: even `.provenCorrupt` could require user consent. The code path must be built so "automatic" can be dialed to "ask first" by changing one switch.

### 1.4 Pre-open inspection APIs

| API | Availability | Use | Evidence |
|-----|--------------|-----|----------|
| `NSPersistentStoreCoordinator.metadataForPersistentStore(ofType:at:options:)` (class func, throws) and the `type: NSPersistentStore.StoreType` variant | Core Data (long-standing) | Reads store metadata without opening a container. Returns `NSStoreModelVersionHashes` (per-entity hashes), `NSStoreUUID`, `NSStoreType`, framework versions. EMPIRICAL: works on a healthy SwiftData store; throws `NSSQLiteErrorDomain 11` for damaged pages, `NSCocoaErrorDomain 259` for garbage, `134000` for empty, `260` for missing and for chmod 000. | Apple doc `/documentation/CoreData/NSPersistentStoreCoordinator/metadataForPersistentStore(ofType:at:options:)` |
| `NSManagedObjectModel.makeManagedObjectModel(for: [any PersistentModel.Type])` | Referenced in Apple's SwiftData "Syncing model data across a person's devices" article | Builds the Core Data model SwiftData uses, from model types. Compiles and works on the Xcode 27.2 toolchain (EMPIRICAL, macOS host). Not found by grep in the iOS SDK interface files, so confirm it compiles for the iOS target in the phase (UNVERIFIED for iOS target). | Apple doc `/documentation/SwiftData/Syncing-model-data-across-a-persons-devices` |
| `NSManagedObjectModel.isConfiguration(withName:compatibleWithStoreMetadata:)` | Core Data | EMPIRICAL: returns `true` when the model built from the same types matches the store metadata. Lets the preflight answer "does the live schema match this store" without opening it. | Apple doc `/documentation/CoreData/NSManagedObjectModel/isConfiguration(withName:compatibleWithStoreMetadata:)` |
| `NSManagedObjectModel.entityVersionHashesByName` | Core Data | Per-entity hashes of a model. EMPIRICAL: identical hashes in store metadata and model for the same types. Also the basis of the golden-hash guard in section 6. | Apple doc `/documentation/CoreData/NSManagedObjectModel/entityVersionHashesByName` |
| `import SQLite3` (`sqlite3_open_v2` read-only, `PRAGMA quick_check`) | System library in the SDK (documented at sqlite.org, not in Apple DocC) | EMPIRICAL: `quick_check` on a healthy store returns "ok"; on damaged data pages the step returns rc 11; on garbage `prepare` returns rc 26 (`SQLITE_NOTADB`); on an unreadable file `open` returns rc 14 (`SQLITE_CANTOPEN`). This is the only probe that distinguishes "corrupt" from "no permission" (the Core Data metadata call reports both as 260). | EMPIRICAL probe; MEDIUM confidence because no Apple doc page exists |
| `FileHandle` read of the first 16 bytes | Foundation | Header check: `SQLite format 3\0`. Cheap, no extra framework. Distinguishes garbage and truncation from a valid file. | Foundation |
| `FileManager.isReadableFile(atPath:)`, `URLResourceValues.volumeAvailableCapacityForImportantUsage` | Foundation | Permission and free-space preflight (disk-full is not reproducible on the simulator; UNVERIFIED). | Apple doc `/documentation/CoreFoundation/kCFURLVolumeAvailableCapacityForImportantUsageKey` |

**Owner decision needed:** AGENTS.md says "Persistence: SwiftData. Do NOT propose CoreData." The calls above are read-only metadata and model-hash probes on the SQLite file SwiftData already owns. They do not create a Core Data stack and do not replace SwiftData. If the owner reads the rule as forbidding any `import CoreData`, the fallback is pure `SQLite3` (read `Z_METADATA` for the hashes plist). That is more code and less documented. Recommend asking for an explicit OK for read-only Core Data metadata calls.

### 1.5 Protected data and locked-device opens

- **Default protection class is `completeUntilFirstUserAuthentication`.** Apple doc for `NSPersistentStoreFileProtectionKey`: default for apps built for iOS 5.0 and later. `drinkpulse.entitlements` contains only the two HealthKit keys and no `com.apple.developer.default-data-protection`, so the store uses the default. The store is unreadable only between device boot and the first unlock.
- **`UIApplication.isProtectedDataAvailable`** (iOS 4.0+, `nonisolated`, safe to read off the main thread): doc says `false` when data protection is on and the device is locked, and that files with the `complete` or `completeUnlessOpen` class are unreadable then. It is therefore **over-strict for class C files** after the first unlock (the files are readable but the property is `false` while locked). Do not gate the container load on it. Use it as an input to messaging only.
- **Retry trigger:** `UIApplication.protectedDataDidBecomeAvailableNotification` (long-standing) or, on iOS 26+, the typed `UIApplication.ProtectedDataDidBecomeAvailableMessage` (`NotificationCenter.MainActorMessage`). Wrap behind a `Services/` protocol per the services-layer rule so view models do not touch `UIApplication`.
- **Gate that matters:** a header read of the store file. If the open fails with a permission-class error (EPERM/EACCES), classify `.unreadableNow`, do not touch the files, wait for the availability signal, then reload. The exact errno that data protection produces on a locked device cannot be reproduced on the simulator (UNVERIFIED, needs a physical device after a reboot without unlocking). The scene-bound `.task` in `drinkpulseApp` only loads the container once a scene appears, which lowers the likelihood but does not remove it (prewarm, background launches).
- **Do not weaken protection.** Moving or copying store files preserves their class on the same volume for moves; new copies take the container default. Do not call `setAttributes([.protectionKey: ...])` to a weaker class.

### 1.6 Backup, restore and the sidecar rule

- **Files that make up the store:** `X.sqlite`, `X.sqlite-wal`, `X.sqlite-shm`. EMPIRICAL: a copy of the main file alone opens with **0 events** and no error, while main+wal(+shm) copies open with all 200. Never copy or restore a subset.
- **When no container is open (failed open, or before the first open of a launch):** move or copy all three files with `FileManager`. This is consistent because no connection holds the WAL. This is what `StoreBootstrap.recoverStore` already does; keep it. For a pre-migration safety copy use `FileManager.copyItem` of all three files into a sibling folder (for example `Application Support/RecoveredStores/pre-migration-<stamp>/`) before calling `ModelContainer.init` when preflight reports `.migrationPending`. That is cheap protection against the exact amended-schema failure.
- **When a container is alive (export, live backup):** `VACUUM INTO '<path>'` through `SQLite3` produced a single consolidated file with all 200 rows and no sidecars (EMPIRICAL). Needed only if a feature must copy a live store. For v1.5 it is optional.
- **Restore from `RecoveredStores/`:** only with no open container. Sequence: (1) snapshot the current live files into a new `RecoveredStores/` entry (never overwrite), (2) move the chosen snapshot's three files into the live location, (3) run preflight + open; if open fails, roll back to step 1's snapshot. Re-use `rollBack` and the injectable `moveItem` closure for tests. Replace the `Date`-stamp-plus-UUID folder naming only if restore UI needs a manifest; a small JSON manifest (reason enum, app build, schema hash digest, date) is enough and contains no health data.
- **Do not use** `NSPersistentStoreCoordinator.replacePersistentStore(at:...)`, `destroyPersistentStore(at:...)`, `migratePersistentStore(_:to:...)` or `NSPersistentStoreForceDestroyOption`. They require a Core Data coordinator, are not needed (file moves are enough and are already tested), and `destroy*` is destructive. Also do not use `ModelContainer.deleteAllData()`.
- **Exclusion from backup:** `URLResourceValues.isExcludedFromBackup` (Apple doc: "only useful for cache and other application support files not needed in a backup ... should not be used on user documents", and "set it each time you save a file"). `RecoveredStores/` holds personal health data that the user may need back, so leave it **included** in device backups. This is a product decision to record; the API exists if the owner decides otherwise.

### 1.7 Integration with the existing files

| File | Change |
|------|--------|
| `Domain/Persistence/StoreBootstrap.swift` | Replace the single `catch { recoverStore }` with the classifier of 1.3. Keep `recoverStore`, `rollBack`, `trimRecoveredStores`, the injectable `moveItem` and `recoveryRoot` (all already tested). Return a richer result than `(container, didRecover)`. |
| `Domain/Persistence/StartupError.swift` | Today `init(underlying:)` discards the error and always returns `.storeUnavailable`. Add typed cases: `.schemaUnknown`, `.storeNewerThanApp`, `.storeLockedUntilUnlock`, `.lowDiskSpace`, `.corruptionRecovered(...)`, `.recoveryFailed`, `.unknown`. Diagnostic strings must stay category-only (no paths, no `localizedDescription`). |
| `Domain/Persistence/ContainerLoadState.swift` | Add a state that carries a recovery notice, for example `.ready(ModelContainer, notice: RecoveryNotice?)`, so the shell can present the one-time user notice. |
| `drinkpulse/drinkpulseApp.swift` | `loadContainerIfNeeded` currently maps every failure to `.failed(StartupError(underlying:))`. Add the "wait for protected data, then reload" path and the post-recovery onboarding-flag reconciliation (after a store was replaced by a fresh one, `onboardingDone` in `UserDefaults` must not claim a completed onboarding for an empty store). |
| `Domain/Persistence/MigrationPlan.swift` | Unchanged for L1. Unit-test the error mapping by feeding crafted store files (garbage, empty, truncated, V5 store with a V1-V4 plan) through the real `ModelContainer`, as the probes did. Do not fake `SwiftDataError`. |
| `Features/Settings/SettingsView.swift` (OBS-C) | Replace the endless `ProgressView()` when `profiles.first == nil`: either get-or-create through the existing `UserProfileStore` (data-creating path: model and migration review plus the CloudKit and HealthKit forward-compat rules apply) or show `ContentUnavailableView` with a recovery action. Apple docs already cited in the OBS-C brief: `/documentation/SwiftUI/ProgressView`, `/documentation/SwiftUI/ContentUnavailableView`. |
| Logging | Log `SwiftDataError` case names and the `StoreHealth` enum (public), never `localizedDescription` (it can contain paths) and never NSError domain/code from `ModelContainer.init` (constant, useless). |

### 1.8 Confidence for section 1

| Claim | Confidence | Basis |
|-------|------------|-------|
| `SwiftDataError` values and iOS 27 availability | HIGH | Apple DocC JSON and SDK interface |
| No NSError domain/code/underlying from `ModelContainer.init` | HIGH on iOS 27.2 simulator | EMPIRICAL, 8 scenarios |
| `loadIssueModelContainer` is a catch-all | HIGH | EMPIRICAL |
| Locked-device error shape, disk-full error shape | LOW | Not reproducible without hardware; flagged UNVERIFIED |
| `SwiftDataError.unknownSchema` semantics | LOW | Undocumented, not reproduced |

---

## 2. `ModelConfiguration`, `ModelContainer`, `SchemaMigrationPlan`, `MigrationStage`, `VersionedSchema` (L1, A3-1)

| API | Availability | Note |
|-----|--------------|------|
| `ModelContainer.init(for: Schema, migrationPlan:, configurations:)` throws | iOS 17.0+ | The only entry point in use. Production passes the **unversioned** `Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])` plus `MigrationPlan.self`. Consequence: store metadata `NSStoreModelVersionIdentifiers` reads `1.0.0` (EMPIRICAL), so version identifiers cannot identify V1..V5. Identify versions by entity hashes. |
| `ModelConfiguration(_:schema:url:allowsSave:cloudKitDatabase:)` | iOS 17.0+ | `configuration.url` is how `StoreBootstrap` finds the files. `allowsSave: false` opens the store without writes. A read-only open is a candidate for a "safe mode" that cannot make a bad situation worse (UNVERIFIED as a recovery tool). |
| `SchemaMigrationPlan` (`schemas`, `stages`), `MigrationStage.lightweight(fromVersion:toVersion:)`, `MigrationStage.custom(...)` | iOS 17.0+ | Already used in V1..V5. |
| `VersionedSchema`, `Schema.Version` | iOS 17.0+ | `SchemaV5.swift` currently points at the **live** model classes (12 lines). That is only correct while V5 is the newest version. |
| `ModelContainer.storeIdentifier(forConfigurationNamed:)` | per DocC | Not needed. |

**Rule restated for the roadmap (AGENTS.md):** every `@Model` shape change is a new `VersionedSchema` plus a new `MigrationStage`; never amend a shipped version. SchemaV6 therefore starts with a task that freezes the current live shape as a nested, self-contained snapshot inside `SchemaV5` (same pattern as `SchemaV4.swift`) before any live-model edit.

---

## 3. `#Index` and its migration semantics (A3-1)

- **Availability:** macro `Index<T>(_:)` iOS 18.0+ (DocC JSON for `/documentation/SwiftData/Index(_:)-74ia2`, binary index form). A second overload takes `Schema.Index<T>.Types<T>...` (binary or R-tree). `Schema.Entity.indices` exposes the declared indexes.
- **EMPIRICAL results** (throwaway models in `/private/tmp/.../probe3`, compiled with the Xcode 27.2 toolchain and run on the macOS 27.2.1 host; same SwiftData as iOS 27.2 but **not run on the iOS simulator**, re-confirm there):

| Scenario | Entity hash | Opens existing 2000-row V1 store? | Index in `sqlite_master` afterwards |
|----------|-------------|-----------------------------------|-------------------------------------|
| Fresh store created with `#Index` model | `31a2...` (same as without index) | n/a | **Yes** (`Z_Item_SwiftDataIndexOnBinaryd`) |
| V1 store + V2 (`#Index` only) + plan `[V1,V2]` **no stage** | unchanged | Yes, 2000 rows | **No** |
| V1 store + V2 (`#Index` only) + plan `[V2]` only | unchanged | Yes, 2000 rows | not checked |
| V1 store + V2 (`#Index` only) + plan `[V1,V2]` **with** `.lightweight` stage | unchanged | Yes, 2000 rows | **No** |
| V1 store + V3 (`#Index` + `@Attribute(hashModifier: "...")`) + `.lightweight` stage | **changed** (`dcfe...`) | Yes, 2000 rows | **Yes** |

- **Conclusion:** `#Index` alone is hash-neutral. Existing stores keep working but never receive the index, with or without a stage. To deliver the index to existing devices, SchemaV6 must change the entity hash so a real migration runs: add `@Attribute(originalName: "timestamp", hashModifier: "...")` to `consumptionDate` (the `Attribute(_:originalName:hashModifier:)` signature is in the SwiftData DocC overview) together with `#Index<ConsumptionEvent>([\.consumptionDate])`, plus `MigrationStage.lightweight(fromVersion: SchemaV5.self, toVersion: SchemaV6.self)`.
- **Hash-neutral side benefit:** adding `#Index` alone cannot cause "unknown model version", so the owner's earlier fear applies only to shape changes, not to an index. The version bump is still required here, because of the hash modifier.
- **Open items for the phase (UNVERIFIED):** (a) confirm the same five rows on the iOS 27.2 simulator; (b) confirm `hashModifier` is CloudKit- and HealthKit-forward-compatible (it is local schema metadata; the CloudKit mirroring schema is derived from attributes and should be unaffected, but no doc says so); (c) the index name for `ConsumptionEvent` is expected to be `Z_ConsumptionEvent_SwiftDataIndexOnBinaryconsumptionDate` by analogy, assert via `SQLite3` in a migration test rather than trusting the guess; (d) measure the win with `OSSignposter` before and after (v1.3 research, A3-1, already demands this).
- **Test to add:** a migration test that builds a V5 store with real rows, migrates through `MigrationPlan` to V6, asserts row count preserved, entity hash differs from V5, and the index exists. This reuses the existing `makeContainerReportingRecovery` "didRecover == false" guard so a silent move-aside can never pass as a migration.

---

## 4. Locked-device, disk-full and corruption: what to expect on real hardware

| Condition | What the app sees from `ModelContainer.init` | Pre-open probe | Verified |
|-----------|---------------------------------------------|----------------|----------|
| Device booted, not yet unlocked (class C file) | Almost certainly `loadIssueModelContainer` | Header read fails with a permission-class error | UNVERIFIED (hardware) |
| Disk full during migration | Unknown (`loadIssueModelContainer` or a thrown Core Data save error, `SQLITE_FULL` 13, `NSFileWriteOutOfSpaceError` 640) | `volumeAvailableCapacityForImportantUsage` before migration | UNVERIFIED |
| Garbage or non-SQLite file | `loadIssueModelContainer` | Header mismatch, `SQLITE_NOTADB` 26, Cocoa 259 | EMPIRICAL |
| Truncated file (header page cut) | `loadIssueModelContainer` | Header read short, Cocoa error | EMPIRICAL |
| Damaged data pages with valid header | Failed on open-or-first-fetch with the same generic error (the probe did not separate the two) | `quick_check` rc 11, `NSSQLiteErrorDomain 11` | EMPIRICAL |
| Zero-byte main file | **Opens successfully as a new empty store** | Header read: empty file | EMPIRICAL |
| Main file only, WAL missing | **Opens successfully with committed data missing** | Compare WAL presence only if you know the store was live | EMPIRICAL |
| Unreadable file (chmod 000) | `loadIssueModelContainer` | `sqlite3_open_v2` rc 14; metadata API says "no such file" (misleading) | EMPIRICAL |
| Read-only directory, no store | `loadIssueModelContainer` | `isWritableFile` on the directory | EMPIRICAL |
| Store from a future build | `backwardMigration` | n/a | EMPIRICAL |
| Store from an unlisted schema | `unknownDataStoreSchema` | Hash not in any known schema | EMPIRICAL |

---

## 5. HealthWriteHooks (L2)

No new framework is needed. The change is error handling and ordering.

| API | Availability | Use |
|-----|--------------|-----|
| `ModelContext.save()` (throws), `ModelContext.hasChanges` | iOS 17.0+ | Replace `try? context.save()` at `HealthWriteHooks.swift` lines 15 and 24 with `do { try context.save() } catch { log + surface }`. Guard with `hasChanges` so a no-op save is not reported as work. |
| `os.Logger` (subsystem `com.drinkpulse.app`, category `healthwrite`) | iOS 14.0+ | Log failure category only. Never log the event, notes or timestamps. |
| `HKError.errorDatabaseInaccessible` | HealthKit doc | Apple doc: queries fail while the device is locked, but writes still succeed (cached and merged at unlock). So lock state is not a failure source for `HealthWriteHooks` writes; do not add lock handling there. |
| `HealthService.runSerial(_:)` (existing per-event-uuid chain) | in repo | The `save()` after `service.write/update` runs in a separate `Task` that is not on that chain, so an interleaved update then remove can read a stale `healthKitUUID`. Move the `save()` inside the serialized block, or make the hook return the chained task and have callers `await` it. |

Testability without a new library: add an injected `persist: () throws -> Void` (default `context.save`) so a test can force a failing save and assert the failure is logged and surfaced. Domain-layer 100 percent and Services at least 85 percent coverage targets still apply. The interleaved update/remove test uses the existing `HealthWriting` protocol fake (`UITestHealthStore` or a unit fake).

---

## 6. Guard against the root cause of the lost store (cross-cutting)

The only way the owner's store was lost is an in-place edit of a shipped `VersionedSchema`. A unit test can make that impossible to merge:

- For each frozen schema `SchemaV1...SchemaVn`, build `NSManagedObjectModel.makeManagedObjectModel(for: SchemaVk.models)` and compare `entityVersionHashesByName` to a golden table checked into `drinkpulseTests/Domain/Persistence/`. EMPIRICAL basis: model hashes equal store-metadata hashes for the same types.
- Risk: hash computation could change across OS or Xcode releases (UNVERIFIED). Mitigation: on a mismatch the test failure message instructs "if this is an OS bump, regenerate; if not, you amended a shipped schema". Treat it as a tripwire, not a spec.
- This test also gives the planner a mechanical definition of "snapshot-on-divergence" for SchemaV6: V5 snapshot hashes must equal the pre-change live hashes (the quick 261127-l7y plan already relied on this).

---

## 7. XCUITest stability (L3)

All APIs are in the Xcode 27.2 SDK. Doc URIs are Apple DocC paths.

| API / flag | Use | Source |
|------------|-----|--------|
| `XCUIElement.waitForExistence(timeout:)`, `waitForNonExistence(timeout:)`, `wait(for: KeyPath, toEqual:, timeout:)` | Replace fixed `sleep` and bare `.exists` reads. Returns `Bool`; always assert it. | `/documentation/XCUIAutomation/XCUIElement` ("Querying element state") |
| `XCTNSPredicateExpectation` with `await XCTWaiter.fulfillment(of:timeout:enforceOrder:)` | Conditions not expressible as one property (value text, hittable and enabled together). Doc: the async `fulfillment` is the concurrency-safe alternative; the sync `wait` can deadlock or invert priority; set a timeout. | `/documentation/XCTest/XCTWaiter/fulfillment(of:timeout:enforceOrder:)-swift.type.method` |
| `XCUIElement.isHittable`, `XCUIApplication.wait(for:timeout:)` | Wait for a state before tapping, and for launch readiness. | `/documentation/XCUIAutomation/XCUIApplication` |
| `XCTestCase.addUIInterruptionMonitor(withDescription:handler:)` and "Handling UI Interruptions" | System sheets that block taps. Project rule: never match system UI by localized label (the simulator locale is Polish). | `/documentation/XCTest/XCTestCase` |
| `XCUIApplication.performAccessibilityAudit(for:issueHandler:)`, `XCUIAccessibilityAuditType` (`.contrast`, `.textClipped`, `.dynamicType`, `.hitRegion`, `.elementDetection`, `.sufficientElementDescription`, ...), `XCUIAccessibilityAuditIssue` (`auditType`, `element`, `compactDescription`) | The failing audits in L3 (`SettingsAccessibilityAuditUITests` contrast on `none#type=nil`, `EditDrinkAccessibilityAuditUITests` Price contrast and Volume clipping at AX5) are findings of the audit. Triage each issue by `auditType` and `element` identifier: real defect means fix the UI; framework false positive on an element without identity means a narrow `issueHandler` return of `true` for that exact `auditType` plus identifier, with a comment. Never a blanket skip. | `/documentation/XCUIAutomation/XCUIAccessibilityAuditType`, `/documentation/Accessibility/performing-accessibility-audits-for-your-app` (the `performAccessibilityAudit` symbol page itself returned 404 from the DocC data endpoint; signature not independently re-read here) |
| `xcodebuild -only-testing:` plus `-run-tests-until-failure -test-iterations N -test-repetition-relaunch-enabled YES` | Reproduce flakiness: repeat each test in a fresh process. Verified on this Mac via `xcodebuild -help`. | local `xcodebuild -help` |
| `xcodebuild -retry-tests-on-failure -test-iterations N` | Measure flake rate. **Do not** use as the CI gate: AGENTS.md defines "green" as green, and retries hide defects. Use it only to classify a test as flaky versus failing. | local `xcodebuild -help` |
| `xcodebuild -test-timeouts-enabled YES` | Fail a hung test instead of blocking a run (relevant to the ~25 min suite). | local `xcodebuild -help` |
| `xcrun xcresulttool get ...` (Xcode 27 version 25407 lists `get`, `export`, `metadata`; `graph` is deprecated in favor of `get test-report`) | Read per-test failure text and attachments from `.xcresult`. | local `xcresulttool help` |
| Existing launch-argument hooks (`UITestSeed`) | Keep. The flakiness to rule out first is shared in-memory store state across tests and animation timing; consider a "disable animations" launch argument gated on the same seed flag. | repo |

Known trap already in the todo: Xcode MCP `RunSomeTests` with a class selector runs methods that the scheme marks as skipped. Use explicit method identifiers.

---

## 8. Dashboard flash diagnosis (L4)

L4 is a rendering and presentation diagnosis, not a feature, so the stack is tooling. Nothing ships in the app except optional signposts.

| Tool | Use | Source |
|------|-----|--------|
| Instruments **Animation Hitches** template | Primary tool for "screen blinks". Apple: use it proactively, and run on a real device with realistic measurements; older devices expose more. Tracks: User Events, Commits, Renders, GPU, Frame Lifetimes. | `/documentation/Xcode/improving-app-responsiveness` |
| Instruments **SwiftUI** template (View Body, View Properties, Update Groups, Long View Body Updates, "Show Causes" cause-and-effect graph) | Correlate the blink with view invalidations after sheet dismissal and tab switch; look for update groups that are active but not long. | `/documentation/Xcode/understanding-and-improving-swiftui-performance` |
| `xcrun xctrace list templates` (this Mac: Animation Hitches, SwiftUI, Time Profiler, App Launch, Logging, ...) and `xcrun xctrace record --template <name> --device <name or UDID> --attach <pid or name> --time-limit <time> --output <path>` | Scriptable capture, including on the owner's device, and reproducible across runs. Flags verified from local `xctrace record --help`. | local |
| `OSSignposter` (`os`, iOS 15.0+): `makeSignpostID()`, `beginInterval(_:id:_:)`, `endInterval(_:_:)`, `emitEvent(_:id:)`, `beginAnimationInterval(_:id:)` | Mark "Add Drink sheet dismissed", "tab selection changed", "Dashboard body evaluated" so the trace lines up with the visual blink. Interpolated metadata supports privacy options; log identifiers only, no health values. View in Instruments with the os_signpost instrument. | `/documentation/os/OSSignposter`, `/documentation/os/recording-performance-data` |
| `XCTHitchMetric(application:)` and `XCTOSSignpostMetric.scrollingAndDecelerationMetric` in `measure(metrics:options:block:)` | Optional automated hitch regression after a fix. Simulator numbers are weaker than device (Apple's own guidance). Only add if a stable pre/post signal exists. | `/documentation/XCTest/XCTHitchMetric` |
| `simctl io <udid> recordVideo` (already named in the todo) | Frame-delta evidence on the simulator when the owner is not available. | todo recipe |
| `Self._printChanges()` | Debug only, never committed. Apple's visionOS performance article shows the pattern. | `/documentation/visionOS/reducing-the-rendering-cost-of-your-UI-on-visionOS` |

Constraint conflict to surface before the phase: L4 reproduces "on device only" (iPhone 15 Pro Max), while the owner's standing memory says runs and tests use the simulator and never the physical iPhone. The Instruments capture on the device must be an owner-driven manual step with the owner's explicit approval, or the phase has to accept simulator-only evidence (already judged insufficient in the todo). Also the todo records an intermittent iOS 27 simulator crash inside private `DesignLibrary` glass material resolution; that is a separate defect from the blink and the two must be classified separately (crash plus relaunch looks like a blink).

---

## What NOT to add

| Do not add | Why | Instead |
|------------|-----|---------|
| Any Swift package, SQLite wrapper (GRDB etc.), analytics, crash reporter | Project forbids third-party code and telemetry | `SQLite3` system module only, and only for read-only probes (needs owner OK, see 1.4) |
| A Core Data stack (`NSPersistentContainer`) or Core Data as the persistence layer | AGENTS.md: SwiftData only | Read-only metadata and model-hash probes at most |
| Auto-delete of any store (`destroyPersistentStore`, `deleteAllData`, `NSPersistentStoreForceDestroyOption`) | Irreversible; the owner already lost data once | Move or copy all three files; keep at most `maxRecoveredStores` snapshots |
| Error-code allowlist on `NSError.code` from `ModelContainer.init` | Constant value 1, proven useless | `SwiftDataError` equality plus file probes |
| Gate on `isProtectedDataAvailable` alone | Over-strict for class C files after first unlock | Header read probe plus the protected-data notification as retry trigger |
| MetricKit (`HitchTimeMetric`, `MXSignpostMetric`) for L4 | Adds a diagnostics-delivery channel; project says Apple on-device tooling only for diagnostics | Instruments, `xctrace`, `OSSignposter` |
| `-retry-tests-on-failure` as a CI mask | Hides failures; violates the green-means-green gate | Use it to measure flake rate, then fix the test |
| Editing `SchemaV5` in place for the index | Forbidden by AGENTS.md, and the index needs a hash change anyway | Freeze V5, add V6 + lightweight stage + `hashModifier` |
| Network calls of any kind | Privacy-first | none |

---

## Alternatives considered

| Category | Recommended | Alternative | Why not |
|----------|-------------|-------------|---------|
| Open-error classification | `SwiftDataError` identity + file probes | Parse `NSError` domain/code | Codes are constant for all `ModelContainer` errors (EMPIRICAL) |
| Corruption proof | Direct read-only `SQLite3` open + `quick_check` | Trust `loadIssueModelContainer` | Catch-all; permission and protection errors share it |
| Pre-migration safety | `FileManager.copyItem` of main, `-wal`, `-shm` before open | `VACUUM INTO` | Copy is valid while no container is open and needs no extra module |
| Live-store copy | `VACUUM INTO` (if ever needed) | `FileManager.copyItem` | Live WAL makes a file copy inconsistent; main-only copy lost all events (EMPIRICAL) |
| Index for existing stores | `#Index` + `hashModifier` + lightweight stage | `#Index` + stage only | Index never created on existing stores (EMPIRICAL) |
| Index for existing stores | same | Raw `CREATE INDEX` via SQLite3 | Relies on SwiftData's private index naming; breaks silently |
| Flake handling | Repeat-in-new-process diagnosis, then fix | Retry on failure in CI | Masks defects |
| Hitch evidence | Instruments Animation Hitches + SwiftUI on device | Simulator screenshots | Apple recommends device; MCP screenshots arrive after the artifact has passed |

---

## Installation

```bash
# Nothing to install. No new packages, no new targets, no entitlements for v1.5.
# Optional: link nothing extra; `import SQLite3` and `import CoreData` resolve from the iOS SDK.
```

No `Info.plist` or entitlement change is required for any item. (If the owner later wants stronger protection, `com.apple.developer.default-data-protection` is a capability change and out of scope.)

---

## Roadmap implications

1. **Phase order is dictated by hash behavior, not preference.** L1 must land before A3-1 (already agreed), and the golden-hash guard (section 6) plus the V5 freeze should be the first tasks of the A3-1 phase.
2. **L1 needs a short, fixture-first spike**: build the error-fixture helpers (garbage, empty, truncated, read-only, V5-store-with-old-plan, main-only copy) as test utilities, because they are both the research evidence and the regression suite. The probes in this document are the template.
3. **Phases that need deeper research or a device**: L1 locked-device behavior (physical device, reboot without unlock), disk-full behavior, and L4 (device Instruments capture, owner approval needed because of the simulator-only rule). L2, L3 and the A3-1 mechanics are standard.
4. **Owner decisions to collect before planning**: (a) allow read-only `import CoreData` metadata calls and `import SQLite3` probes; (b) automatic versus ask-first move-aside even for proven corruption; (c) keep `RecoveredStores/` in device backups; (d) `hashModifier` on `consumptionDate` for the index; (e) L4 device access.

---

## Sources

Apple documentation (read through Xcode MCP DocumentationSearch and the DocC JSON endpoint on 2026-12-06):

- SwiftDataError and members: https://developer.apple.com/documentation/swiftdata/swiftdataerror, `.../unknowndatastoreschema` (iOS 27.0), `.../backwardmigration`, `.../unknownschema`, `.../loadissuemodelcontainer` (iOS 17.0 / macOS 14.0)
- ModelContainer, ModelConfiguration, SchemaMigrationPlan, MigrationStage, VersionedSchema: https://developer.apple.com/documentation/swiftdata
- `#Index`: https://developer.apple.com/documentation/swiftdata/index(_:)-74ia2 (iOS 18.0), `Schema.Index`, `Schema.Entity.indices`
- SwiftData CloudKit article (`NSManagedObjectModel.makeManagedObjectModel(for:)`): https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices
- Core Data: `metadataForPersistentStore(ofType:at:options:)`, `isConfiguration(withName:compatibleWithStoreMetadata:)`, `entityVersionHashesByName`, `NSEntityDescription.versionHash` (hash inputs: entity name, superentity hash, abstract flag, property hashes, `versionHashModifier`), `NSPersistentStoreFileProtectionKey`, `replacePersistentStore`, `destroyPersistentStore`, `migratePersistentStore`: https://developer.apple.com/documentation/coredata
- Error codes: iOS 27.2 SDK header `CoreData.framework/Headers/CoreDataErrors.h`
- Protected data: https://developer.apple.com/documentation/uikit/uiapplication/isprotecteddataavailable (iOS 4.0), `protectedDataDidBecomeAvailableNotification`, `UIApplication.ProtectedDataDidBecomeAvailableMessage` (iOS 26.0), `FileProtectionType.completeUntilFirstUserAuthentication`
- Backup exclusion: https://developer.apple.com/documentation/foundation/urlresourcekey/isexcludedfrombackupkey
- HealthKit: https://developer.apple.com/documentation/healthkit/hkerror/errordatabaseinaccessible and "Protecting user privacy: Access encrypted data"
- XCUITest: https://developer.apple.com/documentation/xcuiautomation/xcuielement, `.../xcuiaccessibilityaudittype`, https://developer.apple.com/documentation/xctest/xctwaiter, https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app
- Performance tooling: https://developer.apple.com/documentation/xcode/improving-app-responsiveness, https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance, https://developer.apple.com/documentation/os/ossignposter (iOS 15.0), https://developer.apple.com/documentation/os/recording-performance-data, https://developer.apple.com/documentation/xctest/xcthitchmetric

Empirical evidence (this machine, 2026-12-06):

- Probes 1 and 2 ran through Xcode MCP `RunCodeSnippet` on the iPhone 18 Pro iOS 27.2 simulator against the app's real `MigrationPlan` and schemas, in a temp directory, no app data touched.
- Probe 3 (`#Index` hash and migration) ran as a throwaway command-line program in the session scratchpad on the macOS 27.2.1 host, because `@Model` cannot be declared inside a snippet. This is a documented deviation from the Xcode-MCP-first rule: it is not a project build or test and touches no project file. Re-run on the iOS simulator in the phase.
- CLI tool listings: `xcodebuild -help`, `xcrun xctrace list templates`, `xcrun xctrace record --help`, `xcrun xcresulttool help` (Xcode 27.2).

Repository context read: `StoreBootstrap.swift`, `ContainerLoadState.swift`, `StartupError.swift`, `MigrationPlan.swift`, `SchemaV4.swift`, `SchemaV5.swift`, `drinkpulseApp.swift`, `HealthWriteHooks.swift`, `HealthService.swift`, `drinkpulse.entitlements`, `11-DECISION-OBS-C.md`, the L3 and L4 backlog entries, `.planning/milestones/v1.2-phases/03-app-startup-hardening/03-RESEARCH.md`, `.planning/milestones/v1.3-phases/07-swiftui-list-performance-gesture-audit/07-RESEARCH.md`, `docs/architecture.md` (recovery section).

Contradictions to surface (docs versus code): (1) `docs/architecture.md` and the v1.2 research say the recovery trigger is "not limited to genuine corruption" and that the NSError domain and code are logged for diagnosis; the domain and code are constant, so the log line has never carried information. (2) The v1.3 research (A3-1) claims `#Index` changes the schema hash and requires V(n+1) plus a lightweight stage to be safe; measured behavior is the opposite for hash and for index creation (it is hash-neutral and a stage alone does not build the index).
