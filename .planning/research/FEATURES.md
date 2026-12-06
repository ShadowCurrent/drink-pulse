# Feature Landscape

**Domain:** Reliability hardening of a local-first iOS app (SwiftData persistent-store open/migration failure handling, Health write-back failure handling, flash-free sheet dismissal), subsequent milestone v1.5 on DrinkPulse
**Researched:** 2026-12-06
**Overall confidence:** MEDIUM. Apple API facts are HIGH (read via Xcode MCP DocumentationSearch). "What well-regarded apps do" is MEDIUM-LOW: no vendor documents its store-recovery UX, so that part rests on Day One and Bear support pages, Apple Developer Forums threads and HIG principles. Everything unverified is listed in "Unverified or assumed" at the end.

## Scope and how to read this file

Categories follow the milestone's target features (L1 to L4, A3-1). Each category has table stakes (missing = a repeat of the data-loss incident or a dead-end screen), differentiators (valued, not expected), anti-features, complexity (Low/Med/High) and dependencies on existing code. Source tags like [S3] point to the numbered source list at the end.

### Findings that change the shape of the work (read first)

1. **`didRecover` is never surfaced.** `drinkpulseApp.swift:94` calls `StoreBootstrap.makeContainer`, which discards the `didRecover` flag. Worse, wiring that flag to a banner would not be enough: if the post-move re-open fails (for example disk full), the user lands on the `.failed` screen; pressing Retry then opens a brand-new empty store at the now-vacant live path and returns `didRecover == false`. The store is silently gone again, with the real data sitting in `RecoveredStores/`. The user notice must therefore be derived from persistent state (an unacknowledged snapshot or a marker file), never from the in-memory result of one launch. (Derived from code reading of `StoreBootstrap.swift` and `drinkpulseApp.swift`; no external source needed.)
2. **The owner's exact error has a documented meaning on iOS 27.** "Cannot use staged migration with an unknown model version" is Core Data code 134504. On processes linked against iOS 27 SwiftData throws `SwiftDataError.unknownDataStoreSchema` for "a data store whose schema does not match the current schema or any schema defined in the provided migration plan"; earlier OS versions threw `loadIssueModelContainer` instead [S1]. Apple lists "consider whether the data store should be recreated" as the LAST of three options (add the missing version, add a custom stage, recreate) [S1]. A real Apple Developer Forums case produced exactly this 134504 error because models that did not change between versions were not duplicated inside each `VersionedSchema` [S6]. Mapping 134504 to `unknownDataStoreSchema` is an inference (MEDIUM); it must be proven with a fixture store, see Unverified.
3. **"Permanent" model errors are not all the user's store being broken.** On iOS 26.1 apps with unchanged models failed to open existing stores with 134140 "missing mapping model" because the OS changed how array attributes map (Binary Data to Transformable) [S7]. Moving the user's store aside would have been the wrong response; the right one was an app update. So the classification needs three outcomes, not two: retry (transient), hold in place and ask for an update (build or OS cause), recover (store itself unusable).
4. **Moving aside after a failed in-place migration may move a half-migrated store.** Core Data reports "Cannot migrate store in-place" (134110) [S6]. Whether a failed in-place migration leaves the original file untouched is not documented (unverified). A pre-migration copy is the only way to know the snapshot is the pre-migration state.
5. **Delete All Data leaves orphan Health samples after a recovery.** `DeleteAllData.run` removes Health samples by iterating the events currently in the store (`removeAllSamples(of: events)`); after a recovery the store is empty, so previously written samples are never removed. Apple documents `HKHealthStore.deleteObjects(of:predicate:)` and `HKQuery.predicateForObjects(withMetadataKey:)` for exactly this (delete only what the app saved) [S12].

## Category 1: Classifying open errors (allowlist) - L1

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| Typed classifier `StoreOpenFailure` (transient, holdInPlace, recoverable, unknown) replacing `StartupError.init(underlying:)` which ignores its argument today | Table stake | Med | Replaces `_ = underlying` in `StartupError.swift`. Pure function over `NSError` domain/code and `SwiftDataError ~=` matching [S1]; 100% Domain-layer test coverage with injected `NSError` fixtures. |
| Default for unknown errors is "do not move, show the existing retry screen" | Table stake | Low | Already the open-questions owner direction ("everything else should rethrow to the existing `.failed` retry screen"). |
| Recoverable allowlist: `SwiftDataError.unknownDataStoreSchema`, `NSPersistentStoreIncompatibleVersionHashError`, `NSMigrationMissingSourceModelError`, and the observed corruption signature (`NSCocoaErrorDomain` 259 with underlying `NSSQLiteErrorDomain` 26) | Table stake | Med | Names exist in Apple docs [S1][S2]. 134504 and SQLite 26 equivalence with these cases is unverified; pin with a fixture (amended-schema store, truncated store). |
| Transient set that must never trigger a move: disk full (SQLite 13, `NSFileWriteOutOfSpaceError`), I/O errors (SQLite 10 incl. SHMOPEN), busy/locked (5, 6), protected data unavailable while device is locked, `NSPersistentStoreTimeoutError` | Table stake | Med | Forum reports tie these to locked-device and low-space opens [S8][S9]. Apple documents `completeUntilFirstUserAuthentication` semantics [S2]. Exact error codes for locked-device opens are unverified (LOW). |
| Hold-in-place outcome for build- or OS-caused errors: `NSMigrationMissingMappingModelError` (134140), `SwiftDataError.backwardMigration`, `NSStagedMigrationBackwardMigrationError`, store from a newer app version | Table stake | Med | Real incident [S7]. A downgrade (TestFlight to App Store) produces a store newer than the build; moving it aside would hide newer data. UI copy: "Update DrinkPulse" with no data change. Apple doc text for `backwardMigration` and `unknownSchema` was not retrievable (title only), so semantics are inferred from names (LOW). |
| Never put `loadIssueModelContainer` or bare `NSPersistentStoreOpenError` (134080) on the recoverable list | Table stake | Low | Too generic: Apple says `loadIssueModelContainer` was the pre-iOS-27 catch-all for the unknown-schema case [S1], so on iOS 27 it can still carry other causes (unverified). |
| Auto-retry transient failures when protected data becomes available (notification-driven) before showing the error screen | Differentiator | Low-Med | `UIApplication.protectedDataDidBecomeAvailableNotification` is the counterpart of the documented `protectedDataWillBecomeUnavailable` [S2]. Forum warns `isProtectedDataAvailable` is unreliable as a precheck (LOW) [S9]. Fits `ContainerLoadState.loading`. |
| Error-category enum persisted in diagnostics text (still no user data) | Differentiator | Low | Extends `diagnosticSummary` and "Share Diagnostic Details" (existing). Category only, per AGENTS.md logging rules. |

Anti-features here: guessing by message string; treating CloudKit errors as store corruption (see Category 8); a single boolean "recoverable".

## Category 2: Never discard silently; pre-migration backup; rollback - L1 and A3-1

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| Keep "move aside, never delete" (already built) and keep the 3-file all-or-nothing move with rollback | Table stake | Done | `StoreBootstrap.recoverStore` and `rollBack`. Keep as is; changes here need the calculation-style hand verification the owner asked for on risky modules. |
| Persistent recovery marker (small file or `UserDefaults` entry in the recovery root) written BEFORE the move and cleared only on user acknowledgement | Table stake | Low-Med | Fixes Finding 1. Survives crash between move and first successful open. Must be local-only (not synced, not exported). |
| Do not trim a snapshot the user has not acknowledged | Table stake | Low | Today `trimRecoveredStores` keeps 3 and evicts the oldest by mtime regardless; repeated transient-triggered recoveries evicted the good copy (the WR-01 hazard). |
| Pre-migration backup: before the first open with a new schema version, copy store + `-wal` + `-shm` to `PreMigrationBackups/<fromVersion>/`; delete after N successful launches on the new version | Differentiator (strongly recommended before A3-1 SchemaV6) | Med | Community migration checklists list "pre-migration database backup" and testing against real stores [S10][S11]; Apple documents no such step. Use `volumeAvailableCapacityForImportantUsageKey` [S2] to skip with a log when space is short (disk full is itself a failure mode). File copy only: `replacePersistentStore` needs a Core Data model, which SwiftData apps do not have [S8]. Needs a "last opened schema version" marker. |
| Rollback = restore the pre-migration copy to the live path when the migrated open throws a recoverable error, then show hold-in-place "update needed" | Differentiator | Med | Only safe with a verified pre-migration copy (Finding 4). Reuses the move helper in reverse. Must refuse if the live path holds user-created data since the copy. |
| Migration fixtures from every shipped `SchemaVN` (real on-disk stores) run against the current plan in unit tests | Table stake | Med | Donny Wals: test migrating "a store created by an older build with messy data" [S10]. Existing `makeContainerReportingRecovery` already reports `didRecover` for exactly this. |
| Each model defined inside every `VersionedSchema`, including unchanged ones | Table stake | Low | Root cause of the 134504 case [S6]; matches the owner's "never amend a shipped schema" rule. Add a unit test that every `@Model` type referenced by two adjacent versions is namespaced per version. |

Anti-features: automatic delete of a moved store; deleting the live store as "fix"; amending a shipped `VersionedSchema`; backup to anywhere off-device.

## Category 3: Telling the user (wording, when, how)

HIG evidence: avoid alerts that only inform; "avoid showing an alert when your app starts ... show cached or placeholder data and a nonintrusive label that describes the problem" [S3]. Match delivery to significance: passive for status, interrupt for possible data loss [S4]. Titles must say what happened, why, in specific terms, never "Error" [S3].

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| Persistent in-app recovery banner on Dashboard (top, dismiss only via an explicit action: "Review", "Dismiss") plus a Settings row "Recovered data" | Table stake | Med | Non-modal, survives relaunch, driven by the marker from Category 2. Replaces the silent empty app. Needs accessibility label/value and an AX5 layout, plus a UI test. |
| Wording that states fact, cause class, and what is safe: "DrinkPulse could not open your saved data after an update. A copy is stored on this device and nothing was deleted. You can restore it." No "corrupted" unless verified, no medical language | Table stake | Low | Neutral, direct tone per HIG Alerts content [S3]. English only (AGENTS.md). |
| Startup screen (blocking) only for hold-in-place and unknown failures; for hold-in-place show "Update available" copy, Retry, Share Diagnostic Details | Table stake | Low | Extends existing `StartupErrorView`. Note: the screen is the right place when the app cannot function; HIG discourages alerts at launch, not an in-app error state [S3] [S13]. |
| One-time confirmation alert only for the destructive step (delete recovered copy) with a specific title and a destructive-styled Delete / Cancel | Table stake | Low | HIG: destructive alerts only for uncommon, non-undoable actions; specific button verbs [S3]. |
| Never show a launch alert for recovery | Anti-feature | - | Violates "avoid showing an alert when your app starts" [S3]. |
| Notice also in Share Diagnostic Details (category + snapshot count, no values) | Differentiator | Low | Helps support without leaking data. |
| VoiceOver announcement when the banner first appears after recovery | Differentiator | Low | `AccessibilityNotification.Announcement`; verify availability via MCP before use. Not researched further. |

## Category 4: Access to the recovered data (restore, merge, export/share)

Precedent: Day One's documented recovery is "inspect each backup to find the one with the most entries, export it, import into the current app", and restoring means merging the backup into the original journal [S14][S15]. Bear's restore deletes all current notes permanently and its FAQ warns schema changes can break migration with potential data loss [S16][S17]. Those two behaviors bracket the design: merge, never replace.

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| "Restore recovered data" action (Settings and banner) that opens the snapshot in a temporary read-only container through the CURRENT migration plan, reads events, templates and profile, and feeds them through the existing import path (`DataImporter` plus `RecordDeduplicator`, dedup by `uuid`, `modifiedDate` last-writer-wins) | Table stake | High | Merge, never file swap: a file swap destroys everything entered since the recovery. Reuses `Domain/DataTransfer` and `RecordDeduplicator.swift`. Open a COPY of the snapshot so the original stays untouched until the user confirms. If the snapshot still fails to open, fall through to export/share. Needs hand verification (health data, units). |
| Preview before merging: counts and date range of recovered events, how many are new vs already present | Differentiator | Med | Same read pass. Day One tells users to compare backups by entry count [S14]. |
| Export/share the moved-aside store: zip the 3 files with `NSFileCoordinator` `.forUploading` and present a `ShareLink`/share sheet | Table stake | Low-Med | `.forUploading` zips a directory into a temporary file [S2]. User-initiated only; the file is the full health history and must be treated as sensitive (AGENTS.md). Do not auto-upload, do not cache the zip beyond the share. |
| Restoring also re-applies the profile (weight, sex, guideline) from the snapshot when no profile exists, so OBS-C resolves without re-onboarding | Table stake | Med | See Category 6. |
| Merge result summary ("Restored 412 drinks, skipped 18 duplicates") | Differentiator | Low | Existing `ImportResult` already carries counts. |
| Automatic restore on launch with no user action | Anti-feature | - | Surprising for sensitive data and risky if the snapshot is bad; owner asked "automatically on launch OR from Settings", so offer a prompt, not silent auto-merge. |
| "Restore" that replaces current data | Anti-feature | - | Bear precedent: permanent deletion of current notes [S16]. |
| In-app SQLite viewer | Anti-feature | - | Scope creep. |

## Category 5: Retention and cleanup of recovered copies

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| Replace "keep 3, trim oldest by mtime" with "keep until acknowledged or restored, then expire after a fixed window (suggest 30 to 90 days, owner decision) while always keeping at least the newest snapshot that contains events" | Table stake | Med | Day One exposes retention as a user setting (20 backups, every second day, Mac) [S14]; this app has fewer knobs, so a fixed policy with a manual delete is enough. |
| Manual "Delete recovered data" with size and date shown, confirmed by a destructive alert | Table stake | Low | Privacy-first: the copies are full health history. |
| Delete All Data also removes `PreMigrationBackups/` and the marker after the commit | Table stake | Low | `DeleteAllData` already clears `RecoveredStores` only after a successful save; extend the same ordering. |
| Show snapshot metadata (created date, schema version, event count if readable, size) | Differentiator | Med | Needs the read pass from Category 4. |
| Exclude recovery folders from device backup | Anti-feature (do not do) | - | Keeping them in the iOS device backup is an extra safety net; the app-container default already applies. Decision to confirm with owner. |

## Category 6: Profile and onboarding consistency (OBS-C)

Facts: `dp_onboarding_done` lives in `UserDefaults` (AppStorage), outside the store; recovery leaves it true with no `UserProfile`; Settings shows `ProgressView()` forever when `profiles.first` is nil (OBS-C). ADR-0012 already requires any future "delete profile / delete all data" flow to reset the flag itself; recovery is a new such flow. HIG Onboarding: let people skip, "postpone nonessential setup"; but weight and sex here drive guideline and BAC numbers, so they are essential, not optional [S5].

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| Replace the Settings spinner with an explicit empty state (`ContentUnavailableView` with a "Set up profile" action) | Table stake | Low-Med | OBS-C option "change", source-backed in the Phase 11 brief. Applies to any profile consumer, not only after recovery. |
| After a recovery, never silently fabricate a default profile (70 kg, male) | Table stake | Low | Wrong numbers on a health screen are worse than an explicit prompt. `UserProfileStore.fetchOrCreate` must not be the path here. |
| Reset `dp_onboarding_done` to false on recovery ONLY if the user chooses "start fresh"; with Restore the profile returns from the snapshot | Table stake | Low-Med | Owner decision needed: full onboarding vs a short "profile repair" sheet (weight, sex, guideline only). Recommendation: profile-repair sheet, no feature tour, because the person is a returning user. |
| Make the gate a function of (flag, profile present, recovery pending) in one place | Table stake | Low | ADR-0012: the flag stays the sole authority for the onboarding gate and no `@Query` observer may write it; the new "profile missing" state must be a separate state, not a flag write. Needs an ADR amendment note (append-only rule). |
| Duplicate/invalid profile handling (WR-04 neighbors) in the same pass | Differentiator | Med | Open-questions item "profile robustness (missing / duplicate / invalid)". Tolerate duplicates with deterministic choice, not crash. |

Anti-features: flipping the flag from a `@Query` result (ADR-0012 forbids); full multi-screen onboarding for a returning user; auto-creating a profile.

## Category 7: Interaction with future CloudKit sync (OFF today)

Evidence: Apple's TN3164 lists "remove the Core Data store" as the local reset step, implying the cloud copy re-imports [S18]. An Apple engineer's guidance for a fully clean SwiftData state says to delete every store file and, if synced, reset the container in CloudKit Console [S19], which shows local deletion alone does not clear the cloud. Forum reports say a fresh local store re-imports everything and recreates apparent duplicates because `NSPersistentCloudKitContainer` has no unique constraints and Apple's guidance is to dedupe yourself [S20]. `CKSyncEngine` docs list four options on account sign-in: keep separate, merge, delete, or prompt the owner [S2]. Treat all of this as Core Data/CloudKit behavior carried over to SwiftData (MEDIUM, not verified for SwiftData).

| Requirement | Type | Complexity | Notes |
|-------------|------|------------|-------|
| An empty local store does not by itself push deletions (a fresh store has no history); the real risks are (a) duplicate records after a snapshot merge and (b) user-initiated delete propagating everywhere | Design constraint | - | (a) is solved by the app-level `uuid` dedup in Category 4 (CloudKit record identity is not the app `uuid`, so importing into a store that already re-downloaded creates duplicates unless deduped). (b) Delete All Data semantics must be revisited when sync turns on; out of scope for v1.5 but record it. |
| Do not classify CloudKit/iCloud errors as store corruption: a forum case shows `ModelContainer` creation failing when iCloud storage is full [S21] | Table stake (design) | Low | Add to the transient set when sync is enabled. Consider a documented local-only fallback configuration; whether SwiftData supports that cleanly is unverified. |
| Recovery marker records "sync was enabled" and the schema version | Table stake (design) | Low | So a later build knows a restore will meet re-downloaded data. |
| While a first import may be pending, "no profile" is not "profile missing": do not flip onboarding or create a profile until sync has settled or the user chooses | Table stake (design) | Med | Avoids duplicate `UserProfile` singleton records. `RecordDeduplicator` exists; confirm it handles the profile. |
| Keep the model CloudKit-safe in SchemaV6 (no unique attributes, defaults on every stored property) | Table stake | Low | AGENTS.md rule; `#Index` does not change this. |
| Gate recovery with sync on behind an explicit confirmation and pause export until resolved | Differentiator | Med | Apple's own `CKSyncEngine` guidance is to prompt for ambiguous local-vs-remote cases [S2]. Not needed while sync is OFF, but design the marker now. |

## Category 8: HealthKit interaction and L2 (Health write failures)

Facts from Apple docs [S2][S12]: while the device is locked, queries fail with `errorDatabaseInaccessible` but saves still succeed and are cached until unlock; `errorAuthorizationDenied` appears only on save/delete; the app cannot tell denied from full read access; apps can delete only objects they saved; users can edit or delete data in the Health app at any time. HIG HealthKit: ask only when needed, manage sharing solely through system privacy settings, no extra in-app screens that change health data flow [S22].

Current code: `HealthWriteHooks.write` and `update` run `await service.write(event)` then `try? context.save()`, a fire-and-forget Task; failures are only logged inside `HealthService`. Divergence protection already exists: removal resolves the sample by `dp_event_uuid` first.

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| Logging a drink never fails or waits because of Health | Table stake | Low | Already best-effort; keep and pin with a test. |
| Surface the `context.save()` result: log category, and mark the event for reconcile instead of `try?` | Table stake | Low-Med | Owner goal "no fire-and-forget try? save". Consequence of a lost `healthKitUUID` save is a duplicate-risk on the next edit, mitigated by the `dp_event_uuid` lookup. |
| A write whose pre-write lookup query fails (`errorDatabaseInaccessible` while locked) must retry later, not assume "no sample exists" | Table stake | Med | Otherwise a locked-device write can create duplicates. Ties to serialized per-event `runSerial` already in `HealthService`. |
| Interleaved update/remove covered by a test (serialization per event uuid) | Table stake | Low-Med | Owner target; `runSerial` exists. |
| Reconcile pass on foreground (existing `backfill`) for events with no sample or pending flag | Differentiator | Med | Reuses `HealthService.backfill`. |
| Quiet persistent status in Settings when writes cannot succeed (access off, Health unavailable, repeated failures) with a button to open the system Settings app; no per-drink alert | Differentiator | Low-Med | HIG: avoid informative-only alerts [S3]; manage Health sharing via system settings [S22]. |
| After recovery or reinstall, orphan samples are discoverable and removable: `predicateForObjects(withMetadataKey: "dp_event_uuid")` plus `deleteObjects(of:predicate:)`, offered as "Remove DrinkPulse data from Apple Health" | Differentiator | Med | Fixes Finding 5. Delete only works while write permission is granted [S12]. |
| After restore/merge the same event `uuid` must reuse the existing sample, not write a second one | Table stake | Low | Already designed (`dp_event_uuid` resolution first); add a restore-path test. `healthKitUUID` is device-local and not exported. |
| Telling the user that Health samples for lost events still exist (only when recovery happened and Health write is on) | Differentiator | Low | One sentence in the recovery banner details. |
| Alert on every failed Health write | Anti-feature | - | HIG: avoid alerts that only inform; failures here are mostly transient. |

## Category 9: L4 Dashboard flash after Add Drink dismissal

No community source ties the symptom to a known cause. Related iOS 26 reports (Liquid Glass black flashes after menu dismissal, interactive sheet-dismiss hitches, glass artifacts during transitions) point at transition-time compositing rather than data flow, and none mention `@Query` or tab switching [S23] (LOW; correlation only). HIG principles for the user-visible expectation: launching and first-screen continuity ("unpleasant flash between the launch screen and your first screen"), show something immediately, avoid replacing content abruptly [S13][S24].

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| No visible layout pop, background change or content swap on the Dashboard during and after the Add Drink sheet dismissal, including after a tab switch | Table stake | Med-High | Matches the already-stated acceptance wording in PROJECT.md. Device-only repro (owner device, iOS 26+); simulator shows intermittent `glassEffect` crashes on iOS 27 [project notes]. Diagnose with a bisect: remove `glassEffect`, keep `@Query` identity stable, compare. |
| Stable data identity: the Dashboard must not recompute from an empty then populated state when the sheet closes | Table stake | Med | Prior attempt (revert-container-only, C013) left no automated regression. |
| An automated guard that can fail on the flash (frame-diff or visual-state assertion) | Differentiator | High | Unverified that XCUITest can observe sub-second flicker; Route D in Phase 09 acknowledged no automated regression. |
| Respect Reduce Motion for any compensating transition | Table stake | Low | AGENTS.md accessibility rule. |

Anti-features: masking the flash with a longer animation or a cover view; shipping an unconfirmed fix without a device check (Phase 09 left MOD-02 and the device session open).

## Category 10: L3 failing/flaky UI tests and A3-1 `#Index`

| Feature | Type | Complexity | Notes and dependencies |
|---------|------|------------|------------------------|
| Triage each flaky test as order-dependent, locale-dependent or timing, then fix the cause rather than retry/sleep | Table stake | Med | Known items: `HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle`, Export dismiss save-panel test. AGENTS.md: key system UI by identifiers, not localized labels (simulator locale is Polish). |
| `#Index` on `ConsumptionEvent.consumptionDate` as a new `SchemaV6` plus `MigrationStage`, AFTER the recovery hardening, using the pre-migration backup | Table stake | Med | `#Index` is available from iOS 18 [S2]. Whether adding an index is a lightweight-eligible change is not stated in the docs found (unverified); prove it with a SchemaV5-to-V6 fixture and treat the stage as `lightweight` only if the fixture opens without `didRecover`. |
| Do not add an index to a CloudKit-synced attribute without checking the CloudKit schema impact | Design constraint | Low | Sync is OFF; recheck when enabled (unverified for SwiftData). |

## Differentiators summary (what sets this apart from typical indie apps)

Most SwiftData apps `fatalError` or crash-loop on container failure (the forum shows production crash reports with no recovery path [S25][S26]). Table stakes here are therefore already ahead of the norm; differentiators are: pre-migration backup with rollback, merge-restore from the moved-aside store with preview, orphan Health sample cleanup, and a status line for Health write problems.

## Anti-features (consolidated)

| Anti-feature | Why avoid | What to do instead |
|--------------|-----------|--------------------|
| Move-aside on any open error | Repeats WR-01; transient errors evict good snapshots | Typed allowlist, default rethrow |
| Silent recovery (no notice) | Empty app looks like total loss, user re-enters data into a store that may later conflict | Persistent banner from a persisted marker |
| Launch alert about recovery | HIG: avoid startup alerts [S3] | Banner plus Settings row |
| Replace-on-restore | Bear-style permanent loss [S16] | Merge by `uuid` with preview |
| Auto-restore on launch | Surprising for sensitive data | Prompt, user confirms |
| Fabricating a default profile | Wrong guideline/BAC numbers | Explicit profile repair or restore |
| `@Query` or any observer writing `dp_onboarding_done` | ADR-0012 | Separate "profile missing" state |
| Amending a shipped `VersionedSchema` | The incident's root cause class [S6] | New version plus stage; namespaced models |
| Uploading or auto-sharing the store | Privacy-first promise | User-initiated ShareLink only |
| Alert per failed Health write | HIG [S3] | Quiet status in Settings |
| Third-party crash reporter to catch recovery events | Out of scope per AGENTS.md | `os.Logger` category only |

## Feature dependencies

```
Persistent recovery marker -> recovery banner -> restore action -> profile restore (OBS-C fix)
Typed classifier -> allowlist move-aside -> marker
Typed classifier -> hold-in-place screen (update needed)
Pre-migration backup -> rollback -> safe SchemaV6 (A3-1)
Restore (merge) -> DataImporter + RecordDeduplicator (existing) -> Health reuse via dp_event_uuid
Retention policy -> acknowledgement state (from banner/restore) -> Delete All Data cleanup
CloudKit-on recovery gate -> marker records sync state (design now, build later)
Orphan Health cleanup -> HealthService.removeAllSamples extension (existing)
L3 test triage -> independent
L4 flash -> independent (needs device)
```

Hard dependencies on existing code: `StoreBootstrap` (classifier, marker, retention), `ContainerLoadState` and `drinkpulseApp.swift:94` (surface recovery info), `StartupError` (typed cases, uses its argument), `StartupErrorView` (hold-in-place variant), `DeleteAllData` (cleanup and Health orphan removal), `Domain/DataTransfer` and `RecordDeduplicator` (restore), `UserProfileStore`, `SettingsView` and `RootShellView` (OBS-C and gate), `HealthService`/`HealthWriteHooks` (L2). Every change to `@Model` shape remains a new schema version.

## MVP recommendation

Order matters because later items rely on earlier ones:

1. Typed classifier plus persistent recovery marker plus no-trim-until-acknowledged (stops further loss and makes recovery visible).
2. Recovery banner, Settings "Recovered data" row, and OBS-C empty state with profile repair (user-facing closure of the incident).
3. Export/share of the snapshot (cheap, gives the owner a way to get data out even if merge is not finished).
4. Merge-restore with preview (largest item; reuses import path).
5. L2 hardening and orphan Health cleanup.
6. Pre-migration backup and rollback, then A3-1 `#Index` as SchemaV6, then L3 test fixes in parallel and L4 diagnosis on device.

Defer: automatic CloudKit-on recovery gate (design the marker now, build with sync), automated flash detection (research needed), VoiceOver announcement polish.

## Unverified or assumed (flag for phase research)

| Item | Confidence | How to resolve |
|------|------------|----------------|
| Core Data 134504 maps to `SwiftDataError.unknownDataStoreSchema` on iOS 27 | MEDIUM | Build a fixture store with an amended schema, run on an iOS 27 simulator, record error type and underlying code. |
| Doc semantics of `SwiftDataError.backwardMigration` and `unknownSchema` | LOW | Apple pages returned titles only; read full symbol pages or test. |
| `loadIssueModelContainer` still thrown for other causes on iOS 27 | LOW | Fixture tests with truncated and permission-denied stores. |
| Exact error codes for a store opened while the device is locked, and disk-full | LOW | Device test with a background launch before first unlock; fill-disk simulator test. Forum evidence only [S8][S9]. |
| Failed in-place migration leaves the original store file intact | LOW | Interrupt a migration in a test (kill the process) and diff the file. |
| `#Index` addition is lightweight-eligible | LOW | SchemaV5 to V6 fixture test. |
| Fresh SwiftData store re-imports from CloudKit and duplicates apply to SwiftData, not only Core Data | MEDIUM | Sync is OFF; verify when CloudKit work starts [S18][S19][S20]. |
| Local-only fallback configuration when iCloud is full | LOW | Single unanswered forum thread [S21]. |
| What Day One or Bear do internally on store-open failure | LOW | Only support-page behavior is documented [S14][S15][S16][S17]. |
| XCUITest can detect a sub-second flash | LOW | Spike when L4 is planned. |
| Reddit r/iOSProgramming, r/swift, r/SwiftUI and fatbobman posts on this exact topic | not found | Search returned none; no claim here depends on them. |

## Sources

Official Apple documentation (read through Xcode MCP DocumentationSearch on 2026-12-06; confidence HIGH):
- [S1] SwiftData `SwiftDataError`, `unknownDataStoreSchema` (iOS 27, "consider whether the data store should be recreated" as option three), `loadIssueModelContainer`, `backwardMigration`, `unknownSchema`: /documentation/SwiftData/SwiftDataError and /documentation/SwiftData/SwiftDataError/unknownDataStoreSchema (https://developer.apple.com/documentation/swiftdata/swiftdataerror/unknowndatastoreschema)
- [S2] Other Apple docs: Core Data error codes (https://developer.apple.com/documentation/coredata/error-codes), HealthKit `HKError.errorDatabaseInaccessible` and `errorAuthorizationDenied` (https://developer.apple.com/documentation/healthkit/hkerror/errordatabaseinaccessible), "Protecting user privacy" access to encrypted data (https://developer.apple.com/documentation/healthkit/protecting-user-privacy), `FileProtectionType.completeUntilFirstUserAuthentication` (https://developer.apple.com/documentation/foundation/fileprotectiontype/completeuntilfirstuserauthentication), `UIApplication.protectedDataWillBecomeUnavailableNotification`, `NSFileCoordinator.ReadingOptions.forUploading` (https://developer.apple.com/documentation/foundation/nsfilecoordinator/readingoptions/foruploading), `SwiftData Index(_:)` macro (https://developer.apple.com/documentation/swiftdata/index(_:)-74ia2), `CKSyncEngine` account change `signIn`/`signOut`, volume capacity keys in CoreFoundation constants.
- [S3] HIG Alerts: best practices and content (https://developer.apple.com/design/human-interface-guidelines/alerts)
- [S4] HIG Feedback (https://developer.apple.com/design/human-interface-guidelines/feedback)
- [S5] HIG Onboarding (https://developer.apple.com/design/human-interface-guidelines/onboarding)
- [S12] HealthKit `deleteObjects(of:predicate:)` and `delete(_:)`, `HKQuery.predicateForObjects(withMetadataKey:)`: https://developer.apple.com/documentation/healthkit/hkhealthstore/deleteobjects(of:predicate:withcompletion:)
- [S13] HIG Launching (launch-screen flash, "launch instantly"): https://developer.apple.com/design/human-interface-guidelines/launching
- [S22] HIG HealthKit privacy protection: https://developer.apple.com/design/human-interface-guidelines/healthkit
- [S24] HIG Loading: https://developer.apple.com/design/human-interface-guidelines/loading
- [S18] TN3164 Debugging the synchronization of NSPersistentCloudKitContainer (local store removal as reset): https://developer.apple.com/documentation/technotes/tn3164-debugging-the-synchronization-of-nspersistentcloudkitcontainer

Apple Developer Forums (community, confidence MEDIUM, anecdotal):
- [S6] SwiftData "simple" migration failing, 134504 root cause was unversioned shared models, Apple DTS confirmed, FB22652791: https://developer.apple.com/forums/thread/826633
- [S7] SwiftData not loading under iOS 26.1, 134140 missing mapping model, array attribute mapping changed, DTS workarounds: https://developer.apple.com/forums/thread/806161
- [S8] Core Data + File Protection and migrating a store without a Core Data model: https://developer.apple.com/forums/thread/682074 and https://developer.apple.com/forums/thread/837257
- [S9] Locked-device store and protected-data reports: https://developer.apple.com/forums/thread/120905, https://developer.apple.com/forums/thread/760119, https://developer.apple.com/forums/thread/756604
- [S19] How to completely reset SwiftData (delete all store files; reset CloudKit container in Console if synced): https://developer.apple.com/forums/thread/769086
- [S20] CloudKit duplicates and no unique constraints: https://developer.apple.com/forums/thread/699634, https://developer.apple.com/forums/thread/707519, https://developer.apple.com/forums/thread/787019 (old CloudKit data repopulating after local reset; page not retrievable, taken from search snippet)
- [S21] SwiftData model container fails when CloudKit storage is full (no replies): https://developer.apple.com/forums/thread/769329
- [S23] iOS 26 Liquid Glass and sheet dismissal glitches: https://developer.apple.com/forums/thread/826863, https://developer.apple.com/forums/thread/822769, https://developer.apple.com/forums/thread/800118
- [S25] SwiftData Schema Migration crash in production (fatalError on init, no answer): https://developer.apple.com/forums/thread/742904
- [S26] Handling SwiftData Initialization Errors (no replies): https://developer.apple.com/forums/thread/841153

Community and vendor pages (confidence MEDIUM-LOW):
- [S10] Donny Wals, A Deep Dive into SwiftData migrations (test with a real old store): https://www.donnywals.com/a-deep-dive-into-swiftdata-migrations/
- [S11] SwiftData migration checklists mentioning pre-migration backup: https://charleswiltgen.github.io/Axiom/skills/persistence/swiftdata-migration and https://blakecrosley.com/blog/swiftdata-migrations-guide (secondary, not authoritative)
- [S14] Day One data loss and recovery options (backup retention, merge restore): https://dayoneapp.com/guides/data-loss-and-recovery-options/
- [S15] Day One forum, "An error occurred during persistent store migration": https://forums.dayoneapp.com/forums/topic/opening-app-result-in-an-error-occurred-during-persistent-store-migration/
- [S16] Bear backup and restore (restore permanently deletes current notes): https://bear.app/faq/backup-restore/
- [S17] Bear FAQ on database location and migration risk: https://bear.app/faq/where-are-bears-notes-located/

Project sources: `.planning/milestones/v1.4-phases/11-ios-27-release-verification/11-DECISION-OBS-C.md`, `.claude/context/open-questions.md` (store recovery entry, owner requirement 2026-11-26), `docs/decisions/0012-onboarding-single-source-of-truth.md`, `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `StartupError.swift`, `ContainerLoadState.swift`, `drinkpulse/Features/Shell/StartupErrorView.swift`, `drinkpulse/Features/Settings/DeleteAllData.swift`, `drinkpulse/Services/HealthWriteHooks.swift`, `HealthService.swift`, `drinkpulse/drinkpulseApp.swift`.

Not used because unavailable: the GSD `research-plan` caching seam was not run (this session had no providers beyond Xcode MCP DocumentationSearch, WebSearch and WebFetch); findings are therefore not cached in the research store.
