# Requirements: DrinkPulse

**Defined:** 2026-12-06
**Milestone:** v1.5 Reliability Hardening
**Core Value:** Every logged drink and every guideline comparison stays accurate and private — on-device by default, with no account ever required.

Research: `.planning/research/SUMMARY.md` (owner decisions D1–D15 and contradictions C1–C15 are resolved in discuss-phase, not here).

## v1 Requirements

Requirements for this milestone. Each maps to a roadmap phase.

### Test foundation

- [x] **FOUND-01**: Test helpers build a store fixture for every failure category: garbage file, empty file, truncated file, unreadable file, read-only directory, unknown model version, store newer than the app, and a main-file-only copy without `-wal`
- [x] **FOUND-02**: Characterization tests on the iOS 27.2 simulator record the real error thrown when opening each fixture, so classification rests on measured shapes
- [x] **FOUND-03**: A golden-hash test for every frozen `SchemaVn` fails when a shipped schema is amended in place, with a message that tells an OS-caused hash change apart from an amendment
- [x] **FOUND-04**: Migration-plan tests prove version identifiers are unique and strictly increasing, and a fixture from every shipped schema version migrates to the latest version with every stored property intact

### Store recovery

- [x] **REC-01**: The app never moves the store aside; when the store file is proven corrupt, the blocking screen explains it and lets the user save a copy to Files (amended per Phase 14 D-14, owner-approved)
- [x] **REC-02**: A store written by a newer app version is never moved aside; the user is told to update the app
- [x] **REC-03**: Transient failures (device locked before first unlock, not enough free space) never move or modify the store
- [x] **REC-04**: Before any schema migration, the complete store file set (`.sqlite`, `-wal`, `-shm`) is copied to a pre-migration backup; if the copy fails, no migration is attempted
- [x] **REC-05**: When a migration fails, the app puts the pre-migration backup back in place, keeps the failed files aside as evidence, records a marker with the build number and failure kind, and shows the blocking screen; the same build does not retry the migration, and a new build retries it automatically on its first launch
  - Interpretation (Phase 14 D-07): if free space after the rollback is below max(4.5 x store size, 50 MB), the marker kind is outOfSpace and the same build may retry once; otherwise the kind is migrationFailed and the build is blocked until a new build. Failed files are kept as evidence only when the failed migration changed the live store; an unchanged store gets the marker only.
- [x] **REC-06**: Recovery state is stored on disk and survives a killed process and a failed second open, so no recovery event is ever lost silently
- [x] **REC-07**: While recovered data exists that the user has not handled, a non-modal notice is shown (Dashboard card and a Settings section)
  - Clarification (Phase 15 D-07): after the data is handled, a quiet row with the deletion date stays in the Settings Data section until the 30-day expiry. A snapshot that opens and holds no data is not shown (D-09).
- [x] **REC-08**: User can preview a recovered snapshot before restoring it (number of drinks, date range, how many are new and how many already exist)
- [x] **REC-09**: User can restore a recovered snapshot by merging it into current data (deduplicated by `uuid`, nothing overwritten) and sees a summary of what was restored and skipped
- [x] **REC-10**: User can export a recovered snapshot as a backup file
- [x] **REC-11**: A snapshot that contains data is never deleted automatically before the user has handled it; the retention rule is documented
- [x] **REC-12**: Settings shows an explicit state instead of an endless spinner when no user profile exists (OBS-C)
- [x] **REC-13**: After a recovery or restore, the onboarding flag and the user profile are consistent (ADR-0012); guideline numbers are never silently computed from a profile the user did not set or restore (exact behaviour decided in discuss-phase, D4 and D11)
- [x] **REC-14**: Delete All Data also clears the recovery snapshots and pre-migration backups
- [x] **REC-15**: The blocking screen offers "Check for update" (opens the DrinkPulse App Store page through `openURL`, no network request by the app), "Email the developer" (`mailto:` prefilled with diagnostics that contain no personal or health data; the user sends it) and the existing "Share Diagnostic Details"
  - Amendment (owner, 2026-12-11): Check for update appears only once an App Store ID constant is set; until then the newer-store variant shows text only (update the app).
- [x] **REC-16**: Each failure class (not enough space, device locked, failed migration, corrupt file, newer store) has a defined retry policy, manual Retry or an automatic retry and when (decided in discuss-phase); repeated attempts never add persistent disk usage (one backup per source schema version, only the latest failed copy kept); free space is checked before a migration against a bound of 2–3× the store size (exact factor decided in discuss-phase), and a test proves peak disk usage during migration and repeated retries stays within that bound
  - Interpretation (Phase 14 D-05, D-18; bounds amended by the owner 2026-12-13 after the 14-05 measurement): one verified pre-migration backup is kept (single latest copy) and only the latest failed-migration evidence folder; the free-space bound before a migration is max(4.5 x store size, 50 MB); a test proves peak extra disk usage during migration and repeated retries stays within 4.5 x store size and persistent extra usage within 3 x store size (an evidence folder holds the migrated store with its -wal, measured about 1.6 x store size). The test counts files under the store directory only; files SQLite or SwiftData write elsewhere and growth shorter than one 2 ms sample are not measured.
- [ ] **REC-17**: The app keeps automatic local backups in the JSON backup format, independent of the store format and schema version; a new backup is verified before an older one is rotated out; the user can restore one by merging it (as in REC-09); Delete All Data removes them (owner-approved 2026-12-22)

### Apple Health

- [ ] **HLTH-01**: A failed save of the Health link is caught and logged by category only (no `try?`, no personal or health data in logs)
- [ ] **HLTH-02**: Interleaved update and remove of the same drink never leave an orphaned or duplicated Health sample, proven by tests of each interleaving
- [ ] **HLTH-03**: User can remove all DrinkPulse samples from Apple Health, including orphaned ones, through an explicit action with confirmation

### UI tests

- [x] **UIT-01**: Every failing or flaky UI test listed in audit item L3 is run three times in isolation and classified (deterministic defect, order-dependent, locale-dependent or timing)
- [x] **UIT-02**: Deterministic failures are fixed in the product, or covered by a narrowed exemption with a stated reason approved by the owner; the listed tests pass in isolation
- [x] **UIT-03**: UI tests match system UI by identifier or position, never by a localized label

### Schema index

- [ ] **IDX-01**: `SchemaV8` (`SchemaV6` is the time zone of a drink, plan 0055; `SchemaV7` is drink templates, plan 0057) with a new `MigrationStage` adds an index on `ConsumptionEvent.consumptionDate`; existing stores get the index (verified in the SQLite schema) with all data preserved
- [ ] **IDX-02**: A fresh install and an upgraded install end up with the same schema and indexes

### Dashboard flash

- [ ] **FLASH-01** (dropped 2027-01-02, the flash no longer occurs): The cause of the Dashboard flash after Add Drink dismissal is measured on a device with Instruments, or a minimal reproduction is filed with Apple Feedback
- [x] **FLASH-02**: Dismissing Add Drink shows no visible flash on the owner's device, confirmed by the owner

## Future Requirements

Deferred to a later milestone. Tracked but not in the current roadmap.

- **REC-F01**: Restore that keeps the link between a drink and its template (model-to-model restore)
- **REC-F02**: Recovery gate for CloudKit sync (marker records whether sync was on; restore aware of re-downloaded data)

## Out of Scope

| Feature | Reason |
|---------|--------|
| "Use the app now" escape hatch on the blocking screen (set data aside, start empty, merge after update) | Owner decision 2026-12-06: the app waits for the fixing update instead |
| Checking the App Store for a new version from inside the app | Needs a network request; AGENTS.md allows no network except CloudKit sync |
| Automatic move-aside of the store on any error | Root cause of the owner's earlier data loss |
| Restore that replaces current data | Destroys data entered since the recovery (Bear precedent) |
| Automatic restore on launch without the user's action | Surprising for sensitive health data |
| Enabling CloudKit sync | Separate one-way step (audit L10) |
| BAC estimate | Needs owner design approval (audit L9) |
| Third-party crash reporters or analytics | Privacy promise |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| FOUND-01 | Phase 12 | Complete |
| FOUND-02 | Phase 12 | Complete |
| FOUND-03 | Phase 12 | Complete |
| FOUND-04 | Phase 12 | Complete |
| UIT-01 | Phase 13 | Complete |
| UIT-02 | Phase 13 | Complete |
| UIT-03 | Phase 13 | Complete |
| REC-01 | Phase 14 | Complete |
| REC-02 | Phase 14 | Complete |
| REC-03 | Phase 14 | Complete |
| REC-04 | Phase 14 | Complete |
| REC-05 | Phase 14 | Complete |
| REC-06 | Phase 14 | Complete |
| REC-11 | Phase 14 | Complete |
| REC-15 | Phase 14 | Complete |
| REC-16 | Phase 14 | Complete |
| REC-07 | Phase 15 | Complete |
| REC-08 | Phase 15 | Complete |
| REC-09 | Phase 15 | Complete |
| REC-10 | Phase 15 | Complete |
| REC-12 | Phase 15 | Complete |
| REC-13 | Phase 15 | Complete |
| REC-14 | Phase 15 | Complete |
| REC-17 | Phase 15.1 | Pending |
| HLTH-01 | Phase 16 | Pending |
| HLTH-02 | Phase 16 | Pending |
| HLTH-03 | Phase 16 | Pending |
| IDX-01 | Phase 17 | Pending |
| IDX-02 | Phase 17 | Pending |
| FLASH-01 | Phase 18 | Dropped |
| FLASH-02 | Phase 18 | Complete |

**Coverage:**
- v1 requirements: 31 total
- Mapped to phases: 31
- Unmapped: 0

---
*Requirements defined: 2026-12-06*
*Last updated: 2026-12-22 after the Phase 15 discussion (REC-07 clarified, REC-17 added)*
