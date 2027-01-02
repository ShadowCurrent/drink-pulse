---
last_mapped_commit: a0527f75b958c60e50f06b7512ea32a703991bc7
last_mapped_at: 2026-12-25
---
# Technology Stack

**Analysis Date:** 2026-12-25

## Languages

**Primary:**
- Swift, language mode 6.0 (`SWIFT_VERSION = 6.0` on all targets in `drinkpulse.xcodeproj/project.pbxproj`) - all app and test code. File counts: `drinkpulse/` 377, `drinkpulseTests/` 286, `drinkpulseUITests/` 132.

**Secondary:**
- POSIX shell - the "Embed Git Commit (Debug)" build phase in `drinkpulse.xcodeproj/project.pbxproj` and the developer hook `.claude/hooks/check-xcode.sh`.
- SQL - read-only inspections of the store file through the SQLite C API, see `drinkpulse/Domain/Persistence/StoreMetadataReader.swift`.

There is no Objective-C, C or C++ source.

## Runtime

**Environment:**
- iOS 27.0 minimum (`IPHONEOS_DEPLOYMENT_TARGET = 27.0`, project and all targets).
- Device families iPhone and iPad (`TARGETED_DEVICE_FAMILY = "1,2"`). iPhone is portrait only; iPad supports all four orientations (`drinkpulse/Info.plist`).
- Newer APIs are gated with `#available(iOS 27.1, *)` in `drinkpulse/Features/Shell/TabBarVisibility.swift` and `drinkpulse/Features/Shell/Components/TodayToolbarItem.swift`.

**Package Manager:**
- None. The project has no Swift package references, CocoaPods or Carthage.
- Lockfile: not applicable (no `Package.resolved`).

## Frameworks

**Core (Apple SDK only):**

| Framework | Purpose | Where |
|-----------|---------|-------|
| SwiftUI | Main UI | `drinkpulse/Features/`, `drinkpulse/DesignSystem/` |
| SwiftData | Persistence, versioned schemas | `drinkpulse/Domain/`, `drinkpulse/Domain/Persistence/` |
| Observation | `@Observable` state | view models in `drinkpulse/Features/` |
| Swift Charts | Charts | `drinkpulse/Features/Insights/`, `drinkpulse/Features/Dashboard/Components/ThisWeekCard.swift` |
| WidgetKit | Today and Drinks by Day, reload from the app | `DrinkPulseWidgets/`, `drinkpulse/Services/WidgetSummaryService.swift`, `StoreWidgetReloadService.swift` (same folder) |
| App Intents | Choices of Drinks by Day, in the extension only | `DrinkPulseWidgets/DrinksByDayIntent.swift` |
| UIKit | Three ADR-approved UI areas, plus non-UI adapters | see below |
| HealthKit | Alcohol samples | `drinkpulse/Services/HealthKitAdapter.swift` (only import) |
| UserNotifications | Local reminders | `drinkpulse/Services/` |
| OSLog | Logging | subsystem `com.drinkpulse.app` |
| UniformTypeIdentifiers, CoreTransferable | Import and export files | `drinkpulse/Domain/DataTransfer/`, `drinkpulse/Domain/Persistence/StoreCopyExport.swift` |
| SQLite3 | Store file checks before SwiftData opens it; counts for the move; change check during a widget read | `StoreProbe.swift`, `StoreMetadataReader.swift`, `QuiescentStoreReader.swift`, `Move/StoreRecordCounts.swift`, `Shared/StoreChangeCheck.swift` in `drinkpulse/Domain/Persistence/` |
| CryptoKit | `SHA256` for stable identity of recovered records | `drinkpulse/Domain/DataTransfer/RecoveredRecords+Identity.swift` |
| Synchronization | `Mutex` | `drinkpulse/Domain/SearchTextMatcher.swift`, `drinkpulse/Domain/Persistence/Recovery/RecoveredReadMarker.swift`, `drinkpulse/Domain/Persistence/Shared/StoreLock.swift`, `drinkpulse/Domain/Widget/DrinksByDayLoader.swift` |
| Accessibility | Chart descriptors, announcements | `*+Accessibility.swift` in `drinkpulse/Features/Insights/Components/`, `drinkpulse/Features/Recovery/RecoveredDataModel+Actions.swift` |

**Where UIKit is imported:**
- UI areas: `drinkpulse/Features/Shell/`, `drinkpulse/Features/History/Header/`, `drinkpulse/Features/History/Components/DecoratedCalendar.swift` (ADR-0014, ADR-0015, ADR-0016 in `docs/decisions/`).
- Non-UI use: `drinkpulse/Services/BackgroundTaskService.swift`, `drinkpulse/Services/ProtectedDataService.swift`, `drinkpulse/Services/PasteboardService.swift`, `drinkpulse/DesignSystem/Color+Adaptive.swift`.
- Do not add UIKit elsewhere without owner approval.

**Testing:**
- Swift Testing - unit tests: 276 files in `drinkpulseTests/` import it. Use it for new unit tests.
- XCTest / XCUITest - all UI tests in `drinkpulseUITests/`, and 2 files in `drinkpulseTests/`. No UI test file imports Swift Testing.

**Build/Dev:**
- Xcode 27.3 (27C47) with Swift 6.4.4 is the toolchain installed on the analysis machine. The project does not pin it. The project file was last upgraded with Xcode 26.5 (`LastUpgradeCheck = 2650`), `objectVersion = 77`.
- Xcode MCP bridge (`xcrun mcpbridge`), configured in `.mcp.json`.
- No SwiftLint, SwiftFormat or other lint configuration.

## Key Dependencies

**Critical:**
- SwiftData - the only store of user data. Schema history is `SchemaV1` to `SchemaV7` in `drinkpulse/Domain/Persistence/Schemas/`, wired in `drinkpulse/Domain/Persistence/MigrationPlan.swift`. V1 to V2 and V2 to V3 are custom stages; the later four are lightweight.

**Infrastructure:**
- No third-party dependencies. Do not add one without owner approval.

## Configuration

**Environment:**
- The app reads no environment variables and has no `.env` file or secrets.
- User preferences are `UserDefaults` keys declared in `drinkpulse/DesignSystem/AppStorageKeys.swift` (prefix `dp_`). Add new keys there.
- UI tests configure the app with launch arguments: `-dp_uitest` and related `-dp_uitest_*` flags parsed in `drinkpulse/UITestSeed.swift` and its `UITestSeed+*.swift` extensions. The hooks compile in Debug only; Release gets a stub with the same API.

**Swift concurrency settings (app target):**
- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`: unannotated app code is main-actor isolated. Mark code that runs off the main actor `nonisolated`, as the persistence helpers do.
- `SWIFT_APPROACHABLE_CONCURRENCY = YES`.
- `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`: import every framework whose members a file uses.
- The two test targets set none of these three, so their default isolation differs from the app target.

**Build:**
- `drinkpulse.xcodeproj/project.pbxproj` - all settings; there are no `.xcconfig` files.
- `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` - the one shared scheme. It runs both test targets and autocreates its test plan; no `.xctestplan` is committed.
- All four source folders are file-system-synchronized groups, so new files need no project edit. Exceptions: both `Info.plist` files, and a file that the widget needs too goes into the exception set of `DrinkPulseWidgetsExtension`.
- `drinkpulse/Info.plist` is hand-maintained (`GENERATE_INFOPLIST_FILE = NO`); the test targets generate theirs.
- `drinkpulse/drinkpulse.entitlements` - HealthKit and the App Group. `DrinkPulseWidgets/DrinkPulseWidgets.entitlements` - the App Group and Data Protection.
- `drinkpulse/PrivacyInfo.xcprivacy` - privacy manifest.
- The build phase "Embed Git Commit (Debug)" writes `GitCommit.txt` into Debug builds and removes it in Release. `drinkpulse/Features/Settings/AppVersionInfo.swift` reads it. The app target sets `ENABLE_USER_SCRIPT_SANDBOXING = NO`.

**Identifiers and version:**

| Item | Value |
|------|-------|
| App bundle id | `com.haniewicz.drinkpulse` |
| Unit test bundle id | `com.drinkpulse.drinkpulseTests` |
| UI test bundle id | `com.haniewicz.drinkpulseUITests` |
| Log subsystem | `com.drinkpulse.app` (differs from the bundle id) |
| Marketing version / build | 1.0 / 1 |

**Localization:**
- String catalog `drinkpulse/Localizable.xcstrings`: source language `en`, 505 keys, English only. `LOCALIZATION_PREFERS_STRING_CATALOGS` and `STRING_CATALOG_GENERATE_SYMBOLS` are on.

**Assets:**
- `drinkpulse/Assets.xcassets` (colors, launch image) and the Icon Composer icon `drinkpulse/AppIcon.icon`.

## Platform Requirements

**Development:**
- A Mac with an Xcode that includes the iOS 27 SDK, and an iOS 27 simulator. `Synchronization` and the iOS 27.1 checks need a matching SDK.
- Automatic signing (`CODE_SIGN_STYLE = Automatic`).

**Production:**
- iPhone and iPad, iOS 27.0 or later. `README.md` states the app is not yet released on the App Store.
- Release uses whole-module compilation and `dwarf-with-dsym`.

---

*Stack analysis: 2026-12-25*
