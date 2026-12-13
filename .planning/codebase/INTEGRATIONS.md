---
last_mapped_commit: 3780b441dadd1183feb5032d3ef2bd22a62637c9
last_mapped_at: 2026-12-13
---
# External Integrations

**Analysis Date:** 2026-12-13

Summary: the app makes no network requests and has no third-party SDKs. All integrations are Apple on-device frameworks. CloudKit sync is planned but not enabled.

## APIs & External Services

**Network APIs:**
- None. No `URLSession`, `URLRequest` or socket code in `drinkpulse/`. The only `URL` values are local or system URLs.
- Outbound links (not requests): App Store product page built in `drinkpulse/Features/Shell/SupportLinks.swift` (`https://apps.apple.com/app/id<appStoreID>`), opened by the user.
- System Settings deep link: `UIApplication.openSettingsURLString` in `drinkpulse/Features/Settings/Components/PrivacySection.swift` and `drinkpulse/Features/Settings/Components/OpenSettingsRow.swift`.

**Third-party SDKs:**
- None. No analytics, crash reporting, advertising or attribution SDK (forbidden by `AGENTS.md`).

## Data Storage

**Databases:**
- SwiftData store on device (SQLite file managed by SwiftData)
  - Location: app container; file protection via `drinkpulse/Domain/Persistence/FileProtection.swift`
  - Configuration: `drinkpulse/Domain/Persistence/StoreBootstrap.swift` (`productionConfiguration`, `ModelConfiguration(schema:isStoredInMemoryOnly: false)`)
  - Schema versions: `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` to `SchemaV5.swift`
  - Client: SwiftData `ModelContainer` / `ModelContext`; views query with `@Query`
- Direct SQLite access, read-only: `drinkpulse/Domain/Persistence/StoreProbe.swift` opens the store file with `SQLite3` and `SQLITE_OPEN_READONLY` to diagnose startup failures. It never writes.
- Recovery and backups on device:
  - Pre-migration backup: `drinkpulse/Domain/Persistence/PreMigrationBackup.swift`
  - Store rollback and retention: `drinkpulse/Domain/Persistence/StoreRollback.swift`, `drinkpulse/Domain/Persistence/RecoveryRetention.swift`, `drinkpulse/Domain/Persistence/RecoveryManifest.swift`
  - Store file set (main, `-wal`, `-shm`): `drinkpulse/Domain/Persistence/StoreFileSet.swift`

**File Storage:**
- Local filesystem only, inside the app container
- User-initiated import and export of backup files via SwiftUI `fileImporter` and `fileExporter` in `drinkpulse/Features/Settings/Components/DataSection.swift` and `drinkpulse/Features/Shell/StartupErrorView.swift`. Export files contain full user history and are never uploaded by the app.
- Share sheet via `ShareLink` (`drinkpulse/Features/Shell/StartupErrorView.swift`) for diagnostics text, user-initiated only

**Caching:**
- None. No cache service.

**Storage capacity check:**
- `drinkpulse/Services/StorageCapacityService.swift` reads free space before writes (`drinkpulse/Domain/Persistence/StoragePreflight.swift`)

## Apple System Frameworks (integrations)

**HealthKit (write-only dietary alcohol):**
- Purpose: optional write of alcohol intake to Health
- Wrapper: `drinkpulse/Services/HealthService.swift` (service), `drinkpulse/Services/HealthKitAdapter.swift` (adapter, implements `HealthWriting` in `drinkpulse/Services/HealthWriting.swift`)
- Store: `HKHealthStore()`; availability via `HKHealthStore.isHealthDataAvailable()`
- Bulk removal: `drinkpulse/Services/HealthBulkRemoval.swift`; write hooks: `drinkpulse/Services/HealthWriteHooks.swift`
- Entitlement: `com.apple.developer.healthkit` in `drinkpulse/drinkpulse.entitlements`
- Usage strings: `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription` in `drinkpulse/Info.plist`
- Test double: `drinkpulse/Services/UITestHealthStore.swift` when `UITestSeed.isActive`
- Settings UI: `drinkpulse/Features/Settings/Components/HealthSection.swift`
- Note: the HealthKit sample id is device-local and must not be synced or exported (`AGENTS.md`)

**Notifications (local only):**
- `UserNotifications` framework, local scheduled reminders and weekly summary
- Services: `drinkpulse/Services/ReminderService.swift`, `drinkpulse/Services/WeeklySummaryService.swift`, `drinkpulse/Services/NotificationScheduling.swift`
- Delegate: `drinkpulse/Services/NotificationActionHandler.swift`, installed from `drinkpulse/drinkpulseApp.swift`
- No remote (APNs) push registration. No push entitlement.
- Permission is requested at runtime; no `NSUserNotificationsUsageDescription` needed for local notifications
- Test double: `drinkpulse/Services/UITestNotificationCenter.swift`

**Pasteboard:**
- `UIPasteboard.general` write in `drinkpulse/Services/PasteboardService.swift`

**Diagnostics (on-device only):**
- `os.Logger` with subsystem `com.drinkpulse.app` and per-area categories (`persistence`, `migration`, `startup`, `performance`, and others). Viewable via Console or Instruments. No log export or upload.
- View load timing: `drinkpulse/Diagnostics/ViewLoadLogger.swift`
- Startup diagnostics text: `drinkpulse/Domain/Persistence/StartupDiagnostics.swift`, shared only by user action

## Authentication & Identity

**Auth Provider:**
- None. No account, login or sign-up (product scope).
- Identity is the local `UserProfile` record (`drinkpulse/Domain/Persistence/UserProfileStore.swift`).

## Monitoring & Observability

**Error Tracking:**
- None. No crash reporter.

**Logs:**
- `os.Logger` only; `print` is not used in production code. Logging rules: no health values or drink contents in logs.

## CI/CD & Deployment

**Hosting:**
- Not applicable. No backend; distribution through the App Store is not configured in this repository.

**CI Pipeline:**
- None in the repository. Quality gates run locally via `xcodebuild` (see `AGENTS.md`).

## iCloud / CloudKit (planned, not enabled)

- Status: off. `drinkpulse/drinkpulse.entitlements` has no iCloud or CloudKit container key.
- Documented in `docs/architecture.md` ("Sync") and `docs/decisions/0001-swiftdata-cloudkit.md`, with identity fields prepared per `docs/decisions/0010-cloudkit-ready-identity-and-lww.md`.
- Observation: `StoreBootstrap.productionConfiguration` leaves `cloudKitDatabase` at its default (`.automatic`). Sync stays off only because no container is provisioned. Enabling sync (provisioning a container, adding entitlements) is a one-way step that needs owner approval (`AGENTS.md`).
- Test-only scratch stores explicitly use `cloudKitDatabase: .none` (`drinkpulse/Domain/Persistence/CurrentSchemaDigest.swift`).

## Environment Configuration

**Required env vars:**
- None

**Secrets location:**
- Not applicable. No secrets, API keys or tokens exist in the repository. Do not add them.

**Repository files that contain personal data (not read by this analysis):**
- Root-level backup and export files `drinkpulse-backup-2026-06-12.json`, `drinkpulse-backup-2026-12-05.json` and `drinkcontrol.csv` contain health-related personal data. Keep them out of commits and exports.

## Webhooks & Callbacks

**Incoming:**
- None

**Outgoing:**
- None

## Privacy Manifest

- `drinkpulse/PrivacyInfo.xcprivacy`: `NSPrivacyTracking` false, no tracking domains, no collected data types, two required-reason API categories (UserDefaults `CA92.1`, file timestamp `DDA9.1`)
- Any new network call, SDK or collected data type requires updating this manifest and owner approval

---

*Integration audit: 2026-12-13*
