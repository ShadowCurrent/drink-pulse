# Roadmap: DrinkPulse

## Milestones

- ✅ **v1.1 Weekly Summary Notification** — Phases 1-1.1 (shipped 2026-07-21)
- ✅ **v1.2 Swift 6 + App-Target Hardening** — Phases 2-3 (shipped 2026-07-28)
- ✅ **v1.3 Native Feel** — Phases 4-6 (shipped 2026-07-31), followed by Phase 7 (completed 2026-08-04)
- ✅ **v1.4 iOS 27 Migration & Modernization** — Phases 8-11 (shipped 2026-11-18)
- 🚧 **v1.5 Reliability Hardening** — Phases 12-18 (in progress)

## Phases

**Phase Numbering:**

- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)
- Phase numbers continue across milestones — v1.1 used 1 and 01.1; v1.2 used 2-3; v1.3 used 4-6 (plus Phase 7); v1.4 used 8-11; v1.5 uses 12-18 (never restart at 01)

<details>
<summary>✅ v1.1 Weekly Summary Notification (Phases 1-1.1) — SHIPPED 2026-07-21</summary>

- [x] Phase 1: Weekly Summary Notification (5/5 plans) — completed 2026-07-20
- [x] Phase 01.1: Address tech debt: weekly summary notification (1/1 plan) — completed 2026-07-21

Full detail: `.planning/milestones/v1.1-ROADMAP.md`

</details>

<details>
<summary>✅ v1.2 Swift 6 + App-Target Hardening (Phases 2-3) — SHIPPED 2026-07-28</summary>

- [x] Phase 2: Swift 6 Language Mode Migration (2/2 plans) — completed 2026-07-27
- [x] Phase 3: App Startup Hardening (2/2 plans) — completed 2026-07-28

Full detail: `.planning/milestones/v1.2-ROADMAP.md`

</details>

<details>
<summary>✅ v1.3 Native Feel (Phases 4-6) — SHIPPED 2026-07-31; Phase 7 completed 2026-08-04</summary>

- [x] Phase 4: Branded Static Launch Screen (1/1 plan) — completed 2026-07-30
- [x] Phase 5: Insights Chart Scrubbing (4/4 plans) — completed 2026-07-31
- [x] Phase 6: History List↔Calendar Directional Transition (1/1 plan) — completed 2026-07-31
- [x] Phase 7: SwiftUI List Performance & Gesture Audit (5/5 plans) — completed 2026-08-04

Full detail: `.planning/milestones/v1.3-ROADMAP.md`

</details>

<details>
<summary>✅ v1.4 iOS 27 Migration & Modernization (Phases 8-11) — SHIPPED 2026-11-18</summary>

- [x] Phase 8: iOS 27 Baseline & API Inventory (8/8 plans) — completed 2026-11-08
- [x] Phase 9: SwiftUI & Design System Modernization (10/10 plans) — completed 2026-11-13, with the D1 flicker exception
- [x] Phase 10: Data & Platform Integration Modernization (14/14 plans) — completed 2026-11-10
- [x] Phase 11: iOS 27 Release Verification (24/24 plans) — completed 2026-11-18

Override close: no milestone audit; 10 open artifacts acknowledged as deferred (see `.planning/STATE.md` Deferred Items).

Full detail: `.planning/milestones/v1.4-ROADMAP.md`

</details>

### 🚧 v1.5 Reliability Hardening (In Progress)

**Milestone Goal:** No store-open or migration failure and no Health write ends in silent data loss or divergence; the known failing and flaky UI tests and the Dashboard flash are diagnosed and fixed.

**Order (owner-approved 2026-12-06):** test foundation first; UI-test stabilization before any recovery UI work; store recovery in two phases (safety net, then restore and surfacing); Apple Health can run in parallel with the recovery phases; the index as SchemaV8 (plans 0055 and 0057 took V6 and V7) strictly after both recovery phases (hard dependency); Dashboard flash last (device-bound).

**Research:** `.planning/research/SUMMARY.md`. Owner decisions D1–D15 and contradictions C1–C15 are resolved in each phase's discuss-phase, not in this roadmap. Each phase below lists the decisions it must settle before planning.

- [x] **Phase 12: Test foundation and error characterization** - Store-failure fixtures, measured iOS 27.2 error shapes, golden schema hashes and migration-plan tests (completed 2026-12-11)
- [x] **Phase 13: UI-test stabilization** - Every failing or flaky L3 UI test classified and fixed or exempted with a stated reason; system UI matched by identifier (completed 2026-12-11)
- [x] **Phase 14: Store recovery hardening: safety net** - No automatic move-aside; classifier, pre-migration backup with rollback, persistent recovery state, retry and disk policy, blocking screen (completed 2026-12-20)
- [ ] **Phase 15: Store recovery: restore and surfacing** - Recovery notice, snapshot preview, merge restore, export, OBS-C empty state, profile consistency, Delete All Data cleanup
- [ ] **Phase 15.1: Automatic local backups** (INSERTED) - Rotating, verified JSON backups that the Phase 15 screens can restore
- [ ] **Phase 16: Apple Health write reliability** - Save failures caught and logged by category, interleaved update/remove proven safe, explicit removal of all DrinkPulse samples
- [ ] **Phase 17: SchemaV8 consumption-date index** - `SchemaV8` with a `MigrationStage` adds the `consumptionDate` index; fresh and upgraded installs match
- [ ] **Phase 18: Dashboard flash after Add Drink** - Flash cause measured on a device (or filed with Apple) and no visible flash on the owner's device

## Phase Details

### Phase 12: Test foundation and error characterization
**Goal**: Every later recovery and schema decision rests on measured iOS 27.2 simulator error shapes and on tests that catch an in-place schema amendment, so the owner's earlier data loss cannot recur unnoticed. Runs first because the classifier (Phase 14) and the schema work of Phase 17 both depend on its fixtures and hash guards.
**Depends on**: Nothing
**Requirements**: FOUND-01, FOUND-02, FOUND-03, FOUND-04
**Success Criteria** (what must be TRUE):
  1. A test helper produces a store fixture for each failure category (garbage, empty, truncated, unreadable file, read-only directory, unknown model version, store newer than the app, main file without `-wal`), and each fixture is used by at least one test.
  2. Characterization tests run on the iOS 27.2 simulator and record the exact error thrown when each fixture is opened; the recorded shapes are the reference for the Phase 14 classifier.
  3. Amending any frozen `SchemaVn` in place makes the golden-hash test fail, and its failure message tells an OS-caused hash change apart from an amendment.
  4. Migration-plan tests fail if version identifiers repeat or do not increase, and a fixture from every shipped schema version migrates to the latest version with every stored property intact.
**Owner decisions (discuss-phase)**: D-01 (store facts come only from read-only `import SQLite3` probes and the public SwiftData `Schema` API; no Core Data type in production or in tests; resolves research D1 per Phase 14 D-01 and AGENTS.md "no CoreData"); C3 (re-pin host-only evidence on the simulator).
**Plans**: 6/6 plans complete

Plans:
**Wave 1**
- [x] 12-01-PLAN.md — Store-failure fixture builder (8 categories), read-only SQLite3 reader, test-only SchemaV99 (wave 1)
- [x] 12-02-PLAN.md — Migration-plan structure tests, V5 fixture and per-property coverage guard (wave 1)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 12-03-PLAN.md — Error-shape characterization, D-14 probe re-pins, G3 on the builder, 12-ERROR-SHAPES.md (wave 2)
- [x] 12-04-PLAN.md — Golden schema hash table with AMENDED vs OS-change verdicts (wave 2)
- [x] 12-05-PLAN.md — Coverage registries and migration tests for V1-V4 (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 12-06-PLAN.md — Phase gate, owner full-suite decision, living docs (wave 3)

### Phase 13: UI-test stabilization
**Goal**: The UI-test gate is trustworthy before the recovery screens get their own UI tests: every L3 failing or flaky test is classified, deterministic defects are fixed in the product or exempted narrowly with owner approval, and no test depends on the simulator's Polish system locale.
**Depends on**: Nothing
**Requirements**: UIT-01, UIT-02, UIT-03
**Success Criteria** (what must be TRUE):
  1. Each L3-listed UI test has been run three times in isolation, and its classification (deterministic defect, order-dependent, locale-dependent or timing) is recorded.
  2. Every listed test passes when run in isolation, or is covered by a narrowed exemption whose reason the owner approved; no test is blanket-skipped.
  3. Audit findings classified as deterministic defects are fixed in the product UI (for example contrast or AX5 clipping), not muted in the test.
  4. No UI test matches system UI (save panels, share sheets, system alerts) by a localized label; all match by identifier or position.
**Owner decisions (discuss-phase)**: approval of each narrowed exemption (UIT-02); C9 confirmed by owner order (L3 before recovery UI).
**Plans**: 15/15 plans complete; full suite green 2026-12-11 (1557 passed, 0 failed, 16 opt-in skips) (sequential: one Xcode MCP session, one simulator, one shared triage ledger; run thresholds enforced by `13-runs-gate.sh`)

Plans:
**Wave 1**
- [x] 13-01-PLAN.md — Triage ledger, audit-class inventory (D-02), 3x isolated runs of functional rows under the Polish baseline (wave 1)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 13-02-PLAN.md — 3x isolated runs of every confirmed audit method with issue keys; visual-defect list (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 13-03-PLAN.md — Shared English launch helper (en_US, D-13/D-16) with Swift Testing tests, runner calendar, four week-math Insights tests migrated, regression runs (wave 3)

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 13-04-PLAN.md — Helper migration: remaining Onboarding and Insights launch sites, onboarding en_US side effects (wave 4)

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 13-05-PLAN.md — Helper migration: Dashboard launch sites, Dashboard regression (wave 5)

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 13-06-PLAN.md — Helper migration: Add Drink launch sites, volume and currency regression (wave 6)

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 13-07-PLAN.md — Helper migration: Settings launch sites, Settings and Export regression (wave 7)

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 13-08-PLAN.md — Helper migration: Shell and first four History launch sites, no D1 run (wave 8)

**Wave 9** *(blocked on Wave 8 completion)*
- [x] 13-09-PLAN.md — Helper migration: remaining History launch sites, whole-target zero-bare-initializer gate (wave 9)

**Wave 10** *(blocked on Wave 9 completion)*
- [x] 13-10-PLAN.md — Polish-locale suite and the one-time UIT-03 system-UI audit (wave 10)

**Wave 11** *(blocked on Wave 10 completion)*
- [x] 13-11-PLAN.md — Functional fixes: AddDrinkTypeList seed, leaked defaults reset (D-06), Export bounded wait (D-15), History edit tests (D-08 path) (wave 11)

**Wave 12** *(blocked on Wave 11 completion)*
- [x] 13-12-PLAN.md — Visual defect diagnosis with rendered variants; owner decision per defect, D13-xx exemptions, D-11/D-12 (wave 12, checkpoint)

**Wave 13** *(blocked on Wave 12 completion)*
- [x] 13-13-PLAN.md — Owner-chosen product fixes for visual defects, audits 3/3 (wave 13)

**Wave 14** *(blocked on Wave 13 completion)*
- [x] 13-14-PLAN.md — Audit helper split, counted system-control exemptions, approved D13-xx exemptions, D11-31 narrowing (wave 14)

**Wave 15** *(blocked on Wave 14 completion)*
- [x] 13-15-PLAN.md — D1 guard at 5/5 (D-17), closeout sweep, existing conditional skips recorded, living docs, full-suite proposal (wave 15, checkpoint)

**Cross-cutting constraints:** <!-- gsd:generated -->
- The test target builds with zero warnings in drinkpulseUITests

**UI hint**: yes

### Phase 14: Store recovery hardening: safety net
**Goal**: Opening or migrating the store can never silently lose data: nothing moves the store aside automatically, every migration has a restorable backup, every recovery event survives a killed process, and the user sees a blocking screen with a clear next step.
**Depends on**: Phase 12, Phase 13
**Requirements**: REC-01, REC-02, REC-03, REC-04, REC-05, REC-06, REC-11, REC-15, REC-16
**Success Criteria** (what must be TRUE):
  1. When the store fails to open, the app never moves it aside: a proven-corrupt store shows the blocking screen, which explains the damage and lets the user save a copy to Files; a store from a newer app version shows 'update the app'; a locked-device or low-space failure leaves every store file untouched.
  2. Before any schema migration the `.sqlite`, `-wal` and `-shm` files are copied to a pre-migration backup, and no migration starts if that copy fails; when a migration fails, the failed files are kept as evidence and the backup is put back at the latest on the next launch, before any container opens (owner decision 2026-12-19), the same build does not retry and a new build retries on its first launch.
  3. A recovery event recorded on disk survives a killed process and a failed second open, and a snapshot that contains data is never deleted automatically before the user has handled it (retention rule documented).
  4. The blocking screen offers "Check for update" (App Store page through `openURL`; hidden until the App Store ID is set, REC-15 as amended 2026-12-11), "Email the developer" (`mailto:` with diagnostics that contain no personal or health data) and "Share Diagnostic Details"; the app itself makes no network request.
  5. Each failure class has its documented retry policy, and a test proves peak extra disk usage during migration and repeated retries stays within 4.5 x the store size and persistent extra usage within 3 x (one verified backup, single latest copy, and only the latest failed copy).
**Owner decisions (discuss-phase)**: D1 (probes; the newer-store guard is weaker without them, C4/C14), D2 (settled by REC-01: always ask first), D3 (recovery folders in device backups), D6 (retention rule), D8 (settled by REC-04: no migration without a backup), D9 (set-aside action for `unknown` failures), REC-16 retry policy per class and the 2–3× free-space factor; C13 (locked-device and disk-full shapes unverified, default "do not move").
**Plans**: 5/5 plans complete

Plans:
**Wave 1**
- [x] 14-01-PLAN.md — Diagnose, never move: typed StartupError, read-only probes and D-02 classifier, move-aside and trim removed (tracer: newer store -> cannot-open, files untouched) (wave 1)
- [x] 14-02-PLAN.md — State file with journal and failure marker, build identity, verified single-latest backup and restore, export copy, retention rule, free-space bound (wave 1)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 14-03-PLAN.md — Functional blocking screen: diagnostics text, screen model, ContainerLoader retry policy, pure-renderer view, Debug hooks and wiring UI tests; owner checkpoints for copy address and support email (wave 2)
- [x] 14-04-PLAN.md — Store-open coordinator: pending detection, preflight, backup, journal, probe-decided rollback with evidence, per-build blocking; makeContainer routed (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 14-05-PLAN.md — Real-file end-to-end (unchanged and changed failed migrations) and REC-16 disk-usage proofs, owner approval of the amendment wording, ADR-0017, requirement and roadmap amendments, living docs, device checklist, full-suite proposal (wave 3)
**UI hint**: yes

### Phase 15: Store recovery: restore and surfacing
**Goal**: A user whose data was set aside learns about it without a modal interruption, can see what a recovered snapshot holds, and can bring it back by merging it into current data or export it; Settings and onboarding stay consistent after recovery or restore. Builds on the Phase 14 snapshot catalog and classifier.
**Depends on**: Phase 13, Phase 14
**Requirements**: REC-07, REC-08, REC-09, REC-10, REC-12, REC-13, REC-14
**Success Criteria** (what must be TRUE):
  1. While unhandled recovered data exists, the Dashboard shows a non-modal recovery card and Settings shows a recovered-data section; neither appears once the data is handled. A quiet row in the Settings Data section stays until the 30-day expiry (15 D-07).
  2. User can open a recovered snapshot and see the number of drinks, the date range, and how many are new versus already present, before restoring.
  3. User can restore a snapshot by merging it (deduplicated by `uuid`, nothing overwritten) and then sees a summary of what was restored and skipped; user can also export the snapshot as a backup file.
  4. Settings without a user profile shows an explicit state instead of an endless spinner (OBS-C), and after a recovery or restore the onboarding flag and profile agree, with no guideline numbers computed from a profile the user did not set or restore.
  5. Delete All Data also removes recovery snapshots and pre-migration backups.
**Owner decisions (discuss-phase)**: settled 2026-12-22 in `15-CONTEXT.md`: D4, D10, D11, D12 and D15 (D9 was settled in Phase 14).
**Plans**: 4/5 plans executed

**Wave 1**
- [x] 15-01-PLAN.md — Rehearsal on the owner's copy (blocking), then the reading layer: list, scratch copy, stable identity, crash guard, handled state; ADR 0018 Proposed (wave 1)
- [x] 15-02-PLAN.md — No profile: grams, no limits, prompt and profile sheet on Today, Insights and Settings (wave 1; can run while 15-01 waits for the owner)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 15-03-PLAN.md — Restore by merging, recovered-data screen with every state, Settings section and quiet row, export, dismiss, delete (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 15-04-PLAN.md — Card on Today, list of several copies, Apple Health question (wave 3)

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 15-05-PLAN.md — Delete All Data with profile, copies and backups, onboarding restart, ADR 0018 Accepted, rehearsal and owner's restore (wave 4)

**UI hint**: yes

### Phase 15.1: Automatic local backups (INSERTED)
**Goal**: A corrupt store, an in-place schema amendment or a failed migration cannot cost the user their history, because a recent backup in a store-independent format exists on the device and can be merged back. Reuses the Phase 15 preview, merge and summary.
**Depends on**: Phase 15
**Requirements**: REC-17
**Success Criteria** (what must be TRUE):
  1. The app writes a periodic JSON backup into its own folder without a user action and without a network request.
  2. A new backup is proven to decode before an older good one is rotated out.
  3. User can preview an automatic backup and restore it by merging, with the Phase 15 screens and rules.
  4. Delete All Data removes the automatic backups.
**Owner decisions (discuss-phase)**: how often to back up, how many copies to keep, and whether the `corruptFile` blocking screen offers a restore from the latest backup (14-CONTEXT "Deferred Ideas").
**Plans**: TBD
**UI hint**: yes

### Phase 16: Apple Health write reliability
**Goal**: No Health write ends in a silent failure, an orphaned sample or a duplicate, and the user can clean DrinkPulse data out of Apple Health on request. Services-only and independent of the schema and recovery code, so it can run in parallel with Phases 14 and 15.
**Depends on**: Nothing
**Requirements**: HLTH-01, HLTH-02, HLTH-03
**Success Criteria** (what must be TRUE):
  1. A failed save of the Health link is caught and logged by category only; no `try?` remains on that path and no personal or health data appears in the log.
  2. Tests of each interleaving (update-then-remove, remove-then-update, write-then-remove, double update) show that no orphaned or duplicated Health sample remains.
  3. User can remove all DrinkPulse samples from Apple Health, including orphaned ones, through an explicit action with a confirmation step.
**Owner decisions (discuss-phase)**: D7 (whether and where the hook saves the link cache; C7), D14 (settled by HLTH-03: cleanup action is in v1.5); C8 (verify `predicateForObjects(withMetadataKey:)` against the Apple symbol page before use).
**Plans**: TBD
**UI hint**: yes

### Phase 17: SchemaV8 consumption-date index
**Goal**: History and Insights date queries are backed by an index on `ConsumptionEvent.consumptionDate`, delivered as a new `SchemaV8` and `MigrationStage` with all data preserved. Runs strictly after both recovery phases because the pre-migration backup, rollback and restore must ship before any device runs a new schema; uses the Phase 12 hash and migration guards.
**Depends on**: Phase 12, Phase 14, Phase 15, Phase 15.1
**Requirements**: IDX-01, IDX-02
**Success Criteria** (what must be TRUE):
  1. A store from the previous schema version opens through the V8 plan without recovery, and the SQLite schema shows an index on the `consumptionDate` column with every row and sampled value unchanged.
  2. A fresh install and an upgraded install end up with the same schema and indexes.
  3. The previous live shape is frozen as its own `SchemaV7` snapshot and the Phase 12 golden-hash and migration-plan tests pass with V8 added (no shipped version amended).
**Owner decisions (discuss-phase)**: D13 (explicit approval before SchemaV8 reaches any device); C1 spike first (does `#Index` change the entity hash on the iOS 27.2 simulator; `hashModifier` needed); C10 (assert the indexed column, not the index name).
**Note**: `SchemaV6` is the time zone of a drink (plan 0055, ADR-0022). The files in `.planning/research/` still say V5 to V6 for the index; read them as V7 to V8. `SchemaV7` is drink templates (plan 0057, ADR-0023; the owner put it before phases 15 and 15.1 on 2026-12-30).
**Plans**: TBD

### Phase 18: Dashboard flash after Add Drink
**Goal**: The flash after Add Drink dismissal, open since 2026-09, is either measured to a cause and fixed or reproduced minimally and filed with Apple. Last because it is device-bound and the index change in Phase 17 could move the symptom.
**Depends on**: Phase 17
**Requirements**: FLASH-01, FLASH-02
**Success Criteria** (what must be TRUE):
  1. The cause of the flash is measured on a device with Instruments (Animation Hitches, SwiftUI) and screen recording, or a minimal reproduction is filed with Apple Feedback.
  2. The owner confirms that dismissing Add Drink shows no visible flash on their device.
**Owner decisions (discuss-phase)**: D5 (approve a physical-device Instruments session; project memory says simulator only); any UIKit change in the shell needs owner approval first (AGENTS.md, ADR-0014).
**Plans**: TBD
**UI hint**: yes

## Progress

**Execution Order:**
12 → 13 → 14 → 15 → 15.1 → 17 → 18, with 16 able to run in parallel with 14 and 15.

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 12. Test foundation and error characterization | v1.5 | 6/6 | Complete    | 2026-12-11 |
| 13. UI-test stabilization | v1.5 | 15/15 | Complete    | 2026-12-11 |
| 14. Store recovery hardening: safety net | v1.5 | 5/5 | Complete    | 2026-12-20 |
| 15. Store recovery: restore and surfacing | v1.5 | 4/5 | In Progress | - |
| 15.1. Automatic local backups | v1.5 | 0/TBD | Not started | - |
| 16. Apple Health write reliability | v1.5 | 0/TBD | Not started | - |
| 17. SchemaV8 consumption-date index | v1.5 | 0/TBD | Not started | - |
| 18. Dashboard flash after Add Drink | v1.5 | 0/TBD | Not started | - |

**Full-suite runs:** propose (never start) at the end of Phases 14, 15 and 17, which touch shared Domain code (AGENTS.md); the owner decides.
