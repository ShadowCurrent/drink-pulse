# Phase 15: Store recovery: restore and surfacing - Context

**Gathered:** 2026-12-22
**Status:** Ready for planning

<domain>
## Phase Boundary

A user whose data was set aside learns about it without a modal interruption, sees what the snapshot holds, and brings it back by merging it into current data or exports it. Settings, Today, Insights and onboarding stay consistent when no profile exists.

Requirements: REC-07, REC-08, REC-09, REC-10, REC-12, REC-13, REC-14 (REC-07 and success criterion 1 clarified by D-07).

Not in this phase:
- automatic local backups (Phase 15.1, REC-17, approved 2026-12-22);
- showing `evidence` folders or pre-migration backups to the user;
- choosing single drinks to restore;
- salvaging rows from a corrupt SQLite file;
- the visual redesign of `StartupErrorView`.

**Key fact:** since Phase 14 no production path creates a `snapshot` on purpose. `StoreRollback` writes `evidence`. A folder counts as a snapshot only when its manifest is missing or unreadable (pre-v1.5 folders, or a failed manifest write). The app is not on the App Store yet, so the known snapshot is the owner's own folder. The owner chose the full scope anyway, because Phase 15.1 gives these screens a permanent source of data.

</domain>

<decisions>
## Implementation Decisions

### Scope
- **D-01:** Build the full roadmap scope. Design the preview, merge and summary so that Phase 15.1 can feed them from a JSON backup as well as from a store snapshot: the screens and the merge must not depend on the data coming from a SQLite file.

### Card and navigation (D10 resolved)
- **D-02:** The recovery card is the first item on Today, above the hero card. It is visible only while unhandled recovered data exists.
- **D-03:** A tap pushes the recovered-data screen inside the Today navigation stack, like Your Drinks in Insights. Settings pushes the same screen in its own stack.
- **D-04:** The card has no close button and cannot be hidden. It stays until the data is handled.
- **D-05:** Settings shows a separate recovered-data section as its first section, only while unhandled data exists.

### Snapshot lifecycle
- **D-06:** Handling is one of: restore, successful export, dismiss (14 D-17). Each writes `handledAt` and starts the 30-day expiry. Manual delete works at once, after a destructive confirmation. A failed or cancelled export or restore is not handling.
- **D-07:** After handling, the Today card and the top Settings section disappear. A quiet row with the deletion date stays in the Settings Data section until the snapshot expires. It opens the same screen, so the user can restore again, export or delete at once. This clarifies success criterion 1.
- **D-08:** A snapshot that cannot be opened (corrupt, or a schema this build cannot read) still shows the card and the section. The screen explains that the data cannot be read and offers: save the raw files to Files, dismiss, delete. No restore and no counts. Do not claim a cause that the probes did not prove (14 D-03).
- **D-09:** A snapshot that opens and holds no drinks, no templates and no profile is not shown anywhere and is not deleted automatically. Delete All Data removes it. A snapshot with only a profile is not empty.

### Preview and merge
- **D-10:** The preview shows numbers only: number of drinks, date range, how many are new, how many already exist, and whether the snapshot holds a profile. No list of drinks.
- **D-11:** Restore only adds what is missing. When the same `uuid` exists in current data, the current record always stays, also when the snapshot has a newer `modifiedDate`. `DataImporter` uses last-writer-wins today, so restore needs its own merge policy. The normal JSON import keeps last-writer-wins.
- **D-12 (D12 resolved):** The loss of the event-to-template link on restore is accepted. The app shows that link nowhere and creates no templates outside the import.
- **D-13:** The result appears on the same screen: the preview turns into a summary (added, skipped, rejected). VoiceOver announces it. No result alert.
- **D-14:** When Apple Health writing is on, the summary is followed by a question whether to write the restored drinks to Health, like the existing backfill question. Without a yes, nothing is written. Only the drinks added by this restore are offered. An existing sample for the same event `uuid` is reused, never duplicated.

### Profile and onboarding (D4, D11 resolved)
- **D-15:** The app never creates a default profile after a recovery or a restore. Restore takes the profile from the snapshot only when no current profile exists. An existing profile is never changed by a restore.
- **D-16:** With onboarding done and no profile, Today and Insights keep everything that does not depend on the profile (drinks, calories, streaks). Limits, percentages and risk are replaced by a prompt to set up the profile. No number may come from the current WHO, male or 100 g fallbacks.
- **D-17:** Without a profile, amounts of alcohol are shown in grams of pure alcohol (density 0.789, independent of any guideline). Example: 500 ml at 5 % is 19.7 g. Display only; no formula changes. The owner confirmed this; the owner hand-verifies the values.
- **D-18:** The prompt opens a short profile sheet with sex, guideline and units, built from the existing onboarding parts. No welcome step and no Health step. Today, Insights and Settings use the same sheet. Settings shows the prompt instead of the endless spinner (OBS-C, REC-12).
- **D-19:** Delete All Data deletes the profile, sets `onboardingDone = false` in its own flow and shows onboarding, as ADR-0012 decision 3 requires. It no longer resets the profile to male, 70 kg and WHO. The flag changes only after the delete was saved. — **Reversibility:** costly — changes shipped behaviour, its tests and the confirmation text
- **D-20:** Delete All Data also clears `RecoveredStores/` and `PreMigrationBackups/` (REC-14), only after the delete was saved.

### Device acceptance (D15 resolved)
- **D-21:** The restore is first rehearsed on a copy of the owner's app container on the simulator. Then the owner runs the real restore on the iPhone, after exporting a backup. The agent never runs it on the physical device.
- **D-22:** The container copy holds real health data. Keep it outside the repository, never commit it, never log its contents, and delete it after acceptance.
- **D-23:** Rehearse opening the copied snapshot at the start of the phase, before the restore UI is built. The snapshot may come from an in-place schema amendment, so the current `MigrationPlan` may refuse to open it. If it does, stop and ask the owner: the restore path would then not work for the only known real snapshot.

### Claude's Discretion
- Layout for several snapshots at once (each one is handled on its own) and how the card words it.
- The exact English copy, icons and tint, within existing design-system parts.
- How the work is split into types and services, the scratch-copy location and its cleanup.
- How other screens (Add Drink, Edit Drink, History) treat a missing profile, as long as D-16 and D-17 hold.
- Export format for a readable snapshot: the existing JSON backup is the default, so the normal import can read it.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and requirements
- `.planning/ROADMAP.md`: Phase 15 goal and success criteria; Phase 15.1
- `.planning/REQUIREMENTS.md`: REC-07 to REC-10, REC-12 to REC-14, REC-17
- `.planning/phases/14-store-recovery-hardening-safety-net/14-CONTEXT.md`: D-14 to D-19 (no set-aside, manifest kinds, retention, backup root)

### Decisions
- `docs/decisions/0017-store-recovery-safety-net.md`: recovery safety net, retention rule
- `docs/decisions/0012-onboarding-single-source-of-truth.md`: the flag is the sole authority; no `@Query` observer may write it
- `docs/decisions/0010-cloudkit-ready-identity-and-lww.md`: `uuid` identity and `modifiedDate`
- `docs/decisions/0004-data-access-query-stateless-vm.md`, `docs/decisions/0008-services-layer.md`: data access and services

### Current behaviour
- `docs/architecture.md`: "Store-open safety net (Phase 14)", "Record identity, singleton, de-dup", "Data transfer (backup / restore)", Settings
- `docs/domain.md`: display units and density, import limits, guideline limits
- `AGENTS.md`: privacy, logging, UIKit limits, UI tests, 300-line limit

### Research (v1.5)
- `.planning/research/FEATURES.md`: Cat. 3 to 6 and 8 (restore, retention, profile, Health after restore)
- `.planning/research/PITFALLS.md`: L1-e (merge through a scratch copy, never a file swap), L1-h (flag and profile divergence)
- `.planning/research/SUMMARY.md`: C5, C15 and the owner decision table. This context settles D4, D10, D11, D12 and D15; D9 was settled in Phase 14.

### Apple documentation (Xcode MCP DocumentationSearch, 2026-12-22)
- HIG "Alerts: Best practices": avoid an alert at app start; make the information easy to discover instead
- HIG "Feedback: Best practices": status near the items it describes; confirm a significant completed action

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `RecoveryManifest` (`handledAt` exists, nothing writes it yet) and `RecoveryRetention.prune` (30-day expiry already implemented).
- `DataImporter`, `BackupExport`, `ImportValidation`: import path, JSON backup and value limits. `BackupExport` leaves out non-finite amounts and counts them.
- `StoreCopyExport` / `StoreFileCopyItem`: save the raw store files to Files (D-08), with cleanup of the temporary copies.
- `StoreFileSet`, `StoreProbe`, `StoreDiagnosis`: copy the file set and diagnose a snapshot that does not open.
- `HealthService.backfill` and the question in `HealthSection`: base for D-14.
- `NavigationCard` and `YourDrinksCard`: pattern for a card that pushes a screen.
- `ProfileStep`, `GuidelineStep`, `OnboardingChoiceRow`: parts for the short profile sheet.

### Established Patterns
- Views query with `@Query` and mutate through `modelContext`. No repository layer.
- `DataImporter.importData` does not save the context; the restore must save explicitly and handle a failed save.
- `DeleteAllData` order: Health samples, then one do/catch with rollback, then file cleanup.
- `StoreBootstrap.clearRecoveredStores` swallows errors (14-REVIEW asks for a logged or returned failure when Delete All Data relies on it).
- Test hooks go through `UITestSeed` launch arguments.

### Integration Points
- `DashboardView` (card above `TodayHeroCard`; the first-run entrance order starts at 0 there).
- `SettingsView` (`ProgressView()` when `profiles.first` is nil), `DataSection`, `DeleteAllDataSection`.
- `DashboardViewModel`, `InsightsViewModel`, `RowUnitContext`: `profile?... ?? .who / .male / 100 / .standardDrinks` fallbacks (D-16, D-17).
- `RootShellView`: `showsOnboarding` is set once at start; Delete All Data must be able to show the cover again.
- `RecordDeduplicator` and `UserProfileStore` (`fetchOrCreate` creates defaults and must not run on the recovery path).

</code_context>

<specifics>
## Specific Ideas

- "Recovered data" is a calm notice, not an error: no modal, no alarm.
- A drink the user deleted on purpose after the recovery counts as "new" in the preview and comes back with a restore. The app keeps no record of deletions, so it cannot tell the difference.

</specifics>

<deferred>
## Deferred Ideas

- **Phase 15.1, automatic local backups (REC-17):** approved by the owner on 2026-12-22. Details in 14-CONTEXT "Deferred Ideas".
- Restore that keeps the drink-to-template link (REC-F01).
- Salvaging rows from a corrupt SQLite file.

### Reviewed Todos (not folded)
- Diagnose Dashboard flash after sheet dismissal: Phase 18.
- The other matches (plan 0044 gate run, port device checks, contrast, dead code, chart cost and the rest) matched on generic words only and are unrelated to recovery.

</deferred>

---

*Phase: 15-store-recovery-restore-and-surfacing*
*Context gathered: 2026-12-22*
