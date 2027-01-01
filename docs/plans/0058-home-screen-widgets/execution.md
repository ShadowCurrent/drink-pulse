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
