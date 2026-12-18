---
last_mapped_commit: d8b14cf15044e792ad5292ab1e29375c0d4537d4
last_mapped_at: 2026-12-18
---
# Coding Conventions

**Analysis Date:** 2026-12-18

## Naming Patterns

**Files:**
- One primary type per file, named after the type: `drinkpulse/Domain/RiskLevel.swift`, `drinkpulse/Features/Dashboard/DashboardViewModel.swift`.
- Extensions split by concern use `Type+Concern.swift`: `drinkpulse/Domain/ConsumptionEvent+Detached.swift`, `drinkpulse/Features/History/EditEventView+Actions.swift`, `drinkpulse/Features/Insights/InsightsViewModel+Charts.swift`, `drinkpulse/Domain/GuidelineChoice+Limits.swift`.
- Per-version SwiftData snapshots: `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` … `SchemaV5.swift`. Never edit a shipped snapshot in place (AGENTS.md, Change hygiene).
- Previews: either inline `#Preview` (short) or `Type+Previews.swift`, e.g. `drinkpulse/Features/Dashboard/DashboardView+Previews.swift`. About 80 production files contain `#Preview`.
- Feature components live in `Components/` inside the feature folder: `drinkpulse/Features/Settings/Components/DataSection.swift`.
- Shared design system lives in `drinkpulse/DesignSystem/`; the `DP` prefix marks shared design primitives (`DPMotion.swift`, `DPPercent.swift`, `DPArcProgress.swift`, `DPSemanticColors.swift`).
- Split UI-test helpers use the same `+Suffix` form, e.g. `drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift`, `AccessibilityAuditOcclusion.swift`.

**Types:**
- View models: `<Feature>ViewModel`, always `@Observable @MainActor final class`, e.g. `DashboardViewModel` in `drinkpulse/Features/Dashboard/DashboardViewModel.swift`.
- Views: `<Feature>View`, `<Subject>Section`, `<Subject>Row`, `<Subject>Card`, `<Subject>Step` (onboarding).
- Services: `<Capability>Service` (`ReminderService`, `HealthService`, `WeeklySummaryService`, `ProtectedDataService`); the protocol seam is named by capability (`NotificationScheduling`, `HealthWriting`, `PasteboardService`, `StorageCapacityService`).
- Enums are `nonisolated enum` when used from non-main contexts (`drinkpulse/Domain/RiskLevel.swift`).
- Accessibility identifiers are grouped in namespace enums: `drinkpulse/Features/History/Header/HistoryAccessibilityID.swift` (`history.segment`, `history.search.bar`). Inline identifiers use dotted lowercase: `"keyboard.hide"` (`drinkpulse/DesignSystem/KeyboardDismissButton.swift`), `"empty.logADrink"` (`drinkpulse/DesignSystem/NoDrinksYetView.swift`). Reminder notification identifiers use `dp.` prefix: `ReminderService.reminderIdentifier == "dp.daily.log.reminder"`, per-weekday suffix `.1`…`.7` (`drinkpulse/Services/ReminderService.swift`).
- Storage keys are centralized in `drinkpulse/DesignSystem/AppStorageKeys.swift`; do not inline `@AppStorage` key strings.

**Functions and variables:**
- camelCase. Domain-level computed properties read as nouns: `pureAlcoholGrams`, `todayGrams`, `dailyLimitGrams`.
- Boolean-returning predicates use `is`/`has`/`should`: `isOverLimit(pct:)`, `isHealthDataAvailable`.
- Factory/derivation functions take labels describing the input: `alcoholGrams(density:)`, `fraction(consumedGrams:limitGrams:)`, `riskLevel(consumedGrams:limitGrams:)`.
- Test-facing hooks are not added to production logic; seams are injected protocols instead.

**Constants:**
- Static constants on the owning type: `RiskLevel.limitTolerance` (`drinkpulse/Domain/RiskLevel.swift`), `ReminderService.reminderIdentifier` and `ReminderService.allIdentifiers` (`nonisolated static`).
- Domain numeric constants are documented in code with their rule source (e.g. density 0.789 / 0.8 in `drinkpulse/Domain/AlcoholUnit.swift`). Do not add a new magic number without a doc comment citing the rule.

## Code Style

**Formatting:**
- No `.swiftformat` or `.swiftlint.yml` in the repository root (checked 2026-12-18). Formatting follows Xcode defaults (4-space indent, Xcode-generated spacing). Keep alignment of multi-line argument lists as in `drinkpulse/Features/Settings/SettingsView.swift` previews.
- Section dividers in long types and test files use `// MARK: - Name` (e.g. `drinkpulseTests/Domain/AlcoholCalculationTests.swift`, `drinkpulse/Features/Settings/DeleteAllData.swift`).

**Linting:**
- No SwiftLint or SwiftFormat configured. Compiler diagnostics are the gate: `xcodebuild build` must produce zero warnings (AGENTS.md, Quality gates).
- Swift 6 strict concurrency is on; warnings are fixed at source, never suppressed.
- `@unchecked Sendable` is used in test fakes (see TESTING.md) and at three sites in `drinkpulse/Services/`, listed under "Known deviations" below.

**File size:**
- Hard ceiling 300 lines per Swift file (AGENTS.md). Current largest production file is `drinkpulse/UITestSeed.swift` (293 lines), then `drinkpulse/Features/Shell/RootShellView.swift` (263). The largest test file is `drinkpulseTests/Domain/Persistence/RecordDeduplicatorTests.swift` (298 lines), close to the ceiling.
- Check command: `find drinkpulse drinkpulseTests drinkpulseUITests -name "*.swift" -not -path "*/Preview Content/*" | xargs wc -l | awk '$1 > 300 {print}'`
- Split by responsibility, not by line count (see Module Design).

## Import Organization

**Order:**
1. Apple system frameworks, as written by Xcode: `import Foundation`, `import SwiftData`, `import OSLog`, `import SwiftUI`, `import UserNotifications`.
2. Test frameworks: `import Testing` (Swift Testing, unit tests) or `import XCTest` (all UI tests and the two performance suites).
3. App module via `@testable import drinkpulse` (tests only). Production files never import their own module.

**Path Aliases:**
- None. The project uses no SwiftPM path aliases; navigate by folder.

## Error Handling

**Patterns:**
- Errors are typed: `enum ImportError: Error` (`drinkpulse/Domain/DataTransfer/ImportError.swift`), `StartupError` thrown as typed throws (`throws(StartupError)` in `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`).
- Typed-throw functions are preferred for boundary code: `func open() throws(StartupError) -> ModelContainer`.
- Errors that reach the user are surfaced via alerts or the startup error screen (`drinkpulse/Features/Shell/StartupErrorView.swift`, `drinkpulse/Features/Shell/StartupErrorScreenModel.swift`); they are not swallowed.
- `try?` appears 38 times in production code. Accepted only when the failure is ignorable and a comment states why, e.g. `drinkpulse/Features/Settings/AppVersionInfo.swift` ("try? is fine: a missing build time only drops the second line; no user data involved") and `drinkpulse/DesignSystem/MetricTile.swift` (cancellable sleep). New `try?` without such a comment fails review.
- `catch { ... }` blocks log and/or surface the error; example pattern in `drinkpulse/Features/Settings/DeleteAllData.swift`: step-wise do/catch, rollback on failure, snapshots discarded only after a successful save.
- Force-unwraps do not appear in production logic. `try!` appears 22 times, all in preview or preview-data code: inside `#Preview` blocks (e.g. `drinkpulse/Features/Settings/Components/DataSection.swift`, `drinkpulse/Features/Dashboard/DashboardView+Previews.swift`), in preview helper types (`drinkpulse/Features/History/EditEventView.swift` `EditPreviewHost`), and in Debug-only preview data (`drinkpulse/Features/History/HistorySearchPreviewData.swift`, `drinkpulse/Features/AddDrink/DrinkTypeListView.swift` `previewContainer`). No `try!` is in shipping logic.
- Empty `catch {}` is forbidden.

**Recommended pattern for new code:**
```swift
do {
    try context.save()
} catch {
    logger.error("Save failed: \(String(describing: type(of: error)), privacy: .public)")
    // surface to the user through the view's alert state
}
```
Log the error category, never the record contents (see Logging).

## Logging

**Framework:** `os.Logger` (`import OSLog`). No `print(...)` in production code (checked: no matches under `drinkpulse/`).

**Conventions:**
- Subsystem is always `"com.drinkpulse.app"`.
- Category is per area. Categories in use: `persistence` (`drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`, also the fetch and dedupe helpers), `migration`, `startup` (`drinkpulse/drinkpulseApp.swift`), `performance`, `Shell` (`drinkpulse/Features/Shell/TabBarVisibility.swift`), `DeleteAllData` (`drinkpulse/Features/Settings/DeleteAllData.swift`), `EventActions`, `HealthService`, `NotificationActionHandler`, `Onboarding`, `ReminderService`, `WeeklySummaryService`, `ReminderSection` (`drinkpulse/Features/Settings/Components/ReminderRows.swift`), `WeeklySummarySection`, `HealthSection`.
- Category casing is mixed: lowercase for the startup/persistence areas, PascalCase for the rest. New categories should use one style; PascalCase matches the majority of service and section loggers.
- Declare as `private let log = Logger(...)` (file scope, `private nonisolated let` where used off the main actor), or `private static let logger` / `private let logger` on the type.
- Never log drink contents, notes, body metrics, prices, or timestamps tied to a person. Log identifiers, counts, enum cases, and error categories. Interpolate user data only with default (`private`) privacy.

## Comments

**When to Comment:**
- Doc comments (`///`) on every non-obvious type and on rule-bearing functions. Doc comments cite the governing rule or decision: `RiskLevel.limitTolerance` cites the owner decision date; `StoreOpenCoordinator` cites plan and requirement IDs (REC-03 … REC-06).
- Test-only helpers document why they exist, e.g. `drinkpulseTests/Domain/Persistence/E2EStore.swift` (temp store directory opened through the production `StoreOpenEnvironment`, never touching Application Support).
- Inline `//` comments explain why (a pitfall, an ordering constraint), not what. Example: `// Nothing is read or written while protected data is unavailable (Pitfall 6).`
- File header comments are not used (AGENTS.md). Do not add license or author headers.

**JSDoc/TSDoc:** Not applicable. Use Swift `///` and `- Parameter:` / `- Returns:` only when a parameter's meaning is not clear from its label.

## Function Design

**Size:** Keep functions short; extract helper types or `+Concern` extensions when a view model or service passes roughly 200 lines.

**Parameters:**
- Dependencies are injected through initializer parameters with defaults pointing to production implementations, e.g. `ReminderService(center:defaults:)` (`drinkpulse/Services/ReminderService.swift`).
- Pure calculations take explicit inputs (`density:`, `limitGrams:`, `now:`, `calendar:`) instead of reading globals. Time and calendar are injected (`var now: Date`, `var calendar: Calendar` on `DashboardViewModel`).

**Return Values:**
- Domain values are value types (`struct`/`enum`); return new values rather than mutating shared state.
- Optional returns for "not found" (`sampleUUID(forEventUUID:) async throws -> UUID?`).

## Module Design

**Exports:** Default internal access. Use `private` for helpers; `nonisolated` only where a type must cross isolation boundaries.

**Persistence and state:**
- SwiftData models: `ConsumptionEvent`, `DrinkTemplate`, `UserProfile` (`drinkpulse/Domain/`). Stored values are grams of pure alcohol (the unit of truth); derived values are computed, never stored.
- Observation: `@Observable` only. `ObservableObject`, `@Published`, `@StateObject` do not appear anywhere in `drinkpulse/` (verified 2026-12-18) and must not be introduced.
- Views query with `@Query` and mutate through `@Environment(\.modelContext)`. View models are `@MainActor` and receive plain values; they never own a `ModelContext`. No repository layer.
- Previews: every SwiftUI view has `#Preview` with mock data, using an in-memory `ModelConfiguration(isStoredInMemoryOnly: true)`.

**Barrel Files:** None. Import by module; there are no index files.

**Splitting rules in use:**
- View models split into `+Calculations`, `+Charts`, `+Formatting`, `+Pagination`, `+Announcement` extensions (`drinkpulse/Features/Insights/InsightsViewModel+*.swift`, `drinkpulse/Features/History/HistoryViewModel+Pagination.swift`).
- Long enums/constants move to their own file: `drinkpulse/Features/AddDrink/DrinkTypePreset+SpiritPresets.swift`, `+FermentedPresets.swift`, `+MixedPresets.swift`.
- Persistence is split by responsibility: `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift` + `+Failure.swift` + `+Preflight.swift`; storage checks live in `StoragePreflight.swift`.
- Test-target suites are split the same way (see TESTING.md, "Naming").

## Localization

- All user-facing strings use `String(localized:)` (326 call sites in `drinkpulse/` as of 2026-12-18). English is the only supported language for new strings (AGENTS.md). The `Localizable.xcstrings` catalog lives at `drinkpulse/Localizable.xcstrings`.
- `drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift` checks locale independence only; it does not mean Polish is supported.
- Do not match system-process UI by localized label in UI tests (see TESTING.md).

## Accessibility

- Every interactive element has an accessibility label; identifiers are dotted lowercase strings for UI tests.
- Charts provide `accessibilityChartDescriptor` or summary text (`drinkpulse/Features/Insights/Components/AlcoholAreaChart+Accessibility.swift`, `WeekdayBarChart+Accessibility.swift`).
- Motion goes through `drinkpulse/DesignSystem/WithMotion.swift` and `DPMotion.swift`, which honor Reduce Motion. Direct `withAnimation` calls exist in `drinkpulse/Features/Insights/InsightsView.swift` and `drinkpulse/Features/Onboarding/OnboardingView.swift`; do not add new direct calls in new views.

## Known deviations (code vs. rules, as of 2026-12-18)

- `@unchecked Sendable` in production: `drinkpulse/Services/UITestHealthStore.swift` and `drinkpulse/Services/UITestNotificationCenter.swift` (UI-test doubles selected by launch argument), and `drinkpulse/Services/NotificationScheduling.swift:11` (`extension UNUserNotificationCenter: @retroactive @unchecked Sendable {}`). These are known sites (`docs/DEVLOG.md`, line 20); `NotificationScheduling.swift` currently has no justification comment at the extension. AGENTS.md has no rule on `@unchecked Sendable` itself, but says strict-concurrency warnings are fixed at the source and never suppressed, so question any new occurrence.
- `try!` is present in Debug/preview code outside `#Preview` blocks (see Error Handling). Not in shipping logic.

---

*Convention analysis: 2026-12-18*
