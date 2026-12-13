---
last_mapped_commit: 3780b441dadd1183feb5032d3ef2bd22a62637c9
last_mapped_at: 2026-12-13
---
# Technology Stack

**Analysis Date:** 2026-12-13

## Languages

**Primary:**
- Swift 6.0 (`SWIFT_VERSION = 6.0`, all three targets) - all app, test and UI-test code under `drinkpulse/`, `drinkpulseTests/`, `drinkpulseUITests/`
- Strict concurrency enabled; `SWIFT_APPROACHABLE_CONCURRENCY = YES` on the app target (`drinkpulse.xcodeproj/project.pbxproj`)

**Secondary:**
- Property lists and XML: `drinkpulse/Info.plist`, `drinkpulse/drinkpulse.entitlements`, `drinkpulse/PrivacyInfo.xcprivacy`
- String catalog: `drinkpulse/Localizable.xcstrings` (English only, per `AGENTS.md`)
- Markdown and shell snippets in `docs/` and `README.md` (documentation only)

## Runtime

**Environment:**
- iOS 27.0 minimum deployment (`IPHONEOS_DEPLOYMENT_TARGET = 27.0` for app, unit-test and UI-test targets)
- `SDKROOT = iphoneos`; target platform is iPhone first (iPad orientations are declared in `Info.plist` but iPad is not a delivered target yet)
- Bundle identifiers: app `com.haniewicz.drinkpulse`, unit tests `com.drinkpulse.drinkpulseTests`, UI tests `com.haniewicz.drinkpulseUITests`
- Marketing version 1.0, build 1 (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`)
- Development team `NXXRPVVLH8`
- Local development and tests run on an iOS 27 simulator; the destination is chosen per machine (see `README.md`, "Local iOS 27 simulator destination")

**Package Manager:**
- None for application code. No Swift Package Manager dependencies are declared (no `XCRemoteSwiftPackageReference` in `drinkpulse.xcodeproj/project.pbxproj`, no `Package.swift`, no `Package.resolved`)
- No CocoaPods (`Podfile`) or Carthage
- Lockfile: Not applicable (no external packages)

**Build tooling:**
- Xcode project `drinkpulse.xcodeproj` with `PBXFileSystemSynchronizedRootGroup` targets: source files are picked up from folders on disk with no `project.pbxproj` edits
- `ENABLE_USER_SCRIPT_SANDBOXING = YES` on the test targets and Release/Debug of the app target, `NO` on the app target's previews setting (`ENABLE_PREVIEWS = YES`)
- No CI configuration in the repository (no `.github/workflows/`)

## Frameworks

**Core (Apple platform, all first-party):**
- SwiftUI - all UI, `NavigationStack` / `NavigationSplitView` navigation (`drinkpulse/Features/`, `drinkpulse/DesignSystem/`)
- SwiftData - persistence, `@Model` types, `Schema`, `VersionedSchema` and `SchemaMigrationPlan` (`drinkpulse/Domain/Persistence/`, `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` through `SchemaV5.swift`)
- Observation (`@Observable`) - view models and state (`import Observation`)
- Swift Charts - insights and history charts (`drinkpulse/Features/Insights/`, `drinkpulse/DesignSystem/RiskLevel+Tone.swift`)
- Foundation, OSLog (`Logger`), os
- UserNotifications - local reminders and weekly summary notifications (`drinkpulse/Services/ReminderService.swift`, `drinkpulse/Services/WeeklySummaryService.swift`, `drinkpulse/Services/NotificationActionHandler.swift`)
- HealthKit - optional write of dietary alcohol samples (`drinkpulse/Services/HealthKitAdapter.swift`)
- UIKit - limited to the three areas allowed by ADR-0014, ADR-0015, ADR-0016: shell tab bar, History header, History calendar (`UICalendarView`). Also used for `UIPasteboard` (`drinkpulse/Services/PasteboardService.swift`) and `UIApplication.openSettingsURLString` (Settings rows)
- UniformTypeIdentifiers and CoreTransferable - export/import of backup files (`fileExporter`, `fileImporter`, `ShareLink`)
- Accessibility framework (`import Accessibility`) - chart accessibility descriptors
- SQLite3 (system C library, `import SQLite3`) - read-only probes of the SwiftData store file (`drinkpulse/Domain/Persistence/StoreProbe.swift`, `StoreMetadataReader.swift`, `QuiescentStoreReader.swift`). No third-party SQLite wrapper

**Testing:**
- Swift Testing (`import Testing`, `@Test`, `#expect`) - preferred for new tests (about 154 files import it)
- XCTest - legacy tests and all UI tests (`drinkpulseUITests`, XCUITest)
- Config: test plan and scheme configured in `drinkpulse.xcodeproj`; no separate config file

**Build/Dev:**
- Xcode with Xcode Previews (`ENABLE_PREVIEWS = YES`); previews are mandatory for every SwiftUI view per `AGENTS.md`
- `xcodebuild` for CLI build, test and coverage (`xcrun xccov` for coverage reports)
- Xcode MCP (`.mcp.json`) for builds, tests and simulator control in the primary checkout
- Code signing: automatic, team `NXXRPVVLH8`

## Key Dependencies

**Critical:**
- None third-party. The app ships only Apple SDK frameworks. Privacy-first policy (`AGENTS.md`) forbids adding network or analytics SDKs without owner approval.

**Infrastructure:**
- SwiftData `ModelConfiguration` with `isStoredInMemoryOnly` for previews and seeded UI-test stores (`drinkpulse/UITestSeed.swift`, several `Features/*` previews)
- `ModelConfiguration(schema:url:cloudKitDatabase: .none)` in `drinkpulse/Domain/Persistence/CurrentSchemaDigest.swift` for scratch stores that must not sync

## Schema and Persistence Versions

- Current schema: `SchemaV5` (`Schema.Version(5, 0, 0)`), with earlier frozen snapshots `SchemaV1` to `SchemaV4` in `drinkpulse/Domain/Persistence/Schemas/`
- Migration plan: `drinkpulse/Domain/Persistence/MigrationPlan.swift`
- Pre-migration backup: `drinkpulse/Domain/Persistence/PreMigrationBackup.swift`
- Store file protection: `drinkpulse/Domain/Persistence/FileProtection.swift`
- Shipped `VersionedSchema` snapshots must never be edited in place (`AGENTS.md`, "Change hygiene")

## Configuration

**Environment:**
- No environment variables, `.env` files or runtime configuration files are used by the app
- Feature behaviour is driven by user settings persisted via `UserProfile` (SwiftData) and `UserDefaults` (`PrivacyInfo.xcprivacy` declares the `UserDefaults` access reason `CA92.1`)
- UI-test hooks are gated on launch arguments (for example `-dp_onboarding_done YES`) handled in `drinkpulse/UITestSeed.swift`; these do not run in production paths
- Secrets: none. The repository has no API keys, tokens or credentials (`AGENTS.md`, "No secrets in the repo")

**Build:**
- `drinkpulse.xcodeproj/project.pbxproj` - all build settings
- `drinkpulse/Info.plist` - `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription`, `UILaunchScreen`, `UIApplicationSceneManifest` (multiple scenes), orientations
- `drinkpulse/drinkpulse.entitlements` - `com.apple.developer.healthkit` (true) and `com.apple.developer.healthkit.access` (empty array). No iCloud or CloudKit entitlement
- `drinkpulse/PrivacyInfo.xcprivacy` - no tracking, no collected data types, required-reason APIs: UserDefaults (`CA92.1`) and file timestamp (`DDA9.1`)
- `drinkpulse/Localizable.xcstrings` - string catalog

## Platform Requirements

**Development:**
- macOS with Xcode that supports the iOS 27 SDK (README: macOS Tahoe 26.6 or later)
- An iOS 27 simulator available locally (`xcrun simctl list devices available`)
- Apple developer team for signing (HealthKit capability requires a provisioned App ID)

**Production:**
- iOS 27.0 or later, iPhone
- Distributed as an on-device app; no server component
- HealthKit is optional at runtime and guarded by `HKHealthStore.isHealthDataAvailable()` (`drinkpulse/Services/HealthKitAdapter.swift`)

---

*Stack analysis: 2026-12-13*
