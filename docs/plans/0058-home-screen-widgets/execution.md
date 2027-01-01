# 0058 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2027-01-01 — Start: plan frozen, rulings before the first task

### Done
- The owner approved the plan. Branch `plan-0058-home-screen-widgets` from `widgets-prototype` (`eb3d70d0`).
- Agents as in the plan: Opus, effort high, one implementer at a time in the main checkout, a fresh reviewer after each task.

### Rulings of the main session, from checking the plan against the code
1. **Membership of the widget target.** Task 3 adds `WidgetSummary.swift` and `WidgetSummaryFile.swift` to the exception set; Tasks 5 and 6 add their own new shared
   files there, although their file lists do not name `project.pbxproj`.
2. **Amounts that are not finite.** `JSONEncoder` throws for infinity and NaN, and one such number would block every later write. The builder gives only finite values:
   a fraction or height that is not finite becomes 0, as `alcoholGrams(density:)` does.
3. **Checks by hand in the simulator** that log or delete data run on a new iPhone 18 Pro simulator that is deleted afterwards, so the owner's simulator keeps its data.
4. **Existing code of the prototype** (`RootShellView.onOpenURL`, the Add Drink link) stays until Task 6 replaces it.

## 2027-01-01 — Task 1: the store stays in the app container

### Done
- `StoreBootstrap.productionConfiguration` passes `groupContainer: .none`. Commit `a305e601`; reviewed for data safety, approved without findings that need a change.

### Proof that the tests can fail (throwaway worktree, new simulator, both deleted)
- App Group entitlement and no `.none`: both tests fail. The app really created `default.store` with its WAL under `Shared/AppGroup/.../Library/Application Support`, and none
  in its own Application Support.
- Same entitlement with `.none`: both pass, and the store is in the app's Application Support, although a store still existed in the group.
- It is the only on-disk configuration without an explicit URL. In-memory and explicit-URL configurations do not change under the entitlement.

### Sources
- SwiftData `ModelConfiguration.init(_:schema:isStoredInMemoryOnly:allowsSave:groupContainer:cloudKitDatabase:)` (Xcode documentation), `GroupContainer.automatic` and `.none`
  (developer.apple.com), iOS 17.0+: `.automatic` is the default and uses "the app's primary group container as the root location for the persistent storage".

### Verification
- `StoreBootstrapTests`, `RecoveredCopyCatalogTests`, `StoreOpenCoordinatorTests`, `StoreOpenCoordinatorEndToEndTests`: 95 of 95 passed, no warnings.
- Without the entitlement the two tests pass either way; they guard from Task 3 on. Proven on the iOS 27.3 simulator, not on a device (owner hand-check 1).

## 2027-01-01 — Task 2: summary and builder

### Done
- `WidgetSummary` and `WidgetSummaryBuilder`; `DashboardViewModel.reusingDailySums`. Commits `927a2667` (view model) and `4b49f53d`; reviewed, approved.

### The 100 ms limit, and the owner's decision
- First version: 183-193 ms for 5000 drinks over 5 years (Debug, simulator), 304-320 ms after 1500 days without alcohol. The view model built the sums per day four times for each
  of the 30 days. The work stopped here, as the plan asks.
- Offered: calculate day by day with pauses (recommended), a higher limit, or a change of `DashboardViewModel`. **The owner chose the change of `DashboardViewModel`.** This lifts
  the ban of the plan for this one purpose.
- Ruling: the sums are reused only inside `reusingDailySums`, one synchronous calculation that the builder opens. A lasting cache would show old numbers on Today, because an edit
  changes a drink in place and `onChange(of: allEvents)` does not see it. So Today itself does not get faster, unlike the offer said; the owner was told.
- No formula changed. The values inside and outside of the scope are compared exactly for all 30 days. The owner checks `927a2667` by hand.
- Now: 38-40 ms; 71-77 ms after 400 days without alcohol, 159-162 ms after 1500. Fetching 5000 drinks takes about 63 ms more (Task 4).

### Deviations from plan
- Texts are "20.0 g", not "20 g" as in the plan: Today always shows one decimal, and the widget shows what Today shows. This holds for the later tasks too.
- Extra tests: first and last second of each day, values that are not finite, the scope (`DashboardDailySumsTests`).

### Sources
- Foundation `JSONEncoder.encode(_:)`: throws `EncodingError.invalidValue` for infinity and NaN by default. `Calendar.veryShortStandaloneWeekdaySymbols`, already used in `ReminderDaysRow`.
  Xcode documentation; both compile for iOS 27.0.

### Verification
- `WidgetSummaryTests`, `WidgetSummaryBuilderTests`, `DashboardViewModelTests`, `DashboardOwnDayTests`, `DashboardZoneChangeTests`, `DashboardDailySumsTests`, `LogFeedback` tests: 203 of 203
  passed, no warnings. Deliberate errors in the builder and a lasting cache made tests fail. Coverage: `WidgetSummary` 100 %, `WidgetSummaryBuilder` 97.9 %.

## 2027-01-01 — Task 3: App Group and summary file

### Done
- `WidgetSummaryFile`, the App Group in both targets, Data Protection (`NSFileProtectionComplete`) in the extension only. Commit `1bc47875`; reviewed, approved.
- Read from the built products, Debug and Release: the app has no data protection key, the extension has both.

### An existing history survives the update (Step 6, passed)
- New iPhone 18 Pro simulator, real UI: build of `4b49f53d` (no entitlement), onboarding, a beer and a wine; then the build of this task installed over it. History shows both
  drinks before and after; a copy of the store has 2 drinks and 1 profile both times, `integrity_check` ok. Simulator and worktree deleted.
- `find` after the update:

  ```
  app:   .../Data/Application/34D4C02D-.../Library/Application Support/
         default.store  default.store-shm  default.store-wal  default.store.state.json
  group: .../Shared/AppGroup/54B2BDF7-...
         .com.apple.mobile_container_manager.metadata.plist  Library  Library/Caches  Library/Preferences
  ```

### Discoveries
- The simulator does not show the protection class that `.completeFileProtection` asks for, so no test covers it, nor `.unreadable` on a locked iPhone; the tests use file
  permissions. Both belong to the owner hand-check.
- Ruling: when the backup flag cannot be set, the new file is already in place without it, and after a relaunch "unchanged" would skip the repair. Task 4 makes `write` remove
  the file in that case.

### Sources
- Xcode documentation and developer.apple.com: `containerURL(forSecurityApplicationGroupIdentifier:)` (iOS 7.0), `NSData.WritingOptions.completeFileProtection` (iOS 4.0),
  `URLResourceValues.isExcludedFromBackup` (iOS 8.0, "Set this property each time you save a file"), entitlements `com.apple.security.application-groups` and
  `com.apple.developer.default-data-protection` (WidgetKit, "Creating a widget extension", hide sensitive content).

### Verification
- `WidgetSummaryFileTests` and `StoreBootstrapTests` with `+Location`, with the entitlement: 39 of 39 passed, no warnings. Coverage of `WidgetSummaryFile`: 100 %.
- CLI used for the old build, the build for the new simulator and the Release build: Xcode MCP builds only the main checkout and has no configuration parameter.

## 2027-01-01 — Task 4: keep the file up to date

### Done
- `WidgetSummaryService`, `WidgetSummaryRefresh`, one line in `RootShellView` (297 lines). `WidgetSummaryFile.write` removes the file when the backup flag cannot be set. Commit
  `86a932a0`; reviewed, approved.

### In the real app (Step 5), new simulator, real onboarding, no launch arguments

| Action | Today / limit; 7 days / limit in the file |
|--------|-------------------------------------------|
| before and during onboarding | no file |
| onboarding done | 0.0 / 2.0 std; 0.0 / 10.0 std |
| log a beer, Home at once | 2.0 / 2.0 std; 2.0 / 10.0 std |
| edit to 3 portions, Home at once | 6.0 / 2.0 std; 6.0 / 10.0 std |
| delete the drink | 0.0 / 2.0 std; 0.0 / 10.0 std |
| log a beer, unit to grams | 19.7 / 20.0 g; 19.7 / 100.0 g |
| guideline to Germany, Home at once | 19.7 / 24.0 g; 19.7 / 120.0 g |
| Delete Data, drinks only | 0.0 / 24.0 g; 0.0 / 120.0 g |
| Delete Data, drinks and profile | no file, onboarding shown |

- The refresh at `.background` was proven on its own with a temporary build whose delay was 600 s.

### Discoveries
- While the app stays open, a new or edited drink reaches the file only with the autosave, 10 to 15 s later: those screens do not call `save()`. Going Home writes at once, and the
  widget is not visible before that.
- One `refresh` with 5000 drinks takes 90-93 ms on the main actor (Debug, simulator), 300 ms after the save. After a very long time without alcohol about 210 ms (estimate).

### Deviations from plan
- The weekly goal has no screen that changes it, so the guideline was changed instead; both limits follow through the same save.

### Open, from the review (for the whole-branch review)
- Two windows on iPad make two services: double writes and reloads. A save that ends in the background still waits 300 ms, so after Delete Data and going Home at once the old
  amounts can stay until the app is opened. No automated test covers the triggers. The `didSave` test observes only the main context.

### Sources
- Xcode documentation and developer.apple.com: `ModelContext.didSave`, `autosaveEnabled`, `FetchDescriptor.includePendingChanges` (iOS 17.0), `WidgetCenter.reloadTimelines(ofKind:)`
  (iOS 14.0; "Keeping a widget up to date": no budget is used while the app is in the foreground), `ScenePhase.background` (iOS 14.0).

### Verification
- `WidgetSummaryServiceTests`, `WidgetSummaryFileTests`, `DeleteAllDataTests`, `HealthWriteHooksTests`: 87 of 87 passed, no warnings. Coverage: service 94.5 %.

## 2027-01-01 — Task 5: the widget shows the real numbers

### Done
- `WidgetEntryPlan`, `TodayProvider`, `WidgetSummary+Sample`, views with the texts of the app; `SampleState.swift` and the four prototype keys are gone. Commit `fe3d7024`; reviewed,
  approved.
- Extra files `WeekChart.swift` and `TodayWidget+Previews.swift`. No `DesignSystem` file had to be added to the widget target.

### Decisions
- `privacySensitive()` is removed: it redacts only texts, so the ring and the bars would still show the level. With the redaction reasons `.privacy` or `.placeholder` the whole
  content is replaced by the placeholder (neutral empty tracks, no percent, no bars).

### On the Home Screen (new simulator, real onboarding)
- One wine: 1.5 of 2.0 std, 75 %; then a beer: 3.5 of 2.0 std, 175 %, 7 Days 35 %. All three sizes equal Today. Add Drink opens from each size. Dark, Clear and Tinted are readable;
  there the system draws rings and bars white, so the tone of the risk is lost and the percent and the limit line remain.
- Three small edits came after this check (redaction switch, count of days over the limit, number format of the day text) and were seen in renders only.
- Previews: six states in three sizes, Light and Dark, and the longest texts at AX5. At AX5 a cut amount was found and fixed. The preview seems to cap the text size.

### Discoveries
- Twice a build ended with "The build was cancelled by a user interaction in Xcode", each time right after an edit of `project.pbxproj`. The agent built again without asking;
  the owner was told.
- Without `specifier: "%lld"` Xcode writes the key `^[%@ day](inflect: true)` back into the catalog.

### Open, from the review (for the whole-branch review)
- When only one of the two amounts shrinks, the columns are uneven. The limit text may shrink to about 10 pt with the longest texts. Without a profile VoiceOver reads only "This week"
  for the chart (as planned). Four `Calendar` fallbacks of the sample are not covered (95.3 %).

### Sources
- Xcode documentation: WidgetKit `TimelineProvider`, `StaticConfiguration`, `TimelineProviderContext.isPreview`, `TimelineReloadPolicy` (iOS 14); "Creating a widget extension" (hide
  sensitive content, `RedactionReasons.privacy`); "Linking to specific app scenes" (`Link` in the small size); Swift Charts "Customizing axes" (iOS 16).

### Verification
- `WidgetEntryPlanTests`, `WidgetSummaryTests`: 23 of 23 passed, no warnings. VoiceOver and a locked iPhone were not checked.

## 2027-01-01 — Task 6: the Add Drink link

### Done
- `WidgetLink` in both targets, `RootShellView.openLink`, the widget uses `WidgetLink.addDrinkURL`. Commit `9306d6f1`. The scheme is not registered.
- After the review: an open form wins over the link. Commit `3f499fc7`.

### The review finding, and the owner's decision
- The plan protected only an open Add Drink sheet. The link replaced a changed template form without a question, and its input was lost. A tap on the reminder had the same older defect.
- First ruling: the request waits until the form is closed. **The owner decided otherwise: the tap is ignored while a form is open, filled or not,** and nothing opens later. It holds for the link
  and the reminder, and for Add Drink, the template form and the short profile form. Under the onboarding and Delete Data covers the request still waits.
- `RootShellView` had 300 lines; the log feedback fetch and the UI-test probe moved to their own files (now 281).

### Discoveries
- `XCUIApplication.open(_:)` delivers the unregistered scheme, but always starts the app again. So tests of the running app use the Debug-only hook `-dp_uitest_warm_link <url>`
  (`UITestSeed+WidgetLink.swift`): once, on the return from the background, it hands the URL to the handler of `onOpenURL`. The name of the plan, `-dp_uitest_open_url`, was already taken. No
  automated test proves that the system delivers the URL to a running app.
- **Older than this plan:** `explicitFolders = (Features/Templates)` of the UI test group in `project.pbxproj` (`370287de`) keeps that folder out of the target. `TemplateFormUITests` and
  `TemplatesAccessibilityAuditUITests` do not run, also not in the full suite, and nothing fails. In a copy without the entry `TemplateFormUITests` passes, 6 of 6. The entry was kept by
  the owner's decision, made without knowing this effect, so it is the owner's to change.

### Sources
- Xcode documentation: SwiftUI `onOpenURL(perform:)` (iOS 14.0), `onAppear`, `onDisappear`, `interactiveDismissDisabled(_:)` (does not affect programmatic dismissal); WidgetKit "Linking to specific
  app scenes from your widget or Live Activity"; "Defining a custom URL scheme for your app"; XCUIAutomation `XCUIApplication.open(_:)` (iOS 16.4).

### Verification
- `WidgetLinkTests`, `WidgetLinkUITests` (9), `AddDrinkRequestTests`, `OpenFormsTests`, `LogFeedbackTests`, `NotificationActionHandlerTests`, `TemplateFormViewModelTests`: all passed; before the fix
  `OnboardingFlowUITests` 7 of 7. Debug and Release without warnings.
