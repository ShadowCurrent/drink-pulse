---
phase: quick-261205-fjy
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Services/HealthBulkRemoval.swift
  - drinkpulse/Services/HealthService.swift
  - drinkpulse/Features/Settings/DeleteAllData.swift
  - drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift
  - drinkpulse/Features/Settings/Components/DataSection.swift
  - drinkpulse/Localizable.xcstrings
  - drinkpulseTests/Services/FakeHealthStore.swift
  - drinkpulseTests/Services/HealthServiceBulkRemoveTests.swift
  - drinkpulseTests/Features/Settings/DeleteAllDataTests.swift
  - drinkpulseTests/Features/Settings/DeleteAllDataTests+Failures.swift
  - drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift
  - docs/architecture.md
  - docs/DEVLOG.md
  - .planning/AUDIT-BACKLOG-2026-11-30.md
  - .claude/context/current-focus.md
autonomous: true
requirements:
  - QUICK-261205-fjy

must_haves:
  truths:
    - "Delete All Data runs in this order and no other: (1) remove the app's Apple Health samples for every ConsumptionEvent through HealthService; (2) in ONE do/catch, with no await between the first delete and the save: delete all ConsumptionEvent and DrinkTemplate rows, reset the profile to defaults plus touch(), call ModelContext.save(); (3) only after the save returned, call StoreBootstrap.clearRecoveredStores(root:). Nothing in this path uses the optional-try form."
    - "If the fetch, a delete or the save fails: the user sees one error alert, the context is rolled back (events, templates and profile are unchanged in the store and on screen), the RecoveredStores snapshots are NOT cleared, and the outcome is storeFailed. Running Delete All Data again afterwards works (the Health step finds nothing left to remove)."
    - "A Health failure never blocks the deletion (owner decision 2026-12-05): write permission denied while at least one event carries a Health sample link, or a delete error on one or more samples, gives outcome deleted(healthRemovalIncomplete: true). The app data is deleted, the snapshots are cleared, and the user sees ONE warning alert saying some Health data could not be removed and must be deleted in the Health app. A store failure outranks the Health warning (only the error alert is shown)."
    - "Delete All Data never triggers a Health permission prompt: when Health is unavailable or authorization is notDetermined the app cannot have written samples, so the Health step is a silent no-op (no requestAuthorization call, no warning). The Write to Apple Health toggle is not consulted: samples written while the toggle was on are removed even if it is now off."
    - "Logging uses os.Logger (subsystem com.drinkpulse.app) with counts and error type names only: no UUIDs, dates, volumes, notes or other health data."
    - "On the real screen (XCUITest, -dp_uitest seeding): confirming Delete All Data dismisses the alert with no second alert, the Settings version footer is still at the bottom of the screen, and History shows 'No Drinks Yet' with the seeded 500 ml row gone."
    - "BuildProject reports zero warnings, scoped tests pass on the iPhone 18 Pro simulator (verified from the xcresult device name; unit classes plus exactly ONE UI class; RunAllTests never started by the agent), no Swift file exceeds 300 lines, no schema change, nothing pushed."
  artifacts:
    - path: "drinkpulse/Services/HealthBulkRemoval.swift"
      provides: "typed result of the bulk Health removal: attempted, failed, samplesMayRemain, needsUserWarning, nothingToRemove"
    - path: "drinkpulse/Services/HealthService.swift"
      provides: "removeAllSamples(of:) plus a throwing private deleteSample shared with the existing best-effort removeSample path"
    - path: "drinkpulse/Features/Settings/DeleteAllData.swift"
      provides: "DeleteAllData.run(...) async -> Outcome: the ordered, testable delete-all logic"
    - path: "drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift"
      provides: "the Delete All Data Form section: confirmation, in-flight guard, error and Health-warning alerts, preview"
    - path: "drinkpulseTests/Features/Settings/DeleteAllDataTests.swift"
      provides: "happy-path tests: Health first, committed save, profile reset, snapshots cleared after the save"
    - path: "drinkpulseTests/Features/Settings/DeleteAllDataTests+Failures.swift"
      provides: "save failure with rollback, Health denied, partial failure, no prompt, retry"
    - path: "drinkpulseTests/Services/HealthServiceBulkRemoveTests.swift"
      provides: "bulk removal semantics: success, partial failure, all fail, denied, notDetermined, unavailable, lookup fallback"
    - path: "drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift"
      provides: "real-screen proof that confirming Delete All Data empties History"
  key_links:
    - from: "drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift"
      to: "drinkpulse/Features/Settings/DeleteAllData.swift"
      via: "the confirm action calls DeleteAllData.run(in:profile:healthService:) and maps the Outcome to an alert"
    - from: "drinkpulse/Features/Settings/DeleteAllData.swift"
      to: "drinkpulse/Services/HealthService.swift"
      via: "healthService.removeAllSamples(of:) before any deletion"
    - from: "drinkpulse/Features/Settings/DeleteAllData.swift"
      to: "drinkpulse/Domain/Persistence/StoreBootstrap.swift"
      via: "StoreBootstrap.clearRecoveredStores(root:) after the save returned"
    - from: "drinkpulse/Features/Settings/Components/DataSection.swift"
      to: "drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift"
      via: "DataSection's body ends with DeleteAllDataSection() in place of the old private deleteSection"
---

<objective>
Fix "Delete All Data" (audit backlog item M1, priority [I], `.planning/AUDIT-BACKLOG-2026-11-30.md`). Today `DataSection.deleteAllData()` deletes events and templates with the optional-try form, never calls `save()`, and calls `StoreBootstrap.clearRecoveredStores()` unconditionally and first. A failed delete is invisible, the recovery snapshots are destroyed even when nothing was deleted, and the user's Apple Health samples survive "Delete all data".

Purpose: "Delete All Data" must be complete and honest. Health samples go first, the store delete is committed with one explicit `save()` in a do/catch, the recovery snapshots are discarded only after that commit, and every failure that matters (store failure, Health samples left behind) is told to the user.

Output: a typed bulk Health removal on `HealthService`, an extracted testable `DeleteAllData` helper, a new `DeleteAllDataSection` view (also keeps `DataSection.swift` well under 300 lines), unit tests at the per-layer coverage targets, one XCUITest class, and the living docs.

Decisions (the item text is the contract; a quick item has no CONTEXT.md, so IDs are D-FJY-n):
- D-FJY-1 (item text) Order: Health removal first, then delete events and templates with do/catch, profile reset with `profile.touch()`, `save()` in the same do/catch, `clearRecoveredStores(root:)` only after the save succeeded.
- D-FJY-2 (owner decision 2026-12-05) A Health removal failure (write not authorized, or errors on some samples) does NOT stop the deletion. Continue, then show one warning: some Health samples could not be removed and must be deleted in the Health app. `String(localized:)`, English.
- D-FJY-3 (item text) A store failure shows an error alert and leaves RecoveredStores untouched.
- D-FJY-4 (item text) `os.Logger`, subsystem `com.drinkpulse.app`, no PII: counts and error categories only.
- D-FJY-5 (item text) Extract the logic out of the view into a small testable helper; `DataSection.swift` stays under 300 lines.
- D-FJY-6 (item text) Tests: Swift Testing unit tests with a fake `HealthWriting` (success, denied, partial failure gives the warning, save failure keeps RecoveredStores, success clears it, via `clearRecoveredStores(root:)` and a temp dir) mirroring the source tree, plus ONE XCUITest in `drinkpulseUITests/Features/Settings/` driving the real flow under `-dp_uitest`.
- D-FJY-7 (item text) No schema change; CloudKit and HealthKit forward-compat rules from AGENTS.md hold; docs audit, DEVLOG entry, M1 marked done.

Claude's discretion, decided here (flag to the owner at review, none contradicts the item text):
- Warn rule for "not authorized": only when write permission is `.denied` AND at least one event carries a `healthKitUUID` (the app linked a Health sample before). Health unavailable, or authorization `.notDetermined`, means the app cannot have written anything: silent no-op, and never a `requestAuthorization` call (a permission sheet in the middle of "Delete all data" would be a bad surprise). Without this rule a user who declined Health at onboarding would get a false "could not be removed" warning on every delete. Known gap: a denied user whose events lost their cached `healthKitUUID` (interrupted write, restored backup) gets no warning; the app cannot query samples without write access, so this cannot be detected.
- Rollback on failure: after a failed delete or save, call `ModelContext.rollback()`. The main context autosaves (autosaveEnabled is true), so pending deletions would otherwise stay in the context, empty the UI, and could be committed later, which contradicts the error alert. To make rollback revert only this operation's own changes, the helper first flushes pre-existing unsaved changes (`hasChanges`) with a save, before the Health step.
- No `await` between the first delete call and the save, so autosave cannot commit a half-finished delete (events gone, templates still there).
- The Health removal is sequential and goes through the existing per-event `runSerial` chain, so it cannot race a queued write or update of the same event. A very large history makes it slower; accepted (rejected alternative: one atomic `deleteObjects` call with a source predicate, which would also remove orphan samples but changes the `HealthWriting` protocol and gives no per-sample partial-failure report, which the owner decision asks for).
- Persistence seam: `DeleteAllData.run` takes a `save` closure (default is `ModelContext.save()`) so a save failure is testable without a corrupt store. It is the data-access boundary the repo rule asks tests to mock at.
- New view `DeleteAllDataSection` owns the confirm alert, an `isDeleting` guard (button disabled while the async run is in flight) and the two result alerts. `DataSection` keeps its `@Query` for export.
- A recovery-snapshot clear that itself fails stays best effort inside `StoreBootstrap.clearRecoveredStores` (out of scope, Domain/Persistence).
- Four new catalog keys under `settings.data.deleteAll.` (error and healthWarning, title and message each).

Apple sources (AGENTS.md rule 5; read by the planner through Xcode MCP DocumentationSearch on 2026-12-05):
- `HKHealthStore.deleteObjects(of:predicate:)` (HealthKit): "Your app can delete only those objects that it has previously saved to the HealthKit store. If the user revokes sharing permission for an object type, you can no longer delete those objects." Not determined fails with `errorAuthorizationNotDetermined`, denied with `errorAuthorizationDenied`. "When deleting multiple objects, if any object cannot be deleted, none of them are deleted." Users can always delete their data in the Health app. This is why a denied user needs the warning and why the removal must not prompt. `HealthKitAdapter` is NOT changed by this plan, so no Apple API is added or replaced on the HealthKit side.
- `ModelContext.delete(model:where:includeSubclasses:)` (SwiftData): removes the models "during the next save operation", so the delete is only committed by `save()`. `ModelContext` overview: the main context autosaves; `hasChanges` reports unsaved changes; `rollback()` "discard[s] any pending inserts and deletes and ... restore[s] changed models to their most recent saved state". `insert(_:)` doc: a rollback before the next save discards a newly inserted model, which is why pending changes are flushed first.
- API availability: `save()`, `delete(model:)`, `fetch` are already used in this app; `rollback()` and `hasChanges` are new to the app. The MCP excerpts show no availability line for them. Executor: read the availability line for `ModelContext.rollback()` and `hasChanges` (DocumentationSearch, then the developer.apple.com documentation JSON for `swiftdata/modelcontext/rollback()` if MCP does not return the page) and record it in the DEVLOG. The project minimum is iOS 27.0, so no `#available` gate is expected.
- Skills were not used as a source for any API decision.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@/Users/fempter/Developer/drinkpulse/AGENTS.md
@/Users/fempter/Developer/drinkpulse/.planning/STATE.md
@/Users/fempter/Developer/drinkpulse/.planning/AUDIT-BACKLOG-2026-11-30.md
@/Users/fempter/Developer/drinkpulse/drinkpulse/Features/Settings/Components/DataSection.swift
@/Users/fempter/Developer/drinkpulse/drinkpulse/Services/HealthService.swift
@/Users/fempter/Developer/drinkpulse/drinkpulse/Services/HealthWriting.swift
@/Users/fempter/Developer/drinkpulse/drinkpulse/Services/HealthKitAdapter.swift
@/Users/fempter/Developer/drinkpulse/drinkpulse/Services/HealthWriteHooks.swift
@/Users/fempter/Developer/drinkpulse/drinkpulse/Services/UITestHealthStore.swift
@/Users/fempter/Developer/drinkpulse/drinkpulse/Domain/Persistence/StoreBootstrap.swift
@/Users/fempter/Developer/drinkpulse/drinkpulse/Features/History/EventActions.swift
@/Users/fempter/Developer/drinkpulse/drinkpulseTests/Services/FakeHealthStore.swift
@/Users/fempter/Developer/drinkpulse/drinkpulseTests/Services/HealthServiceRemoveSampleTests.swift
@/Users/fempter/Developer/drinkpulse/drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift
@/Users/fempter/Developer/drinkpulse/drinkpulseUITests/Features/Settings/SettingsUITests.swift
@/Users/fempter/Developer/drinkpulse/drinkpulseUITests/Features/Settings/AppVersionUITests.swift

## Existing interfaces the executor builds on (verified by the planner, do not re-derive)

- `protocol HealthWriting: Sendable` (Services/HealthWriting.swift): `isHealthDataAvailable`, `requestAuthorization() async throws -> Bool`, `authorizationStatus() -> HealthAuthStatus` (`.notDetermined`, `.denied`, `.authorized`), `save(grams:date:eventUUID:) async throws -> UUID`, `sampleUUID(forEventUUID:) async throws -> UUID?`, `delete(uuid:) async throws`. No protocol change is needed or wanted.
- `HealthService` (`@MainActor final class`, Services/HealthService.swift, 172 lines): `init(store: HealthWriting)`, private `performRemoveSample(healthKitUUID:eventUUID:)` (authorization guard via `isAuthorizedForWrite()`, which REQUESTS authorization when notDetermined, then lookup by `dp_event_uuid` with the captured UUID as fallback, then `store.delete(uuid:)`, all errors logged and swallowed), private `runSerial(_:_:)` (per-event-UUID task chain, work closure is `@MainActor @escaping () async -> Void`), `logger` with category HealthService. `removeSample`, `remove`, `write`, `update`, `backfill` keep their current behaviour and logs.
- `HealthService` is provided to views as `@Environment(\.healthService) var healthService: HealthService?` (nil only in previews).
- `ConsumptionEvent` (Domain/ConsumptionEvent.swift): `uuid`, `healthKitUUID: UUID?` (device-local cache, not synced, not exported), designated init takes `volumeMl:abv:category:icon:` plus optional fields. `UserProfile` defaults: weight 70.0, male, `.who`, weekly goal 100.0, `.metric`, currency "USD", ABV precision 5, `.standardDrinks`; `touch()` bumps `modifiedDate`.
- `StoreBootstrap.clearRecoveredStores(root: URL? = nil)` is `nonisolated static`; with a root it removes that folder (existing test `StoreBootstrapTests.clearRecoveredStores_removesFolder` shows the temp-dir pattern).
- `FakeHealthStore` (drinkpulseTests/Services, 57 lines): `available`, `status`, `authorizesOnRequest`, `throwOnSave`, `throwOnDelete`, `throwOnQuery`, `init(seed: [eventUUID: sampleUUID])`, counters `saveCount`, `deleteCount`, `queryCount`, `deletedUUIDs`, `samplesByEvent`; errors `FakeHealthError`.
- UI tests: launch arguments `-dp_onboarding_done YES -dp_uitest YES` (plus `-dp_uitest_unit metric`); the default fixture is the male profile plus one 500 ml 5 percent beer logged now; under `-dp_uitest` the store is in memory and `HealthService.defaultStore()` returns `UITestHealthStore` (always authorized, no samples until something is written). `SettingsUITests.test_deleteAll_cancel_keepsData` shows how to scroll to the row (`app.buttons["Delete All Data"]`, `app.collectionViews.firstMatch.swipeUp()`), the alert (`app.alerts["Delete All Data?"]`, buttons "Cancel" and "Delete All") and the History row helper (`app.buttons` whose label contains "500 ml"). `AppVersionUITests` finds the footer by identifier `settings.appVersion`. The History empty state title is "No Drinks Yet" (`history.emptyTitle`). `UITestSeed.swift` is 294 lines: do NOT edit it (no new hook is needed).
- Localizable.xcstrings entries use `"extractionState" : "manual"` with an `en` `stringUnit` of state `translated`; the existing delete keys are `settings.data.deleteAll`, `.message`, `.title` and `action.deleteAll` ("Delete All").
- Project rules that bind every task: files under 300 lines; English only; `String(localized:)` for user strings; no force unwraps or `try!` in production; no `print`; no network or third-party SDK; Swift Testing for new tests; tests placed in the mirrored folder at creation time; Xcode MCP for builds and tests with `workspaceIdentifier` resolved at run time (XcodeListWorkspaces, the entry whose `workspacePath` ends with `drinkpulse.xcodeproj`); iPhone 18 Pro simulator only (check XcodeListRunDestinations first, switch with XcodeSwitchRunDestination if the active destination is anything else, verify the device in the xcresult); scoped runs only: unit classes plus exactly ONE UI class; never start RunAllTests; do not edit `.planning/STATE.md` (the quick-batch orchestrator owns it); commit locally only, no push, no authorship or AI attribution lines in commit messages.
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: Tracer - Delete All Data on one path end to end: Health removal first, delete and save in one do/catch, recovery snapshots cleared only after the save</name>
  <reversibility rating="reversible">Additive: one new service method, one new helper, one new view; the old inline function is removed from the view. Reverting is one commit; no data format, schema or protocol change.</reversibility>
  <precondition>The Xcode active run destination is the iPhone 18 Pro simulator, not a physical device (XcodeListRunDestinations; switch with XcodeSwitchRunDestination). `workspaceIdentifier` for drinkpulse.xcodeproj resolved through XcodeListWorkspaces.</precondition>
  <files>drinkpulse/Services/HealthBulkRemoval.swift, drinkpulse/Services/HealthService.swift, drinkpulse/Features/Settings/DeleteAllData.swift, drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift, drinkpulse/Features/Settings/Components/DataSection.swift, drinkpulse/Localizable.xcstrings, drinkpulseTests/Features/Settings/DeleteAllDataTests.swift</files>
  <behavior>
    - Happy path through real in-memory SwiftData plus a fake HealthWriting: a context holding two events (each seeded in a `FakeHealthStore` with a sample and carrying `healthKitUUID`), one template and one profile with non-default values. `DeleteAllData.run(...)` with an authorized `HealthService` returns `.deleted(healthRemovalIncomplete: false)`.
    - Health first: the injected `save` closure records `fake.deleteCount` when it runs; the value equals the event count (both samples were removed before the store save).
    - Committed: after the run, a SECOND `ModelContext` on the same container fetches 0 events and 0 templates (proves the explicit save ran, since a delete alone is only pending).
    - Profile reset: the profile fields equal the defaults listed in the context block and `modifiedDate` is later than before the run.
    - Snapshots cleared after the save: a temp recovery root holding a dummy file exists at the start; the `save` closure records that it still exists when it runs; after the run it does not exist.
    - `healthService == nil` (previews) gives the same outcome and result without a crash.
  </behavior>
  <read_first>
    - drinkpulse/Features/Settings/Components/DataSection.swift (whole file: the state vars, the body ending in `deleteSection`, `deleteSection`, `deleteAllData()`, the preview)
    - drinkpulse/Services/HealthService.swift (whole file) and drinkpulse/Services/HealthWriting.swift
    - drinkpulse/Features/History/EventActions.swift (precedent for a feature-local helper that logs with Logger and receives the context from the view)
    - drinkpulseTests/Services/FakeHealthStore.swift and drinkpulseTests/Features/History/HistoryDayTotalTests.swift lines 1-30 (in-memory `ModelContainer` plus `ModelContext(container)` pattern)
    - drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift (temp recovery root helper `makeTempRecoveryRoot` and cleanup pattern; copy the idea, do not depend on its private helper)
    - drinkpulse/Domain/DrinkTemplate.swift (initialiser, for the test fixtures)
    - drinkpulse/Localizable.xcstrings lines 1920-1960 (key style and sort position)
  </read_first>
  <action>
Scope note: the tracer deliberately spans every layer the plan touches (service, helper, view, catalog, test) so the architecture is proven end to end in one commit; each file edit is small and the later tasks only add tests and a refinement. Do not split it across commits.

RED first. Create drinkpulseTests/Features/Settings/DeleteAllDataTests.swift as a `@MainActor struct DeleteAllDataTests` (Swift Testing, per D-FJY-6). Give it helpers WITHOUT an access modifier (internal) so the Failures extension file in Task 2 can reuse them: a function that builds an in-memory `ModelContainer` for ConsumptionEvent, DrinkTemplate and UserProfile; a function that makes a unique temp recovery root URL under the temp directory plus a way to create it with a dummy file and to remove it afterwards (use `defer` in each test so a failed expectation still cleans up); and a function that seeds a context with N events whose uuids are seeded into a `FakeHealthStore` (set `healthKitUUID` to the seeded sample id), one template, and a profile with deliberately non-default values, then calls `save()` on the context so a later rollback has a saved state to return to. Write the tests in the behavior block, one claim per test. The `save` closure used to observe ordering captures a small local box (class or inout-free local var) and then calls `try context.save()`. The build fails on the missing `DeleteAllData` type and `removeAllSamples`: that is the RED state.

GREEN, layer by layer, smallest real implementation of each:

1. Services/HealthBulkRemoval.swift: an `Equatable, Sendable` struct with `attempted: Int`, `failed: Int`, `samplesMayRemain: Bool`, a computed `needsUserWarning` (true when failed is above zero or samplesMayRemain), and a static `nothingToRemove` (all zero, false). Doc-comment it: attempted counts per-event removals that were tried, failed counts those that threw, samplesMayRemain means write permission is denied while events carry a Health link.

2. Services/HealthService.swift (keep the file well under 300 lines): split the private removal into a throwing private function `deleteSample(healthKitUUID:eventUUID:)` holding the existing resolve-then-delete logic (lookup by dp_event_uuid first, captured UUID only as fallback). The one intentional difference: if the lookup throws AND there is no captured UUID, rethrow the lookup error instead of treating it as "nothing to delete", so a bulk caller can count it as a failure; delete errors are rethrown. Keep `performRemoveSample` as the thin best-effort wrapper (authorization guard, call deleteSample inside do/catch, log the same way), so `removeSample` and `remove` keep their observable behaviour and the existing HealthService tests stay green. Add `func removeAllSamples(of events: [ConsumptionEvent]) async -> HealthBulkRemoval`. Tracer behaviour: if Health is unavailable or `authorizationStatus()` is not `.authorized`, return `.nothingToRemove` (Task 2 refines the denied case); otherwise loop over the events, run each removal through the existing `runSerial(event.uuid)` chain, count failures (capture a local flag mutated inside the work closure; if Swift 6 rejects that capture, make `runSerial` generic over its result instead and keep the chain semantics unchanged), and log ONE summary line with the attempted and failed counts only. This method must never call `requestAuthorization`, never consult the Write to Apple Health toggle, and never mutate the events.

3. Features/Settings/DeleteAllData.swift: `@MainActor enum DeleteAllData` with a nested `enum Outcome: Equatable` (cases `deleted(healthRemovalIncomplete: Bool)` and `storeFailed`), a private static Logger (subsystem com.drinkpulse.app, category DeleteAllData) and `static func run(in context: ModelContext, profile: UserProfile?, healthService: HealthService?, recoveryRoot: URL? = nil, save: (ModelContext) throws -> Void = { try $0.save() }) async -> Outcome`. Body, in this order, per D-FJY-1 and D-FJY-3: (a) one do/catch around: if `context.hasChanges`, flush it with `save`; then fetch all ConsumptionEvent rows. A failure here returns `.storeFailed` after logging (nothing was touched yet). (b) Health step: `healthRemovalIncomplete = await healthService?.removeAllSamples(of: events).needsUserWarning ?? false`. (c) one do/catch, with no await inside it: `try context.delete(model: ConsumptionEvent.self)`, `try context.delete(model: DrinkTemplate.self)`, reset the profile when non-nil to the defaults listed in the context block and call `touch()`, then `try save(context)`. In the catch: `context.rollback()`, log the error TYPE name only, return `.storeFailed`. (d) only after (c) completed without throwing: `StoreBootstrap.clearRecoveredStores(root: recoveryRoot)`, log one line, return `.deleted(healthRemovalIncomplete:)`. No optional-try form anywhere, no print, no user data in log strings (counts and error type names only; mark any interpolation private by default).

4. Features/Settings/Components/DeleteAllDataSection.swift (new view, one concept per file): `@Environment(\.modelContext)`, `@Environment(\.healthService)`, `@Query private var profiles: [UserProfile]`, `@State` for the confirmation flag, `isDeleting` and a small private `Notice` enum (`storeFailure`, `healthWarning`). Move the existing delete `Section` here unchanged in structure and identifiers: the destructive text button "settings.data.deleteAll" (disabled while `isDeleting`), the confirmation alert with the existing title, message, "action.deleteAll" destructive button and cancel, and the footer `AppVersionFooter().padding(.top, 16)` with its doc comment about FINDINGS trade-off 6 and D0043-5. The confirm action starts a `Task` that sets `isDeleting`, awaits `DeleteAllData.run(in: modelContext, profile: profiles.first, healthService: healthService)` and maps the outcome: `.storeFailed` sets notice storeFailure, `.deleted(healthRemovalIncomplete: true)` sets healthWarning, otherwise nothing. Two more alerts on the same button, each bound with the Binding get/set style already used in DataSection: error alert (title key settings.data.deleteAll.error.title, message key settings.data.deleteAll.error.message, one OK button with role cancel using action.ok) and Health warning alert (keys settings.data.deleteAll.healthWarning.title and .message, one OK button). Mandatory `#Preview` with an in-memory container and `Form { DeleteAllDataSection() }`, same shape as the existing DataSection preview.

5. Features/Settings/Components/DataSection.swift: remove `showDeleteConfirm`, `deleteSection` and `deleteAllData()` with their MARK lines, and end `body` with `DeleteAllDataSection()` where `deleteSection` was. Keep the `@Query profiles` (export uses it). Do not touch the import, export or alert code.

6. Localizable.xcstrings: add the four keys with `extractionState` manual and `en` `stringUnit` translated, placed between `settings.data.deleteAll` and `settings.data.deleteAll.message` to match Xcode's key ordering. English values: error title "Couldn't Delete All Data"; error message "Your drink logs and templates were not deleted. Please try again."; Health warning title "Some Health Data Remains"; Health warning message "Your data in this app was deleted, but some drinks could not be removed from Apple Health. Open the Health app to delete them there." Keep the JSON valid (check with a JSON parser after the edit).

REFACTOR. Confirm `deleteSample` is the only place that does resolve-then-delete, that DataSection.swift shrank, and that the new files carry no file-header comment (project rule). Record the Apple API availability lines for `rollback()` and `hasChanges` as described in the objective (kept for the Task 3 DEVLOG entry).
  </action>
  <verify>
    <automated>Xcode MCP: BuildProject, then GetBuildLog with severity warning returns no entries (zero warnings, Swift 6 strict concurrency clean); RunSomeTests for DeleteAllDataTests plus the existing HealthService regression classes HealthServiceTests, HealthServiceRemoveSampleTests, HealthServiceOrderingTests, HealthServiceConcurrencyTests, HealthServiceUpdateTargetTests and HealthWriteHooksTests (identifiers from GetTestList); then shell gates from the repo root: `grep -v '^ *//' drinkpulse/Features/Settings/DeleteAllData.swift | grep -c 'try?'` [HEAD=absent EXPECT==0]; `grep -v '^ *//' drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift | grep -c 'try?'` [HEAD=absent EXPECT==0]; `grep -v '^ *//' drinkpulse/Features/Settings/Components/DataSection.swift | grep -c 'try?'` [HEAD=4 EXPECT==2, the two left are the import readers, out of scope]; `grep -c 'clearRecoveredStores' drinkpulse/Features/Settings/Components/DataSection.swift` [HEAD=1 EXPECT==0]; `grep -v '^ *//' drinkpulse/Features/Settings/DeleteAllData.swift | grep -c 'clearRecoveredStores'` [HEAD=absent EXPECT==1]; `grep -c '^    "settings.data.deleteAll\.' drinkpulse/Localizable.xcstrings` [HEAD=2 EXPECT==6]; `python3 -m json.tool drinkpulse/Localizable.xcstrings > /dev/null` exits 0 [HEAD=0 EXPECT=0]</automated>
  </verify>
  <done>Confirming Delete All Data removes Health samples first, deletes events and templates, resets and touches the profile and commits with one save inside one do/catch, and only then clears the recovery snapshots; a failed fetch, delete or save returns storeFailed, rolls back and leaves the snapshots alone. The new unit tests pass, the HealthService regression classes stay green, the build has zero warnings, DataSection.swift no longer holds the delete code or any clearRecoveredStores call, and the four catalog keys exist.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Expansion - pin the Health failure semantics and the store-failure paths</name>
  <reversibility rating="reversible">Test code plus a small, well-covered refinement of one service method; no data or protocol change.</reversibility>
  <files>drinkpulse/Services/HealthService.swift, drinkpulseTests/Services/FakeHealthStore.swift, drinkpulseTests/Services/HealthServiceBulkRemoveTests.swift, drinkpulseTests/Features/Settings/DeleteAllDataTests+Failures.swift</files>
  <behavior>
    HealthServiceBulkRemoveTests (Swift Testing, `@MainActor struct`, fake HealthWriting only):
    - Authorized, every removal succeeds: attempted equals the event count, failed 0, samplesMayRemain false, needsUserWarning false, `deletedUUIDs` holds every sample, the fake has no samples left.
    - Partial failure (a new `failingDeleteUUIDs` set on the fake makes one chosen sample's delete throw): failed 1, the other samples are still deleted (the loop continues), needsUserWarning true.
    - Every delete throws (`throwOnDelete`): failed equals attempted, needsUserWarning true.
    - An event with no sample in Health and no cached link counts as attempted, not failed.
    - Lookup failure (`throwOnQuery`) with a cached `healthKitUUID`: falls back to the cached id, deletes it, failed 0. Lookup failure with no cached link: failed 1.
    - Denied with at least one event carrying a `healthKitUUID`: samplesMayRemain true, attempted 0, failed 0, needsUserWarning true, the store saw no delete and no authorization request.
    - Denied with no event carrying a link: `.nothingToRemove`, no warning.
    - notDetermined, even with `authorizesOnRequest` true and linked events: `.nothingToRemove`, the new request counter stays 0, status unchanged, no delete (never prompts).
    - Health unavailable: `.nothingToRemove`, `deleteCount` and `queryCount` both 0.
    - Empty event list while authorized: attempted 0, no warning.

    DeleteAllDataTests+Failures (an `extension DeleteAllDataTests` reusing the internal helpers):
    - Save throws (the `save` closure throws a local test error): outcome `.storeFailed`; a second context still fetches the original events and templates; the profile values equal the pre-run values (rollback restored them); the temp recovery root and its dummy file still exist; the Health samples were already removed (documented behaviour, safe to retry).
    - Health denied with linked events: `.deleted(healthRemovalIncomplete: true)`, data gone in a second context, recovery root removed.
    - Health partial failure: same outcome and effects as denied.
    - Health denied AND save throws: `.storeFailed` (the store failure outranks the warning), recovery root kept.
    - Health notDetermined: `.deleted(healthRemovalIncomplete: false)`, no authorization request, data gone.
    - `profile == nil`: events and templates deleted, `.deleted(healthRemovalIncomplete: false)`.
    - Retry: a first run with a throwing save returns `.storeFailed`; a second run with the default save on the same context returns `.deleted(healthRemovalIncomplete: false)`, deletes the data and clears the recovery root.
    - Unsaved changes pending before the run (insert one extra event without saving, then run with a throwing save): the pre-flush save fails first, outcome `.storeFailed`, no Health call was made (`deleteCount` 0). This pins that nothing is touched when the flush fails.
  </behavior>
  <read_first>
    - drinkpulseTests/Services/FakeHealthStore.swift (57 lines) and drinkpulseTests/Services/HealthServiceRemoveSampleTests.swift lines 1-60 (style, `@MainActor struct`, one claim per test)
    - drinkpulseTests/Features/Settings/DeleteAllDataTests.swift (the helpers written in Task 1)
    - drinkpulse/Services/HealthService.swift (the Task 1 `removeAllSamples` and `deleteSample`)
  </read_first>
  <action>
RED first (D-FJY-2, D-FJY-6). Extend drinkpulseTests/Services/FakeHealthStore.swift with two additions and nothing else: a `failingDeleteUUIDs` set (delete throws `FakeHealthError.delete` when the uuid is in it, counted in `deleteCount` like any attempted delete) and a read-only `authRequestCount` that `requestAuthorization()` increments before anything else. Keep the file well under 300 lines and keep every existing member and behaviour unchanged. Create drinkpulseTests/Services/HealthServiceBulkRemoveTests.swift and drinkpulseTests/Features/Settings/DeleteAllDataTests+Failures.swift with the behavior block above. Run them: the denied-with-linked-events, notDetermined and unavailable cases fail against the Task 1 tracer, which returns `.nothingToRemove` for every non-authorized status; that is the RED state. The remaining cases pin behaviour the tracer already implements and may pass at once; if any of them fails, fix the implementation, not the test.

GREEN. In `HealthService.removeAllSamples(of:)` replace the tracer's single early return with an explicit decision on the three outcomes, still before any store call: Health unavailable gives `.nothingToRemove`; `.notDetermined` gives `.nothingToRemove` (the app never asked, so it never wrote; never prompt); `.denied` counts the events whose `healthKitUUID` is non-nil and returns samplesMayRemain true with attempted and failed 0 when that count is above zero, otherwise `.nothingToRemove`; `.authorized` runs the loop from Task 1. Log the denied case with the linked-event COUNT only. Do not change `HealthKitAdapter`, `HealthWriting`, `UITestHealthStore` or any other `HealthService` method.

REFACTOR. Check that the two new test files use the shared helpers instead of copies, that every test name states a behaviour (for example `removeAllSamples_continuesAfterFailure_whenOneSampleDeleteThrows`), that no test file exceeds 300 lines (split the Failures file by concern if it does), and that coverage of `HealthService.swift` and `DeleteAllData.swift` meets the Services (85 percent) and view-model-level (90 percent) targets: read the line coverage for those two files from the xcresult of the scoped run if the scheme has coverage enabled (`xcrun xccov view --report --files-for-target` on the xcresult), otherwise record in the SUMMARY that coverage was not measured and list each branch with the test that covers it.
  </action>
  <verify>
    <automated>Xcode MCP: RunSomeTests for HealthServiceBulkRemoveTests, DeleteAllDataTests (the suite includes the Failures extension) and the HealthService regression classes HealthServiceTests, HealthServiceRemoveSampleTests, HealthServiceOrderingTests, HealthServiceConcurrencyTests, HealthServiceUpdateTargetTests, HealthWriteHooksTests (identifiers from GetTestList), all passing on the iPhone 18 Pro simulator, with the new test names visible in the xcresult; BuildProject then GetBuildLog severity warning returns no entries; `find drinkpulseTests -name '*.swift' | xargs wc -l | awk '$1 > 300 && $2 != "total" {print}'` prints nothing [HEAD=nothing EXPECT=nothing]</automated>
  </verify>
  <done>The bulk Health removal reports success, partial failure, total failure, denied, notDetermined and unavailable as specified, never prompts and never mutates events; Delete All Data keeps the snapshots and rolls back when the save fails, continues and reports a warning when Health fails, lets a store failure outrank the warning, and can be retried. All new and existing HealthService tests pass.</done>
</task>

<task type="auto">
  <name>Task 3: Real-screen UI test, living docs, final gates and the full-suite proposal</name>
  <reversibility rating="reversible">One new UI test class and documentation edits; no production change.</reversibility>
  <files>drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift, docs/architecture.md, docs/DEVLOG.md, .planning/AUDIT-BACKLOG-2026-11-30.md, .claude/context/current-focus.md</files>
  <read_first>
    - drinkpulseUITests/Features/Settings/SettingsUITests.swift lines 200-263 (delete-all cancel test and the scroll, openSettings, openHistory and eventRow helpers)
    - drinkpulseUITests/Features/Settings/AppVersionUITests.swift (footer lookup by identifier `settings.appVersion`)
    - drinkpulseUITests/Features/History/HistoryDaySectionsUITests.swift lines 70-85 (empty state: `app.staticTexts["No Drinks Yet"]`)
    - docs/architecture.md lines 147-195 (Services layer), 116-135 (Settings bullet) and 470-480 (the clearRecoveredStores bullet); re-read each region right before editing it
    - docs/DEVLOG.md last 25 lines (entry format: date, time, What, Why, Apple sources, Rejected alternatives, Verification, Open)
    - .planning/AUDIT-BACKLOG-2026-11-30.md lines 40-50 and 88-100 (row M1 and the Group 2 bullet)
    - .claude/context/current-focus.md lines 1-30
  </read_first>
  <action>
UI test (D-FJY-6, AGENTS.md "UI tests"). Create drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift: `@MainActor final class DeleteAllDataUITests: XCTestCase`, `continueAfterFailure = false`, launch arguments `-dp_onboarding_done YES -dp_uitest YES -dp_uitest_unit metric` (same shape as SettingsUITests). One test, `test_deleteAll_confirm_emptiesHistory_andLeavesNoAlert`, with this flow and a message on every assertion: (1) open History and assert a button whose label contains "500 ml" exists, so the later absence means something; (2) open Settings, scroll the Form until "Delete All Data" is hittable, tap it; (3) assert the alert "Delete All Data?" exists and `app.alerts.count` is 1 (Form section modifiers must present once, plan 0043 review focus 2), tap "Delete All" inside that alert; (4) assert the alert is gone and that no second alert appears within about two seconds (the success path must show neither the error nor the Health warning under UITestHealthStore); (5) assert the element with identifier `settings.appVersion` still exists (guards the section move: the version footer must still close the screen); (6) open History and assert the static text "No Drinks Yet" exists within 10 seconds and no button whose label contains "500 ml" exists. Match app-rendered English text only; never match system UI by label. No new launch hook and no edit to UITestSeed.swift. The error and Health-warning alerts are covered by the Task 1 and Task 2 unit tests (the Health store under `-dp_uitest` is always authorized, so the warning cannot occur there); state this honestly in the SUMMARY as the residual wiring risk and propose a hook-driven second UI test to the owner rather than adding one unasked.

Run it: Xcode MCP RunSomeTests for DeleteAllDataUITests alone (exactly ONE UI class; do not run SettingsUITests or AppVersionUITests, which also touch the moved section, in the same run), and confirm from the xcresult that the test name appears and the device is iPhone 18 Pro. If it fails on layout rather than behaviour, fix the test's scrolling or waits, never by weakening an assertion.

Living docs audit (AGENTS.md: docs are part of the change). Scoped edits only, re-reading the region first:
1. docs/architecture.md: (a) in the Services layer paragraph, extend the HealthService member list with the bulk removal: `removeAllSamples(of:)` returns the typed `HealthBulkRemoval`, is used only by Delete All Data, ignores the Write to Apple Health toggle, never requests authorization, and skips silently when Health is unavailable or not determined; (b) in the Settings bullet, add that the Delete All Data row is `DeleteAllDataSection` and its logic lives in the feature-local `DeleteAllData` helper (Health first, one do/catch with a single save, rollback on failure, snapshots cleared only after the save, `save` seam for tests), called by the view with the view's context like `EventActions`; (c) rewrite the bullet that says clearRecoveredStores is called by "Delete all data" so it states the new guarantee: it runs only after the delete was saved, so a failed delete never discards recovery snapshots.
2. docs/DEVLOG.md: append (never edit) an entry "audit M1 done: Delete All Data" with the real date and time, What, Why, the D-FJY decisions including the owner decision of 2026-12-05, the Apple sources and API availability lines recorded in Task 1, rejected alternatives (one atomic Health `deleteObjects` call by source predicate; blocking the delete on a Health failure; requesting authorization from the delete path; no rollback), verification (device and iOS version from the xcresult, test classes run, warnings count, coverage or the branch-to-test mapping), the residual UI-wiring risk, and Open (full-suite proposal pending the owner).
3. .planning/AUDIT-BACKLOG-2026-11-30.md: mark row M1 done in the same style as the M2 row ("Done 2026-12-05 (quick 261205-fjy)." plus a one-sentence summary, then "Was: ..." with the old text) and mark the M1 bullet in the Group 2 section done. Leave M10 and every other row untouched.
4. .claude/context/current-focus.md: add one bullet in the same style as the 261205-9xc line: quick 261205-fjy, audit M1 done, what changed in one sentence, scoped tests green, nothing pushed, full-suite proposal pending the owner.
5. Audit and record "no change needed" in the SUMMARY for: README.md (line 49 still says delete all data, accurate), .planning/PROJECT.md, .planning/ROADMAP.md, docs/domain.md, .claude/context/open-questions.md (its statement that the only code touching RecoveredStores besides recovery is Delete All Data remains true). Do not edit `.planning/STATE.md`.

Final gates, in this order: (a) BuildProject then GetBuildLog severity warning: zero warnings; (b) the 300-line find command from AGENTS.md prints nothing; (c) one last scoped RunSomeTests over every unit class from Tasks 1 and 2 plus `StoreBootstrapTests` (it owns the clearRecoveredStores test) and the single UI class DeleteAllDataUITests, verified from the xcresult (device iPhone 18 Pro, new test names present, zero failures); (d) privacy review: grep the new and changed production files for network APIs, `print` calls and user-data log interpolations (none expected); (e) confirm no schema change and no `HealthKitAdapter`, `HealthWriting`, `UITestSeed` edit with `git diff --stat`.

Full suite: never start it. In the SUMMARY and the DEVLOG entry PROPOSE a full-suite run to the owner and say it is recommended (3 or more test classes affected: HealthService regression classes, the new service and helper classes, plus the moved Settings section exercised by SettingsUITests and AppVersionUITests that were deliberately not run); the owner decides, and the decision is recorded. If the owner prefers a narrower step, offer running SettingsUITests and AppVersionUITests in separate single-UI-class runs.

Commits (local only, never push, no authorship or AI attribution lines): one commit for the Swift and catalog changes and tests, message in the repo style such as `fix(settings): delete all data removes Health samples first, commits with one save and clears recovery snapshots only after it [quick 261205-fjy]`; one docs commit such as `docs: audit M1 done, delete all data fix logged [quick 261205-fjy]`. Stage explicit paths, never `git add -A`.
  </action>
  <verify>
    <automated>Xcode MCP: RunSomeTests for DeleteAllDataUITests (the only UI class) plus the unit classes DeleteAllDataTests, HealthServiceBulkRemoveTests, HealthServiceTests, HealthServiceRemoveSampleTests, HealthServiceOrderingTests, HealthServiceConcurrencyTests, HealthServiceUpdateTargetTests, HealthWriteHooksTests and StoreBootstrapTests all pass, xcresult device is iPhone 18 Pro; BuildProject then GetBuildLog severity warning returns no entries; `find drinkpulse drinkpulseTests drinkpulseUITests -name '*.swift' -not -path '*/Preview Content/*' | xargs wc -l | awk '$1 > 300 && $2 != "total" {print}'` prints nothing [HEAD=nothing EXPECT=nothing]; `grep -c 'Done 2026-12-05 (quick 261205-fjy)' .planning/AUDIT-BACKLOG-2026-11-30.md` [HEAD=0 EXPECT>=1]; `grep -c 'DeleteAllData' docs/architecture.md` [HEAD=0 EXPECT>=2]; `git diff --stat dbec0ecd0a748a8c2b8d590cc42840df44823a8e -- drinkpulse/Services/HealthKitAdapter.swift drinkpulse/Services/HealthWriting.swift drinkpulse/UITestSeed.swift` (the batch base revision from BATCH.json) prints nothing [HEAD=nothing EXPECT=nothing]; `git status --short` shows nothing pushed or staged beyond the two commits</automated>
  </verify>
  <done>The XCUITest drives the real Delete All Data flow and sees an empty History, no leftover alert and the version footer intact. Architecture, DEVLOG, the audit backlog and current-focus match the shipped behaviour; M1 is marked done; the full-suite run is proposed to the owner with a recommendation and was not started; both commits exist locally and nothing was pushed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| App process to HealthKit | The app asks the system Health store to delete samples it wrote earlier; permission is granted or revoked by the user outside the app. |
| App process to its own SwiftData store and app container | Destructive local writes (delete, save) and removal of the RecoveredStores folder. |
| User tap to destructive action | A confirmed "Delete All Data" is irreversible; the confirmation alert is the only gate. |
| Logging to the unified log | Anything written is readable in sysdiagnose; it must carry no health data. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-fjy-01 | Tampering (loss of recoverable data) | DeleteAllData ordering, StoreBootstrap.clearRecoveredStores | high | mitigate | The old code cleared recovery snapshots first and unconditionally. The helper clears them only after `save()` returned inside the same do/catch; a failed fetch, delete or save returns storeFailed, rolls back and leaves the folder alone. Pinned by the save-failure, Health-and-save-failure and flush-failure tests (recovery root still exists). |
| T-fjy-02 | Repudiation (silent failure) | delete and save error handling | high | mitigate | Replace the optional-try deletes with do/catch plus an explicit save; surface a failure through the error alert and the storeFailed outcome; grep gates keep the optional-try form out of the new files. |
| T-fjy-03 | Information disclosure (health data survives "Delete all data") | HealthService.removeAllSamples | medium | mitigate | Remove the app's Health samples for every event first; on denied permission or per-sample errors continue but show the warning telling the user to delete the rest in the Health app (owner decision 2026-12-05). Residual gap, accepted and documented: a denied user whose events lost their cached link cannot be detected. |
| T-fjy-04 | Information disclosure (logs) | new Logger calls in DeleteAllData and HealthService | high | mitigate | Log counts and error type names only; no uuids, dates, volumes, notes, prices or model objects; user-data interpolations stay private by default. Verified by grep and by review in the privacy step of Task 3. |
| T-fjy-05 | Elevation of privilege (unexpected permission prompt) | removal path triggering requestAuthorization | medium | mitigate | `removeAllSamples` never calls `requestAuthorization`; notDetermined and unavailable are silent no-ops. Pinned by the `authRequestCount` test. |
| T-fjy-06 | Denial of service (inconsistent state) | double tap or autosave during the async run | medium | mitigate | The button is disabled while `isDeleting`; no await between the first delete and the save, so autosave cannot commit a partial delete; pre-existing unsaved changes are flushed first so a rollback reverts only this operation. |
| T-fjy-07 | Tampering (event logged during the Health await) | window between the Health step and the delete | low | accept | A drink logged in the few seconds the Health removal takes is deleted with everything else (its Health sample, if the write hook finishes later, could remain). Delete All Data is an explicit wipe and the button is disabled while it runs. |
| T-fjy-SC | Tampering | npm/pip/cargo installs | high | mitigate | No package-manager install, no new dependency, no third-party SDK (AGENTS.md privacy rules); the plan touches no package manifest. Package legitimacy gate: not applicable. |
</threat_model>

<verification>
Overall checks after Task 3:
1. Xcode MCP BuildProject on the iPhone 18 Pro simulator destination: zero warnings in GetBuildLog.
2. Scoped Xcode MCP test run (unit classes from Tasks 1-2, StoreBootstrapTests, and exactly one UI class, DeleteAllDataUITests) passes, verified in the xcresult (device name, test names, zero failures).
3. Order and failure semantics are pinned by tests: Health before save, save before clearing, rollback and kept snapshots on failure, warning on Health failure, no prompt, retry works.
4. Gates with baselines: optional-try count in DataSection 4 to 2 and 0 in the new files; clearRecoveredStores in DataSection 1 to 0 and exactly 1 call in DeleteAllData; catalog delete keys 2 to 6 with valid JSON; no Swift file over 300 lines.
5. `HealthKitAdapter`, `HealthWriting`, `UITestSeed` and every SwiftData model are unchanged (no schema change, CloudKit and HealthKit forward-compat untouched).
6. Living docs match the code; M1 is marked done; STATE.md untouched; nothing pushed; RunAllTests never started and the full-suite run is proposed to the owner.
</verification>

<success_criteria>
- "Delete All Data" removes Health samples first, deletes and saves inside one do/catch, and clears RecoveredStores only after the save succeeded.
- A store failure is shown to the user and changes nothing; a Health failure is shown as a warning and does not block the deletion.
- Unit tests meet the Services (85 percent) and view-model-level (90 percent) targets or the SUMMARY maps every branch to its test; one XCUITest proves the real flow.
- Zero build warnings, no file over 300 lines, scoped tests green on the iPhone 18 Pro simulator, two local commits, no push.
</success_criteria>

<output>
Create `.planning/quick/261205-fjy-m1-audit-backlog-planning-audit-backlog-2026-11-30-md-priori/261205-fjy-SUMMARY.md` when done
</output>
