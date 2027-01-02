---
last_mapped_commit: a0527f75b958c60e50f06b7512ea32a703991bc7
last_mapped_at: 2026-12-25
---
# Codebase Concerns

**Analysis Date:** 2026-12-25

Method: static reading of commit `a0527f75` on `gsd/v1.5-reliability-hardening`. No build, test run or device check was made. Paths are relative to the repository root.

- **[Confirmed]**: the described code is there and was read. The effect follows from the code, but was not reproduced at runtime.
- **[Suspected]**: the effect depends on framework behaviour or timing that was not checked.
- **[Recorded]**: taken from project documents, not checked again here.

Choices settled in `AGENTS.md`, `docs/domain.md` or an accepted ADR are not listed as defects (density by display unit, unconditional profile import, restore without last-writer-wins, UIKit exceptions, no automatic trimming of recovery copies, a time typed by hand for another zone).

**Suggested order:** mixed currencies in spend; Health and app divergence (Phase 16); import error handling and Health after import; explicit saves in Add and Edit Drink; release blockers.

## Tech Debt

**Import hides fetch failures and does not save [Confirmed]:**
- Issue: A failed fetch of the stored drinks or templates counts as an empty store (`try?` with `?? []`, no comment). Neither importer calls `save()`, so success is reported before the data is on disk, and nothing is rolled back.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift:33`, `:143`, `:93`; `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift:23`, `:45`; `drinkpulse/Features/Settings/Components/DataSection.swift:178`, `:199`
- Impact: After a failed fetch, a second import can add every drink again. JSON drinks with a `uuid` are cleaned up by the launch sweep, but CSV drinks and old records without a `uuid` stay doubled. A later save failure is never shown.
- Fix approach: Throw on a failed fetch, save once, roll back and report on failure. Follow `drinkpulse/Domain/DataTransfer/RestoreMerge.swift:33-62`, which already works this way. Test both failure branches.

**Imported drinks do not reach Apple Health [Confirmed]:**
- Issue: The importers insert and overwrite drinks without a Health call. A backfill is offered only when the Health switch is turned on, and after a restore of recovered data.
- Files: `drinkpulse/Features/Settings/Components/DataSection.swift:169-200`, `drinkpulse/Domain/DataTransfer/DataImporter.swift:50-59`, `drinkpulse/Features/Settings/Components/HealthSection.swift:73-88`
- Impact: With the switch on, Health misses new imported drinks and keeps the old amount of updated ones.
- Fix approach: Return the added and changed drinks from the importers. Reuse the question that the restore asks (`drinkpulse/Features/Recovery/RecoveredDataModel+Health.swift`). A changed drink needs `HealthService.update`, because `backfill` keeps an existing sample as it is (`drinkpulse/Services/HealthService.swift:118-121`).

**Health link saves are fire-and-forget [Confirmed, planned as Phase 16, HLTH-01]:**
- Issue: `try? context.save()` without a comment or a log.
- Files: `drinkpulse/Services/HealthWriteHooks.swift:15`, `:24`
- Impact: A lost `healthKitUUID` is low risk, because the sample is found again by its event UUID. The same save is also the only explicit save after Add and Edit Drink, so a failure to store the drink itself is silent too.
- Fix approach: Catch and log the error type.

**Add Drink and Edit Drink rely on autosave [Confirmed]:**
- Issue: `save()` inserts or changes the drink and closes the screen without `modelContext.save()`. Only the Health hook saves, and only with the Health switch on. Log Again and Delete do save explicitly. With the switch Save as Template (plan 0057) Add Drink does save, the drink and the template at once, and an alert says when the template may be missing.
- Files: `drinkpulse/Features/AddDrink/DrinkDetailInputView+Logic.swift:46-65`, `drinkpulse/Features/AddDrink/DrinkFormSave.swift`, `drinkpulse/Features/History/EditEventView+Actions.swift:9-14`, compare `drinkpulse/Features/History/EventActions.swift:24-28`
- Impact: The user is not told when a drink could not be saved. The alert of the switch speaks of the template only. **[Suspected]** A process killed right after logging could lose the drink; the autosave timing was not measured.
- Fix approach: Save explicitly in both places and handle the error in one shared way.

**Save errors of Log Again and Delete are only logged [Confirmed]:**
- Issue: After a failed save the flow continues: Log Again still writes to Health and plays the success feedback. Delete queues the removal of the Health sample before the save and does not roll back.
- Files: `drinkpulse/Features/History/EventActions.swift:24-31`, `:41-49`
- Impact: The user believes the action worked. After a failed delete the drink can come back while its Health sample is gone.
- Fix approach: Save first, then touch Health and give feedback. On failure roll back and show an alert.

**A failed file selection is ignored [Confirmed]:**
- Issue: Both import handlers return silently on `.failure` from the file importer. The per-row reasons in `ImportResult.errors` are never shown; the alert gives only a count.
- Files: `drinkpulse/Features/Settings/Components/DataSection.swift:170`, `:185`; `drinkpulse/Domain/DataTransfer/ImportResult.swift`, `ImportResult+Message.swift` in the same folder
- Impact: The user cannot tell which rows failed or why.
- Fix approach: Show the import error for `.failure`. Show the reasons, or remove the unused field.

**Number formatting ignores the locale [Confirmed, todo pending]:**
- Issue: `String(format:)` appears 61 times in 23 production files. Some uses fill localized templates and are fine. The root for amounts is `AlcoholUnit.formattedValue`.
- Files: `drinkpulse/Domain/AlcoholUnit.swift:46-48`, `.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md`
- Impact: Polish and German users see "2.5" instead of "2,5".
- Fix approach: Format styles with a locale. This touches the calculation module, so propose it to the owner first.

**UI-test hooks inside production code [Confirmed]:**
- Issue: `UITestSeed` is used by the app entry, shell, Settings, Add Drink, motion helpers and three services. Release builds use a stub that must keep the same API.
- Files: `drinkpulse/UITestSeed.swift:269-291` (stub), `drinkpulse/Features/Shell/RootShellView.swift:67-104`, `:263-279`, `drinkpulse/Services/HealthService.swift:26-28`
- Impact: Every new hook used in production code needs a Release counterpart. The argument parsing is repeated for each flag.
- Fix approach: Put new hooks in `drinkpulse/UITestSeed+<Area>.swift`, and extract one helper that reads an argument.

**Files close to the 300-line limit [Confirmed]:**
- Files: `drinkpulse/UITestSeed.swift` (292), `drinkpulse/Features/Shell/RootShellView.swift` (291), `drinkpulse/Features/AddDrink/AddDrinkDraft.swift` (292); in `drinkpulseTests/`: `Domain/DataTransfer/RestoreMergeTests.swift` (299), `Domain/Persistence/RecordDeduplicatorTests.swift` (298), `Domain/DataTransfer/TemplateTransferTests.swift` (297), `Domain/Persistence/Shared/StoreLockTests.swift` (296), `Domain/Persistence/MigrationV6ToV7Tests.swift` (294), `Features/AddDrink/AddDrinkDraftTemplateTests.swift` (290)
- Impact: No file breaks the limit, but the next change to one of these probably will.
- Fix approach: Split before adding code. `RootShellView` can move its notification and UI-test parts into extensions.

**Documentation drift [Confirmed]:**
- `AGENTS.md`, section "SwiftData schema changes", names a `dietaryAlcohol` write. That type does not exist (ADR-0011); the code writes `numberOfAlcoholicBeverages` (`drinkpulse/Services/HealthKitAdapter.swift:6`).
- `.claude/context/open-questions.md` still lists two test files over 300 lines and the start of the finished native UI port.

## Known Bugs

**Insights adds prices in different currencies [Confirmed, todo pending, severity major]:**
- Symptoms: 10 EUR and 20 PLN show as 30 in the profile currency. Spend per day has the same error.
- Files: `drinkpulse/Features/Insights/InsightsViewModel.swift:69` (drops the currency), `drinkpulse/Features/Insights/InsightsViewModel+HealthMetrics.swift:38-49`, `drinkpulse/Features/Insights/InsightsViewModel+Formatting.swift:31-37`
- Trigger: Log two priced drinks with different currencies in one period.
- Workaround: Use one currency.
- Fix approach: The owner picks one of the options in `.claude/context/open-questions.md`, "Multi-currency spend aggregation".

**A price that cannot be read is dropped without a word [Confirmed]:**
- Symptoms: "1.234,50" becomes "1.234.50", which is not a number, so the drink is saved without a price.
- Files: `drinkpulse/Features/AddDrink/DrinkPrice.swift:7-13`, `drinkpulse/Features/AddDrink/DrinkFormValues.swift:24`
- Trigger: Type or paste a price with a grouping separator.
- Fix approach: Parse with the locale, or mark the field as invalid before saving. Rest of WR-04 in `.planning/todos/pending/2026-11-13-triage-deferred-phase-09-review-findings.md`.

**A second tap on Save in Add Drink has a guard but no test [Confirmed]:**
- Symptoms: None known. Two identical drinks were suspected and never reproduced; since plan 0057 `isSaved` stops a second save.
- Files: `drinkpulse/Features/AddDrink/DrinkDetailInputView+Logic.swift:46-65`
- Trigger: A fast double tap while the sheet closes.
- Fix approach: A UI test with a double tap (IN-02 in the same todo).

**Screen flash after closing Add Drink [Recorded, planned as Phase 18]:**
- Symptoms: The owner sees the screen flicker for about one second on an iPhone 15 Pro Max after closing Add Drink and changing the tab. The cause is unknown.
- Files: `drinkpulse/Features/Shell/RootShellView.swift`, `.planning/todos/pending/2026-09-18-diagnose-dashboard-flash-after-sheet-dismissal.md`

**An accessibility audit is red [Recorded, 2026-12-23]:**
- Symptoms: `NoProfileUITests.test_noProfile_accessibilityAudit_ax5` failed on the contrast of "Calories" and "Drinks". The colours changed on 2026-12-24; no later run is recorded.
- Files: `drinkpulseUITests/Features/ProfileSetup/NoProfileUITests.swift:159`, `.planning/phases/15-store-recovery-restore-and-surfacing/deferred-items.md`
- Fix approach: Run it again before Phase 15 closes.

## Release Blockers

**Placeholder support address [Confirmed]:** `support@example.invalid` in `drinkpulse/Features/Shell/SupportLinks.swift:11-13`. "Email the Developer" on the blocking screen cannot deliver.

**App Store ID not set [Confirmed]:** `appStoreID: nil` in `drinkpulse/Features/Shell/SupportLinks.swift:13`. "Check for update" stays hidden, also for a store written by a newer build.

**The checks of plan 0059 on the iPhone are open [Recorded]:** protection classes, a suspended app with the open store, and the store in an iPhone backup. Saving on a locked iPhone, which ADR-0025 also requires, is part of "Check on Locked iPhone" (Debug builds) and has not run on an iPhone yet. If one fails, the owner decides about the retreat in ADR-0025. The list is in `docs/plans/0059-store-in-app-group/plan.md`.

**Free space in the startup diagnostics [Confirmed]:** the text that the user can send (`drinkpulse/Domain/Persistence/StartupDiagnostics+Text.swift`) holds values that come from the free space: `free-space` and `space-vs-bound`, and also `variant: low-space`, `diagnosis: low-space` and `marker: out-of-space`, which can come from `StoragePreflight` and `StoreRollback.marker`. The manifest declares `7D9E.1` for them, and Apple wants the information shown prominently in the report. The app never shows the text. The low-space screen offers only Try Again and Share Diagnostic Details, so there it depends on the share sheet and the chosen app; only the screens with Email the Developer show it in the mail draft (`StartupErrorScreenModel.actionOrder`). Removing the two space lines is not enough, because the other three values stay. Recommended: show the full text in the app before Share or Email. Open decision of the owner before the App Store release.

**iPad is enabled but not designed [Confirmed]:** `TARGETED_DEVICE_FAMILY = "1,2"` in `drinkpulse.xcodeproj/project.pbxproj:467`, `:498`; several windows and all iPad orientations in `drinkpulse/Info.plist:31-32`, `:47-53`. `AGENTS.md` puts iPad later, and ADR-0014 did not examine it. Ask the owner whether the first release is iPhone only.

## Security Considerations

**Health data outside the store:**
- Risk: JSON backups and "Save a Copy to Files" hold the full history in clear text, wherever the user saves them.
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift`, `drinkpulse/Domain/Persistence/StoreCopyExport.swift`
- Current mitigation: A notice in Settings. Store copies take over the file protection of their source (`StoreCopyExport.swift:30`), and leftover copies are swept at launch (`drinkpulse/Features/Recovery/RecoveredDataModel.swift:97`).
- Recommendations: Backup files of older builds in the temporary folder are removed only by Delete Data (`BackupExport+TemporaryFiles.swift:13`), and one was found on the owner's iPhone on 2026-12-19. Add them to the launch sweep.

**An unused export path can still write the history to a temporary file [Confirmed]:**
- Risk: `writeTempFile()` leaves a file behind that nothing removes. According to `.claude/context/open-questions.md` no screen uses this path.
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift:50-55`, `:65-69`
- Recommendations: Remove the `Transferable` path, or return data instead of a file.

**Import files have no size limit [Confirmed]:**
- Risk: The whole file is read and decoded on the main actor. A very large file can freeze or end the app. Values are validated (`drinkpulse/Domain/DataTransfer/ImportValidation.swift`).
- Files: `drinkpulse/Features/Settings/Components/DataSection.swift:173`, `:188`
- Recommendations: Check the size before reading.

**Personal files in the working folder [Confirmed]:**
- Risk: `drinkcontrol.csv` and two `drinkpulse-backup-*.json` files lie in the repository root. They are ignored by git and not tracked. The owner decided to keep them (audit S10).
- Recommendations: `.gitignore` has no pattern for saved store files (`*.store`, `*.store-wal`, `*.store-shm`). Add one, because "Save a Copy to Files" creates them.

**Checks without a finding:** no `URLSession` or Network import, no third-party SDK, no `print` in production code. The sampled `Logger` calls mark only counts, durations, types and error categories as public.

## Performance Bottlenecks

None of these is measured on a device.

**Today and Insights load the whole history [Confirmed]:**
- Problem: Both screens query all drinks. Today filters all of them again for each value and builds `gramsByDay` several times per update (streak, streak text, month, week chart).
- Files: `drinkpulse/Features/Dashboard/DashboardView.swift:11-12`, `drinkpulse/Features/Dashboard/DashboardViewModel.swift:64-87`, `:129-188`; `drinkpulse/Features/Insights/InsightsView.swift:15-16`
- Cause: Computed properties without a cache. The day of each drink is derived with its own time zone.
- Improvement path: Compute once per change of the data, as `InsightsViewModel.rebuildGramsByDay()` does (`InsightsViewModel.swift:61-77`). Phase 17 adds an index on `consumptionDate`.

**Full fetch per logged drink and per launch [Confirmed]:**
- Problem: `ensureUniqueIdentity` loads all drinks to check one `uuid`. The launch sweep loads all drinks, templates and profiles on the main actor.
- Files: `drinkpulse/Domain/Persistence/RecordDeduplicator.swift:25-35`, `:75-80`; `drinkpulse/Features/Shell/ShellStartup.swift:15-23`
- Improvement path: Fetch by `uuid` with a predicate. The sweep already logs its duration; read it on the iPhone first.

**Import compares each row with every stored drink [Confirmed]:**
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift:61-66`, `:102-112`; `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift:29-38`
- Cause: A linear search per row, for CSV files and for old JSON records without a `uuid`.
- Improvement path: Group the stored drinks by second once.

**Name search runs in memory on every keystroke [Confirmed]:**
- Problem: Add Drink fetches all named drinks and matches them in memory. Edit Drink loads every named drink for its suggestions.
- Files: `drinkpulse/Features/AddDrink/Components/AddDrinkSearchResults.swift:21-25`, `:28-34`; `drinkpulse/Features/History/HistorySearchResultsQueryView.swift:36-62`; `drinkpulse/Features/History/Components/CustomNameSuggestionSection.swift:12`
- Improvement path: Measure on an iPhone with a large history. If it stutters, cache the folded names.

**Chart data is recomputed while scrubbing [Confirmed]:**
- Problem: `seriesData` is built again for each lookup. For Year and All Time it walks every day of the range.
- Files: `drinkpulse/Features/Insights/Components/InsightsHeroCard.swift:17-22`, `:43`; `drinkpulse/Features/Insights/InsightsViewModel+Charts.swift:7-26`
- Improvement path: Cache the series per period and data revision.

## Fragile Areas

**Live schema version:**
- Files: `drinkpulse/Domain/Persistence/Schemas/SchemaV7.swift`, `drinkpulse/Domain/ConsumptionEvent.swift`, `drinkpulse/Domain/UserProfile.swift`, `drinkpulse/Domain/DrinkTemplate.swift`, `drinkpulse/Domain/Persistence/MigrationPlan.swift`
- Why fragile: `SchemaV7` points at the live classes. Any edit of a stored property changes a committed version, and a store written with it then no longer opens. The owner's iPhone has V7 since 2026-12-31. The widget opens only the schema in `StoreSchemaName.current`.
- Safe modification: Freeze V7 as a snapshot, make the live classes `SchemaV8`, add a stage, change `StoreSchemaName.current`. Keep the last stage lightweight, or read ADR-0021 first.
- Also: the frozen snapshots use the live enums (for example `BiologicalSex` and `GuidelineChoice` in `Schemas/SchemaV1.swift:20-22`). **[Suspected]** Renaming a raw value would make stored rows of every version unreadable. Never rename one.
- Test coverage: Golden hashes and migration tests in `drinkpulseTests/Domain/Persistence/`. The digest of V6 was not compared with the store on the iPhone.

**Backup before a migration can be outdated in two rare cases** (found in the review of plan 0057, 2026-12-30):
- Files: `drinkpulse/Domain/Persistence/PreMigrationBackup.swift`, `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`
- Case 1: a backup is reused when schema and digest match, without comparing the content. A new build fails, the old one is installed again and drinks are logged, then a new build fails after changing the store: the rollback restores the first backup.
- Case 2: a leftover journal skips the new backup.
- Effect: the newer drinks are missing in the app but stay in the `RecoveredStores` folder.
- Until fixed: export before an old build is installed again after a failed update. Possible fix: reuse a backup only when it is identical to the store.

**A body weight or weekly goal that is not finite makes the normal backup fail** (found in plan 0057, older than it):
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift` (first initializer), `drinkpulse/Domain/DataTransfer/ProfileRecord.swift`
- Only the export of a recovered copy replaces such values. No known way to store one today: the forms and the import keep them out.

**Duplicate templates and their drinks:**
- Files: `drinkpulse/Domain/Persistence/RecordDeduplicator.swift`
- Why fragile: a duplicate template is deleted without moving its drinks to the one that stays, so they lose the link. Nothing visible depends on the link. Settle it before sync is enabled.

**A drink without a stored time zone changes its day with the phone [Confirmed]:**
- Files: `drinkpulse/Domain/ConsumptionEvent+Day.swift`, `drinkpulse/Features/History/HistoryViewModel.swift`, `drinkpulse/Features/History/Components/HistoryRowActions.swift`
- Why fragile: Such a drink follows the zone of the phone, so a zone change can move it to another day. Its row then belongs to another section, and a template form opened from the row closes without a question. Typed text is lost. Reproduced in the History list with the dataset `nozone`; the search results were not tried. `DaySection.calendarDay` fixes all other cases.
- Safe modification: Keep `calendarDay` as the identity of a section.
- Test coverage: `drinkpulseTests/Features/History/HistoryOwnDayTests.swift` and `drinkpulseUITests/Features/History/SaveAsTemplateUITests.swift`, both only for drinks with a stored zone.

**Default time zone of a drink:**
- Files: `drinkpulse/Domain/ConsumptionEvent.swift:32-34`
- Why fragile: The property default is `"Europe/Berlin"` and exists only for the migration (ADR-0022). That SwiftData fills existing rows with it is measured, not documented by Apple.
- Safe modification: Always create drinks through `init`, which sets the zone. Do not change the default.
- Test coverage: `drinkpulseTests/Domain/Persistence/MigrationV5ToV6Tests.swift`.

**Order of Apple Health operations:**
- Files: `drinkpulse/Services/HealthService.swift:47-63`, `:114-153`, `:230-243`
- Why fragile: Operations on one drink run one after another, but `event.isRemoved` is checked only before the wait. `performWrite` reads and changes the drink after further waits. **[Suspected]** A drink deleted in between could be read after its removal, which SwiftData can answer with a trap (`drinkpulse/Domain/PersistentModel+Removed.swift:4-8`).
- Safe modification: Capture the values before the first `await` and check `isRemoved` again after each one. Phase 16 (HLTH-02) plans tests for each order.

**Health samples while the switch is off [Confirmed]:**
- Files: `drinkpulse/Services/HealthWriteHooks.swift:20-36`, `drinkpulse/Features/History/EventActions.swift:34`
- Why fragile: `update` and `remove` do nothing with the switch off, so a sample written earlier stays with its old value. The comment on `EventActions.delete` says the sample is always removed. Plan 0036 records the behaviour; ADR-0011 does not decide it. Delete Data ignores the switch.
- Safe modification: Ask the owner, then correct either the code or the comment. HLTH-03 (remove all samples on request) would reduce the effect.

**Store open, backup and rollback:**
- Files: `drinkpulse/Domain/Persistence/StoreOpenCoordinator*.swift`, `StoreRollback.swift`, `PreMigrationBackup.swift`, `StoreProbe.swift`, `StoreBootstrap.swift` (same folder)
- Why fragile: It moves and copies the user's only data, and it depends on error shapes measured on the iOS 27.2 simulator. The probe results without the `-wal` and `-shm` files are not verified on a device.
- Safe modification: Follow ADR-0017, ADR-0021 and ADR-0025, hold the `StoreLock`, and inject `StoreFileOps` in tests. Measure the error shapes again on each new iOS.

**The move into the App Group: accepted limits** (plan 0059, details in its `execution.md`):
- Files: `drinkpulse/Domain/Persistence/Move/`, `drinkpulse/Features/Settings/DeleteAllData.swift`
- A kill while a changed old store becomes a recovered copy, between the main file and the `-wal`, followed by a start of an older build: drinks that were only in that `-wal` are lost. Both have to happen within milliseconds and with an old build.
- Restoring an iPhone backup can change file times. The old store then becomes a recovered copy without need.
- A kill between a migration at the new place and the saved result of the comparison keeps the old store until Delete Data.
- A process that ends between the save of Delete Data and the next statement leaves the old store without the intent to remove it. Writing the intent before the save would cost the old store when the save fails.
- While the old store exists, a drink that the user deletes is still in it, for at least 3 days.
- An older build opens the old place: it shows the history of the day of the move, or an empty app after the removal. Going back is not supported.
- The move and a failing migration need up to 5.39 times the store size; the limit is 5.5. A change that adds a copy has to measure again.
- Delete Data has no background task of its own. When the app leaves the screen during a delete, only the task for the background covers it, until 2 s after the app is in the background.
- Apple does not document when SwiftData saves by itself around the background, so these 2 s (`SceneBackgroundTask` in `drinkpulse/Services/BackgroundTaskService.swift`) are an assumption.
- Not proven: the protection classes, because the Simulator reports none.

**The widget that reads the store: accepted limits** (plan 0059):
- Files: `drinkpulse/Domain/Widget/DrinksByDayReader.swift`, `DrinksByDayLoader.swift` (same folder), `DrinkPulseWidgets/DrinksByDayIntent.swift`
- A single fetch that hangs is not interrupted by the limit of 10 s.
- The tests of a read beside a writing app use threads in one process, not two processes.
- The mapping of the intent to `DrinksByDayChoice` has no unit test, because App Intents stay out of the app. Read it again after every change; the raw values must never change.
- The extension used 18 to 21 MB in the simulator with few drinks. The real limit and a long history are not measured.

**Alerts of import and export can close unseen [Suspected]:**
- Files: `drinkpulse/Features/Settings/Components/DataSection.swift`
- Why fragile: They are on rows of the form. When rows above change, the row can leave the screen for a moment, and its alert closes with it. Delete Data had the same fault, and there the app stayed covered; fixed in `5bd04a24`. Here nothing gets stuck, but the user can miss a result or an error.
- Safe modification: Move the alerts to the form, as `DeleteAllDataFlow` does.

**UIKit bridges:**
- Files: `drinkpulse/Features/Shell/UIKitTabShell.swift`, `TabBarVisibility.swift`, `TabReselect.swift` (same folder), `drinkpulse/Features/History/Header/`, `drinkpulse/Features/History/Components/DecoratedCalendar.swift`
- Why fragile: They depend on the view controller hierarchy and on transitions. `TabReselect.pushedNavigationController` returns the last match of a breadth-first walk, not the innermost one as its comment says (`TabReselect.swift:28-44`). This is harmless while each tab has one navigation controller.
- Safe modification: Check again on each new iOS release (ADR-0014 to ADR-0016). Do not extend UIKit without approval.

**Some views use `Calendar.current` instead of the injected calendar [Confirmed]:**
- Files: `drinkpulse/Features/Insights/Components/InsightsHeroCard.swift:20`, `drinkpulse/Features/Insights/Components/AlcoholAreaChart.swift:53`, `drinkpulse/Features/Shell/RootShellView.swift:183-184`
- Why fragile: The rest of these screens uses `vm.cal` or `\.dateSource`, so a test with another zone can select the wrong point. With the real clock both calendars agree.
- Safe modification: Use the calendar of the view model.

**Failed fetches look like empty data:**
- Files: `drinkpulse/Domain/Persistence/PersistenceFetch.swift:15-27`, `drinkpulse/Domain/DataTransfer/DataImporter.swift:171-179`, `drinkpulse/Features/Settings/Components/HealthSection.swift:106`
- Why fragile: `PersistenceFetch.all` logs the error and returns an empty list. In the profile import that inserts a second profile, and the next sweep keeps the one with the newest `modifiedDate`, which may be the old one.
- Safe modification: Use it only where empty is a safe answer. Throw everywhere else.

## Scaling Limits

**Length of the history:**
- Current capacity: Not measured. The rehearsal with real data had 218 drinks.
- Limit: Today, Insights, search, logging and launch grow with the number of drinks. A CSV import grows with rows times stored drinks.
- Scaling path: Index (Phase 17), date-bounded queries, one computation per change.

**Copies on disk:**
- Current capacity: At most 4.5 times the store size during a migration and 3 times afterwards (`.planning/ROADMAP.md`, Phase 14); 5.5 and 4 times while the old store of the move exists (ADR-0025).
- Limit: Copies that the user has not handled are kept without a time limit, on purpose (`drinkpulse/Domain/Persistence/RecoveryRetention.swift:27-36`).
- Scaling path: None needed now. Include the backups of Phase 15.1 in the limit.

## Dependencies at Risk

**Third-party packages:** Not detected.

**iOS 27 and Xcode behaviour:**
- Risk: Workarounds for the toolbar defect in the History header, for `dismissalConfirmationDialog` (no effect on a sheet swipe in the iOS 27.3 simulator) and for a wheel picker crash on a type change (`drinkpulse/Features/History/EditEventView.swift:145-148`). FB25692723 keeps UI tests on XCTest.
- Impact: Each new iOS or Xcode can break a workaround or make it unnecessary.
- Migration plan: Go through this list on every new release.

## Missing Critical Features

**Automatic local backups (Phase 15.1, REC-17):**
- Problem: A backup exists only when the user exports one, or before a migration.
- Blocks: Recovery from a damaged store when no export exists.

**Removing all Health samples on request (Phase 16, HLTH-03):**
- Problem: Only Delete Data removes the samples, and only those of drinks that still exist.
- Blocks: Cleaning up samples left behind by the cases above.

**Continuous integration:**
- Problem: No `.github/` folder or other CI configuration was found. Warnings, tests, coverage and the file limit are checked by hand.
- Blocks: Automatic enforcement of the rules in `AGENTS.md`.

**Before CloudKit sync (not a defect while sync is off):**
- Two devices could resolve an equal `modifiedDate` differently (`drinkpulse/Domain/Persistence/RecordDeduplicator.swift:38-44`), and could give rows of an interrupted migration different new `uuid`s (`:59-72`). Both need an owner decision first.

## Test Coverage Gaps

**Apple Health after import, with the switch off, and in mixed order:**
- What's not tested: `drinkpulseTests/Services/HealthWriteHooksTests.swift` covers `write` and `update` with the switch off, but not `remove`. No test was found for Health after an import.
- Files: `drinkpulse/Services/HealthWriteHooks.swift`, `drinkpulse/Features/Settings/Components/DataSection.swift`
- Risk: Health and the app show different amounts.
- Priority: High

**Failure paths of import and of saving a drink:**
- What's not tested: A failed fetch or save in the importers, Add Drink, Edit Drink and `EventActions`. These places have no injection point for a failure, unlike `RestoreMerge` and `DeleteAllData`. The exception is Add Drink with the switch Save as Template (`DrinkFormSave.insert(_:in:addTemplate:save:)`, and `-dp_uitest_template_save_failure` for the UI test).
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift`, `drinkpulse/Features/History/EventActions.swift`
- Risk: Silent loss or doubled drinks.
- Priority: High

**UI tests not run after the time zone change [Recorded]:**
- What's not tested: `docs/DEVLOG.md` (2026-12-25 11:59) names InsightsStreak, InsightsTrend, YourDrinks, Dashboard, DashboardAlcoholFree, TodayLimitTolerance, UnusableStoredAmount, AddDrinkFlow, Export, CSVImport, RecoveredData and PolishLocale. Export has passed since. The last recorded green full suite is from 2026-12-11.
- Files: `drinkpulseUITests/Features/`
- Risk: A regression from Phase 14, Phase 15 or plan 0055 stays unnoticed.
- Priority: High; recommend the full suite before Phase 15 closes. The owner decides.

**Accessibility exemptions that are not accepted:**
- What's not tested: Findings without an element, `dynamicType` on the recovered-data screens and accent contrast are recorded as expected failures or exemptions. The owner accepted none of those from Phase 15. The accent changed on 2026-12-24, so the ratios need a new measurement. `SecondaryText` and `DeniedText` in `drinkpulse/Assets.xcassets/` have no Increase Contrast variant.
- Files: `drinkpulseUITests/Features/Recovery/RecoveredDataUITests+Audit.swift:73-110`, `drinkpulseUITests/Features/Recovery/RecoveredCardUITests+Audit.swift:84`, `drinkpulseUITests/Features/Shell/AccessibilityAuditUITests.swift:54-55` (skipped unless `DP_RUN_A11Y_AUDIT=1`)
- Risk: Real contrast or text size problems stay hidden behind an exemption.
- Priority: Medium

**Coverage of `Domain/`:**
- What's not tested: The last full measurement on record is 90.06 % against a target of 100 % (2026-11-15). It was not measured again here.
- Files: `drinkpulse/Domain/`
- Risk: Untested branches in calculations or persistence.
- Priority: Medium

**Behaviour that needs a device:**
- What's not tested: VoiceOver escape gesture in the drink forms, VoiceOver during the tab bar reveal, chart audio graphs, a natural weekly notification, probes on a locked or damaged store. The list is in `.claude/context/open-questions.md`.
- Files: `drinkpulse/Features/History/UnsavedEditGuard.swift`, `drinkpulse/Features/Shell/TabBarVisibility.swift:96-109`, `drinkpulse/Domain/Persistence/StoreProbe.swift`
- Risk: Problems only the owner or a user would find.
- Priority: Medium

---

*Concerns audit: 2026-12-25*
