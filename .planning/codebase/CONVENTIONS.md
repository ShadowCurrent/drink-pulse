---
last_mapped_commit: 3780b441dadd1183feb5032d3ef2bd22a62637c9
last_mapped_at: 2026-12-13
---
# Coding Conventions

**Analysis Date:** 2026-12-13

## Naming Patterns

**Files:**
- One primary type per file, named after the type: `drinkpulse/Domain/RiskLevel.swift`, `drinkpulse/Features/Dashboard/DashboardViewModel.swift`.
- Extensions split by concern use `Type+Concern.swift`: `drinkpulse/Domain/ConsumptionEvent+Detached.swift`, `drinkpulse/Features/History/EditEventView+Actions.swift`, `drinkpulse/Features/Insights/InsightsViewModel+Charts.swift`, `drinkpulse/Domain/GuidelineChoice+Limits.swift`.
- Per-version SwiftData snapshots: `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` … `SchemaV5.swift`.
- Previews: either inline `#Preview` (short) or `Type+Previews.swift`, e.g. `drinkpulse/Features/Dashboard/DashboardView+Previews.swift`.
- Feature components live in `Components/` inside the feature folder: `drinkpulse/Features/Settings/Components/DataSection.swift`.
- Shared design system lives in `drinkpulse/DesignSystem/`; the `DP` prefix is used for shared design primitives (`DPMotion.swift`, `DPPercent.swift`, `DPArcProgress.swift`, `DPSemanticColors.swift`).

**Types:**
- View models: `<Feature>ViewModel`, always `@Observable @MainActor final class`, e.g. `DashboardViewModel` in `drinkpulse/Features/Dashboard/DashboardViewModel.swift`.
- Views: `<Feature>View`, `<Subject>Section`, `<Subject>Row`, `<Subject>Card`, `<Subject>Step` (onboarding).
- Services: `<Capability>Service` (`ReminderService`, `HealthService`, `WeeklySummaryService`, `ProtectedDataService`); the protocol seam is named by capability (`NotificationScheduling`, `HealthWriting`, `PasteboardService`).
- Enums are `nonisolated enum` when used from non-main contexts (`drinkpulse/Domain/RiskLevel.swift`).
- Accessibility identifiers are grouped in namespace enums: `drinkpulse/Features/History/Header/HistoryAccessibilityID.swift` (`history.segment`, `history.search.bar`). Inline identifiers use dotted lowercase: `"keyboard.hide"` (`drinkpulse/DesignSystem/KeyboardDismissButton.swift`), `"empty.logADrink"` (`drinkpulse/DesignSystem/NoDrinksYetView.swift`).
- Storage keys are centralized in `drinkpulse/DesignSystem/AppStorageKeys.swift`; do not inline `@AppStorage` key strings.

**Functions and variables:**
- camelCase. Domain-level computed properties read as nouns: `pureAlcoholGrams`, `todayGrams`, `dailyLimitGrams`.
- Boolean-returning predicates use `is`/`has`/`should`: `isOverLimit(pct:)`, `isHealthDataAvailable`.
- Factory/derivation functions take labels describing the input: `alcoholGrams(density:)`, `fraction(consumedGrams:limitGrams:)`, `riskLevel(consumedGrams:limitGrams:)`.
- Test-facing helpers in production code are not used; seams are injected protocols instead.

**Constants:**
- Static constants on the owning type: `RiskLevel.limitTolerance` (`drinkpulse/Domain/RiskLevel.swift`), `ReminderService.reminderIdentifier`.
- Domain numeric constants are documented in code with their rule source (e.g. density 0.789 / 0.8 in `drinkpulse/Domain/AlcoholUnit.swift`). Do not add a new magic number without a doc comment citing the rule.

## Code Style

**Formatting:**
- No `.swiftformat` or `.swiftlint.yml` config in the repository; formatting follows Xcode defaults (4-space indent, Xcode-generated spacing). Keep alignment of multi-line argument lists as in `drinkpulse/Features/Settings/SettingsView.swift` previews.
- Section dividers in long types and test files use `// MARK: - Name` (e.g. `drinkpulseTests/Domain/AlcoholCalculationTests.swift`, `drinkpulse/Features/Settings/DeleteAllData.swift`).

**Linting:**
- No SwiftLint configured. Compiler diagnostics are the gate: `xcodebuild build` must produce zero warnings (AGENTS.md "Quality gates").
- Swift 6 strict concurrency is on; warnings are fixed at source, never suppressed with `@unchecked` shortcuts in production code. (Test fakes use `@unchecked Sendable`; see TESTING.md.)

**File size:**
- Hard ceiling 300 lines per Swift file (AGENTS.md). Current largest production file is `drinkpulse/UITestSeed.swift` at 287 lines; `drinkpulse/Features/Shell/RootShellView.swift` 263; `drinkpulse/Features/History/EditEventView.swift` 251. Split by responsibility, not by line count (see Module Design).
- Check command: `find drinkpulse drinkpulseTests drinkpulseUITests -name "*.swift" -not -path "*/Preview Content/*" | xargs wc -l | awk '$1 > 300 {print}'`

## Import Organization

**Order:**
1. Apple system frameworks, alphabetical as written by Xcode: `import Foundation`, `import SwiftData`, `import OSLog`, `import SwiftUI`, `import UserNotifications`.
2. Test frameworks: `import Testing` (Swift Testing) or `import XCTest` (UI tests and performance tests).
3. App module via `@testable import drinkpulse` (tests only). Production files never import their own module.

**Path Aliases:**
- None. The project uses no SwiftPM path aliases; navigate by folder.

## Error Handling

**Patterns:**
- Errors are typed: `enum ImportError: Error` (`drinkpulse/Domain/DataTransfer/ImportError.swift`), `StartupError` thrown as typed throws (`throws(StartupError)` in `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`).
- Typed-throw functions are preferred for boundary code: `func open() throws(StartupError) -> ModelContainer`.
- Errors that reach the user are surfaced via alerts or the startup error screen (`drinkpulse/Features/Shell/StartupErrorView.swift`, `drinkpulse/Features/Shell/StartupErrorScreenModel.swift`); they are not swallowed.
- `try?` is used in about 38 production sites. Accepted only when the failure is ignorable and a comment states why, e.g. `drinkpulse/Features/Settings/AppVersionInfo.swift:102` ("try? is fine: a missing build time only drops the second line; no user data involved") and `drinkpulse/DesignSystem/MetricTile.swift:53` (cancellable sleep). New `try?` without such a comment fails review.
- `catch { ... }` blocks log and/or surface the error; example pattern in `drinkpulse/Features/Settings/DeleteAllData.swift`: step-wise do/catch, rollback on failure, snapshots discarded only after a successful save.
- Force-unwraps and `try!` do not appear in production logic. The `try!` occurrences in production source (`drinkpulse/Features/Settings/SettingsView.swift`, `drinkpulse/Features/Insights/InsightsView+Previews.swift`) are inside `#Preview` blocks only and are allowed there.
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

**Framework:** `os.Logger` (`import OSLog`). No `print(...)` in production code.

**Conventions:**
- Subsystem is always `"com.drinkpulse.app"`.
- Category is per area: `"persistence"` (`drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`), `"startup"` (`drinkpulse/drinkpulseApp.swift`), `"DeleteAllData"` (`drinkpulse/Features/Settings/DeleteAllData.swift`), `"Shell"` (`drinkpulse/Features/Shell/TabBarVisibility.swift`), `"ReminderSection"` (`drinkpulse/Features/Settings/Components/ReminderRows.swift`).
- Declare as `private let log = Logger(...)` (file scope, `nonisolated` where used off the main actor) or `private static let logger` on the type.
- Never log drink contents, notes, body metrics, prices, or timestamps tied to a person. Log identifiers, counts, enum cases, and error categories. Interpolate user data only with default (`private`) privacy.

## Comments

**When to Comment:**
- Doc comments (`///`) on every non-obvious type and on rule-bearing functions. Doc comments cite the governing rule or decision: `RiskLevel.limitTolerance` cites the owner decision date; `StoreOpenCoordinator` cites plan and requirement IDs (REC-03 … REC-06).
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
- Observation: `@Observable` only. `ObservableObject`, `@Published`, `@StateObject` do not appear in the codebase and must not be introduced.
- Views query with `@Query` and mutate through `@Environment(\.modelContext)`. View models are `@MainActor` and receive plain values; they never own a `ModelContext`. No repository layer.
- Previews: every SwiftUI view has `#Preview` with mock data, using an in-memory `ModelConfiguration(isStoredInMemoryOnly: true)`.

**Barrel Files:** None. Import by module; there are no index files.

**Splitting rules in use:**
- View models split into `+Calculations`, `+Charts`, `+Formatting`, `+Pagination`, `+Announcement` extensions (`drinkpulse/Features/Insights/InsightsViewModel+*.swift`, `drinkpulse/Features/History/HistoryViewModel+Pagination.swift`).
- Long enums/constants move to their own file: `drinkpulse/Features/AddDrink/DrinkTypePreset+SpiritPresets.swift`, `+FermentedPresets.swift`, `+MixedPresets.swift`.
- Persistence is split by responsibility: `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift` + `+Failure.swift` + `+Preflight.swift`.

## Localization

- All user-facing strings use `String(localized:)` (about 320 call sites). English is the only supported language for new strings (AGENTS.md); existing `pl` UI tests exist as locale-independence checks only (`drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift`).
- Do not match system-process UI by localized label in UI tests (see TESTING.md).

## Accessibility

- Every interactive element has an accessibility label; identifiers are dotted lowercase strings for UI tests.
- Charts provide `accessibilityChartDescriptor` or summary text (`drinkpulse/Features/Insights/Components/AlcoholAreaChart+Accessibility.swift`, `WeekdayBarChart+Accessibility.swift`).
- Motion goes through `drinkpulse/DesignSystem/WithMotion.swift` and `DPMotion.swift`, which honor Reduce Motion. Do not animate directly with `withAnimation` in new views.

---

*Convention analysis: 2026-12-13*
