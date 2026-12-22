---
last_mapped_commit: e8c676a0e51bc7398fe339dec5c2a73cb865fe92
last_mapped_at: 2026-12-22
---
# Technology Stack

**Analysis Date:** 2026-12-22

## Languages

**Primary:**
- Swift 6 language mode (`SWIFT_VERSION = 6.0`); local toolchain Apple Swift 6.4.4 - app (`drinkpulse/`), unit tests (`drinkpulseTests/`), UI tests (`drinkpulseUITests/`)

**Secondary:**
- POSIX shell - "Embed Git Commit (Debug)" build phase in `drinkpulse.xcodeproj/project.pbxproj`; `.claude/hooks/check-xcode.sh`
- String Catalog JSON - `drinkpulse/Localizable.xcstrings`
- SQLite C API (from Swift, `import SQLite3`) - store inspection in `drinkpulse/Domain/Persistence/StoreProbe.swift`, `StoreMetadataReader.swift`, `QuiescentStoreReader.swift`

## Runtime

**Environment:**
- iOS 27.0 minimum (`IPHONEOS_DEPLOYMENT_TARGET = 27.0`, all targets)
- `TARGETED_DEVICE_FAMILY = "1,2"` (iPhone and iPad) for the app and UI test targets
- Portrait only on iPhone; all four orientations on iPad; multiple scenes allowed (`drinkpulse/Info.plist`)

**Toolchain:**
- Xcode 27.3 (27C47), project `objectVersion = 77`

**Package Manager:**
- None. No Swift Package references, no `Package.resolved`, empty Frameworks build phases
- Lockfile: not applicable

## Frameworks

All are Apple system frameworks. No third-party dependencies.

**Core:**
- SwiftUI - UI, `App` entry point (`drinkpulse/drinkpulseApp.swift`)
- SwiftData - persistence and schema migration (`drinkpulse/Domain/Persistence/`)
- Observation - `@Observable` view models
- Foundation
- Swift Charts - charts in `drinkpulse/Features/Insights/`
- UIKit - bounded use only:
  - Tab shell: `drinkpulse/Features/Shell/` (`UIKitTabShell.swift`, `ShellTabBarController.swift`, `TabSymbolImage.swift`, `TabReselect*.swift`, `TabBarVisibility.swift`; ADR-0014)
  - History header: `drinkpulse/Features/History/Header/` (ADR-0015)
  - Calendar: `drinkpulse/Features/History/Components/DecoratedCalendar.swift`
  - API adapters behind protocols: `drinkpulse/Services/ProtectedDataService.swift`, `drinkpulse/Services/PasteboardService.swift`

**Platform capabilities:**
- HealthKit - `drinkpulse/Services/HealthKitAdapter.swift` (only file that imports it)
- UserNotifications - `drinkpulse/Services/ReminderService.swift`, `WeeklySummaryService.swift`, `NotificationActionHandler.swift`
- UniformTypeIdentifiers, CoreTransferable - backup export/import (`drinkpulse/Domain/DataTransfer/`)
- OSLog - `Logger`, subsystem `com.drinkpulse.app`
- Accessibility - chart descriptors (`drinkpulse/Features/Insights/Components/*+Accessibility.swift`)
- Synchronization - `Mutex` in `drinkpulse/Domain/SearchTextMatcher.swift`

**Testing:**
- Swift Testing (`import Testing`) - default for new tests
- XCTest / XCUIAutomation - older unit tests and UI tests that launch the app

**Build/Dev:**
- Xcode build system; shared scheme `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` (auto-created test plan; unit test target not parallelized)
- Xcode MCP via `xcrun mcpbridge` (`.mcp.json`)
- No linter or formatter config (no `.swiftlint.yml`, `.swift-format`)

## Key Dependencies

**Critical:**
- Not applicable (no external packages). Keep it that way; see privacy rules in `AGENTS.md`.

**Infrastructure:**
- Not applicable

## Configuration

**Environment:**
- No `.env` files, API keys or remote configuration
- User preferences in `UserDefaults` / `@AppStorage`, keys in `drinkpulse/DesignSystem/AppStorageKeys.swift`
- Debug/test hooks via launch arguments (`-dp_uitest...`) in `drinkpulse/UITestSeed*.swift`; they swap in `UITestHealthStore` and `UITestNotificationCenter`

**Build:**
- All settings live in `drinkpulse.xcodeproj/project.pbxproj` (no `.xcconfig`); change them through Xcode MCP tools
- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`, `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES` (app target). Mark off-main code `nonisolated`
- The test targets do not set those three settings
- `STRING_CATALOG_GENERATE_SYMBOLS = YES`, `SWIFT_EMIT_LOC_STRINGS = YES`; only `en` (412 keys)
- `ENABLE_USER_SCRIPT_SANDBOXING = NO` on the app target (the git-commit script reads the repo)
- Debug builds write `GitCommit.txt` into the bundle; Release removes it
- `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = 1`, `CODE_SIGN_STYLE = Automatic`
- App bundle ID `com.haniewicz.drinkpulse`
- App files: `drinkpulse/Info.plist` (manual, not generated), `drinkpulse/drinkpulse.entitlements`, `drinkpulse/PrivacyInfo.xcprivacy`, `drinkpulse/AppIcon.icon` (Icon Composer), `drinkpulse/Assets.xcassets`
- All three targets use file-system-synchronized groups: a new file on disk joins its target without project edits

## Platform Requirements

**Development:**
- Xcode 27.x, macOS Tahoe 26.6 or later (`README.md`)
- A local iOS 27 simulator (see `AGENTS.md`, "Local iOS 27 simulator destination")

**Production:**
- App Store distribution target; no server side
- Not release-ready values: support e-mail is the placeholder `support@example.invalid` and `appStoreID` is `nil` (`drinkpulse/Features/Shell/SupportLinks.swift`)
- No CI configuration and no fastlane

---

*Stack analysis: 2026-12-22*
