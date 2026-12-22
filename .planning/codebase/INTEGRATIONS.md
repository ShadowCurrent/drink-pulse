---
last_mapped_commit: e8c676a0e51bc7398fe339dec5c2a73cb865fe92
last_mapped_at: 2026-12-22
---
# External Integrations

**Analysis Date:** 2026-12-22

## APIs & External Services

**Network services:**
- None. No `URLSession`, sockets or third-party SDKs in `drinkpulse/`.

**Hand-offs to other apps (user-initiated, `openURL` / `Link`):**
- Mail - `mailto:` URL with subject and body from the startup error screen (`drinkpulse/Features/Shell/SupportLinks.swift`, `StartupErrorView.swift`). Address is a placeholder that never delivers
- App Store - `https://apps.apple.com/app/id<ID>`; inactive because `appStoreID` is `nil`
- Settings app - `UIApplication.openSettingsURLString` (`drinkpulse/Features/Settings/Components/OpenSettingsRow.swift`, `PrivacySection.swift`)
- Share sheet - `ShareLink` for startup diagnostics text (`StartupErrorView.swift`)
- Pasteboard - write-only "Copy address" (`drinkpulse/Services/PasteboardService.swift`)

## Apple Health (HealthKit) - ENABLED, opt-in

- Entitlement: `com.apple.developer.healthkit` (empty `healthkit.access` array) in `drinkpulse/drinkpulse.entitlements`
- Usage strings: `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription` in `drinkpulse/Info.plist`
- User toggle: `AppStorageKeys.healthWriteEnabled`, off by default (`Features/Settings/Components/HealthSection.swift`, `Features/Onboarding/Components/HealthStep.swift`)
- Type: `numberOfAlcoholicBeverages` (share and read). Value = grams / 14.0, unit count (`drinkpulse/Services/HealthKitAdapter.swift`)
- Read use: only to find the app's own sample by metadata key (`HealthSampleMetadata.eventUUIDKey`) for dedup, update and delete
- Layers: `HealthWriting` protocol (`Services/HealthWriting.swift`) -> `HealthKitAdapter` -> `HealthService` (per-event serialization, best effort) -> `HealthWriteHooks` (gated by the toggle)
- Injection: `EnvironmentValues.healthService` (`Services/HealthServiceEnvironment.swift`)
- Bulk removal on Delete All Data: `HealthService.removeAllSamples(of:)`, runs even when the toggle is off
- `ConsumptionEvent.healthKitUUID` is device-local and not part of the export records

**Use this pattern:** call `HealthWriteHooks.write/update/remove` after a SwiftData mutation. Do not import HealthKit outside `HealthKitAdapter.swift`.

## Data Storage

**Databases:**
- SwiftData, local on-device store (default location in the app container)
  - Models: `DrinkTemplate`, `ConsumptionEvent`, `UserProfile`
  - Configuration: `StoreBootstrap.productionConfiguration` (`drinkpulse/Domain/Persistence/StoreBootstrap.swift`)
  - Migrations: `SchemaV1`-`SchemaV5` in `Domain/Persistence/Schemas/`, `MigrationPlan.swift`
  - Open pipeline: `StoreOpenCoordinator*.swift` with pre-migration backup (`PreMigrationBackup.swift`), rollback (`StoreRollback.swift`), recovered stores in `Application Support/RecoveredStores` (ADR-0017)
  - Deduplication: `RecordDeduplicator.swift`
  - In-memory containers for previews and UI tests (`drinkpulse/UITestSeed.swift`)

**CloudKit / iCloud sync - NOT ENABLED:**
- No iCloud, CloudKit, push or background-mode keys in the entitlements or `Info.plist`
- `productionConfiguration` does not pass `cloudKitDatabase`, so it stays at the default (`.automatic`). Sync is off only because there is no CloudKit entitlement. Adding one turns sync on without a code change
- The scratch store in `CurrentSchemaDigest.swift` sets `cloudKitDatabase: .none`
- `StoreBootstrap.cloudKitContainerID = "iCloud.com.drinkpulse.app"` is declared and referenced nowhere; it does not match the bundle ID prefix `com.haniewicz`
- Keep the schema CloudKit-safe (`AGENTS.md`, ADR-0010). Enabling sync needs owner approval

**File Storage:**
- Local filesystem only
  - Backup export: JSON `ExportBundle` version 2 via `.fileExporter` (`Domain/DataTransfer/BackupExport.swift`, `BackupDocument.swift`, `Features/Settings/Components/DataSection.swift`)
  - Backup import: JSON via `.fileImporter` with security-scoped access (`DataImporter.swift`)
  - DrinkControl CSV import, `;`-separated (`DrinkControlImporter.swift`)
  - Raw store copy export from the startup error screen (`Domain/Persistence/StoreCopyExport.swift`)
- File protection class is carried over to copies (`Domain/Persistence/FileProtection.swift`)

**Caching:**
- None beyond in-memory

**Preferences:**
- `UserDefaults` / `@AppStorage`; declared in `PrivacyInfo.xcprivacy` (reason CA92.1; file timestamp DDA9.1)

## Authentication & Identity

**Auth Provider:**
- None. No accounts, no biometric lock.

## Other System Integrations

**Local notifications (UserNotifications):**
- Daily log reminder, per-weekday capable (`drinkpulse/Services/ReminderService.swift`, ids `dp.daily.log.reminder[.1-7]`)
- Weekly summary with a neutral body, no health data (`WeeklySummaryService.swift`, id `dp.weekly.summary`)
- Delegate assigned synchronously in `drinkpulseApp.init()`; tap routing in `NotificationActionHandler.swift`
- Protocol seam: `NotificationScheduling.swift`
- Both features are opt-in toggles

**Protected data and storage capacity:**
- `Services/ProtectedDataService.swift` (protected-data availability)
- `Services/StorageCapacityService.swift` (free space before store operations)

**Not used:**
- WidgetKit, App Intents, BackgroundTasks, StoreKit, MetricKit, WatchKit

## Monitoring & Observability

**Error Tracking:**
- None

**Logs:**
- `os.Logger` with subsystem `com.drinkpulse.app` and a per-area category (for example `persistence`, `migration`, `startup`, `Shell`, `HealthService`). Never log health data
- Performance logging: `drinkpulse/Diagnostics/ViewLoadLogger.swift`
- User-shared startup diagnostics: `Domain/Persistence/StartupDiagnostics*.swift`

## CI/CD & Deployment

**Hosting:**
- Not applicable

**CI Pipeline:**
- None

## Environment Configuration

**Required env vars:**
- None for the app. `LOCAL_IOS_27_UDID` for command-line builds (`AGENTS.md`)

**Secrets location:**
- Not applicable

## Webhooks & Callbacks

**Incoming:**
- None (no URL schemes, universal links or push). Only local notification responses

**Outgoing:**
- None

---

*Integration audit: 2026-12-22*
