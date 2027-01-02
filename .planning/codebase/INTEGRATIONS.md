---
last_mapped_commit: a0527f75b958c60e50f06b7512ea32a703991bc7
last_mapped_at: 2026-12-25
---
# External Integrations

**Analysis Date:** 2026-12-25

The app has no backend and makes no network request: `drinkpulse/` contains no `URLSession`, `Network` or CloudKit code. All integrations are Apple system frameworks on the device.

## APIs & External Services

**Apple Health (HealthKit):**
- Writes logged drinks as `numberOfAlcoholicBeverages` samples. Reads only to find the app's own samples.
  - Client: `drinkpulse/Services/HealthKitAdapter.swift`, the only file that imports HealthKit, behind the `HealthWriting` protocol (`drinkpulse/Services/HealthWriting.swift`).
  - Orchestration: `drinkpulse/Services/HealthService.swift`, injected through `\.healthService` (`drinkpulse/Services/HealthServiceEnvironment.swift`).
  - Auth: system permission sheet for share and read of that one type; entitlement `com.apple.developer.healthkit` in `drinkpulse/drinkpulse.entitlements`; usage texts in `drinkpulse/Info.plist`.
- Value: `pureAlcoholGrams / 14.0` as a count. The divisor is fixed and does not follow the user's guideline or display unit.
- Identity: each sample carries metadata `dp_event_uuid`. Before a write, update or removal, the service looks the sample up by this key. `ConsumptionEvent.healthKitUUID` is a device-local cache and only a fallback; it is not exported.
- Ordering: operations are serialized per event uuid (`runSerial`). An update deletes the old sample and writes a new one. A 0 % drink gets no sample.
- Failure policy: single writes are best-effort; errors are logged and never block the log entry. The bulk removal in Delete All Data reports failures to the user (`HealthBulkRemoval`).
- Call sites: use `HealthWriteHooks.write/update/remove` (`drinkpulse/Services/HealthWriteHooks.swift`), which respects the `dp_health_write_enabled` setting. Current callers:
  - `drinkpulse/Features/AddDrink/DrinkDetailInputView+Logic.swift`
  - `drinkpulse/Features/History/EditEventView+Actions.swift`
  - `drinkpulse/Features/History/EventActions.swift`
- Bulk paths: backfill from `drinkpulse/Features/Settings/Components/HealthSection.swift` and `drinkpulse/Features/Recovery/RecoveredDataModel+Health.swift`; removal of all samples from `drinkpulse/Features/Settings/DeleteAllData.swift`, which suspends writes first.

**Local notifications (UserNotifications):**
- No push notifications: there is no APNs entitlement or registration.
- Protocol: `NotificationScheduling` in `drinkpulse/Services/NotificationScheduling.swift`, which `UNUserNotificationCenter` conforms to.

| Notification | Service | Identifier | Schedule |
|--------------|---------|------------|----------|
| Log reminder | `drinkpulse/Services/ReminderService.swift` | `dp.daily.log.reminder`, or with suffix `.1` to `.7` per weekday | User-set time, default 21:00 |
| Weekly summary | `drinkpulse/Services/WeeklySummaryService.swift` | `dp.weekly.summary` | First weekday of the calendar, 09:00 |

- Both are repeating calendar triggers and request `.alert` and `.sound`. `drinkpulse/Features/Shell/RootShellView.swift` reschedules both when the app becomes active.
- Use `ReminderService.shared`: its race check compares counters of one instance.
- Keep notification text free of health data. The weekly body is one neutral text because it can appear on the lock screen.

**Hand-offs to other apps (`openURL`):**
- `drinkpulse/Features/Shell/SupportLinks.swift` builds a `mailto:` URL and an App Store link for the startup error screen (`drinkpulse/Features/Shell/StartupErrorView.swift`).
- Both are unfinished for release: the support address is the placeholder `support@example.invalid`, and `appStoreID` is `nil`, so `updateURL` is `nil`.

**Pasteboard and share sheet:**
- `drinkpulse/Services/PasteboardService.swift` writes text to `UIPasteboard.general`.
- `StartupErrorView` shares the diagnostics text with `ShareLink`. Both need a user action.

## Data Storage

**Databases:**
- SwiftData on a local SQLite store in the App Group, at `Store/default.store` (ADR-0025).
  - Models: `drinkpulse/Domain/ConsumptionEvent.swift`, `drinkpulse/Domain/DrinkTemplate.swift`, `drinkpulse/Domain/UserProfile.swift`. The current schema is `SchemaV7`.
  - Open path: `drinkpulse/drinkpulseApp.swift` calls `StoreOpenPipeline`, which decides the place, moves an old store, takes the lock and runs `StoreOpenCoordinator` (`drinkpulse/Domain/Persistence/`). The coordinator backs up the store before a pending migration and handles a failed open. Always open the production store this way.
  - Failure: the open throws only `StartupError`, shown by `StartupErrorView`.

**CloudKit sync: off.**
- `drinkpulse/drinkpulse.entitlements` has no iCloud entitlement.
- `StoreBootstrap.cloudKitContainerID` (`iCloud.com.drinkpulse.app`) is declared but not referenced anywhere.
- Caution: `StoreBootstrap.productionConfiguration` passes `cloudKitDatabase: .automatic`. Per Apple's SwiftData documentation, `.automatic` syncs with the first container in the app's entitlements. Adding an iCloud container entitlement would therefore turn sync on with no code change. Treat that entitlement as the switch, and ask the owner first.
- Scratch and recovery stores and the widget pass `.none` explicitly (`CurrentSchemaDigest.swift`, `Recovery/RecoveredCopyReader.swift`, `drinkpulse/Domain/Widget/DrinksByDayReader.swift`). Do the same for any new secondary store.
- Schema readiness: there is no unique attribute, and stored properties have defaults or are optional. All relationships are optional since `SchemaV7`, as Apple's documentation requires for CloudKit; `MigrationV6ToV7Tests` pins it.

**File Storage:**
- Local files in the app container and the App Group only.

| Data | Location | Code |
|------|----------|------|
| Backups before a migration | Application Support, `PreMigrationBackups/` | `drinkpulse/Domain/Persistence/PreMigrationBackup.swift` |
| Stores set aside after a failed migration | Application Support, `RecoveredStores/` | `drinkpulse/Domain/Persistence/StoreBootstrap.swift` |
| Receipt of the move into the App Group | Application Support, `store-move.json` | `drinkpulse/Domain/Persistence/Move/StoreMoveReceipt.swift` |
| Store state journal | File named after the store with `.state.json` | `drinkpulse/Domain/Persistence/StoreStateFile.swift` |

- `drinkpulse/Domain/Persistence/FileProtection.swift` copies the live store's data-protection class to copied files. Use it for every new copy of the store.
- `drinkpulse/Services/ProtectedDataService.swift` reports whether protected data is readable (device unlocked).
- `drinkpulse/Services/StorageCapacityService.swift` reports free space.

**File import and export (user-started, system file panels):**
- DrinkPulse JSON backup: `drinkpulse/Domain/DataTransfer/BackupExport.swift` and `DataImporter.swift`. Writes format version 2 and reads versions 1 and 2. Dates are ISO 8601.
- DrinkControl CSV import, semicolon-separated: `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift`.
- Raw store copy: `drinkpulse/Domain/Persistence/StoreCopyExport.swift`.
- Panels: `fileImporter` and `fileExporter` in `drinkpulse/Features/Settings/Components/DataSection.swift`, `drinkpulse/Features/Recovery/RecoveredDataView.swift` and `StartupErrorView.swift`.

**Preferences:**
- `UserDefaults.standard`, keys in `drinkpulse/DesignSystem/AppStorageKeys.swift`. Not in the App Group.

**App Group `group.com.haniewicz.drinkpulse`:**
- The store in `Store/`, `store.lock` and `store-ready.json` (ADR-0025). The Drinks by Day widget reads the store under a shared lock and never writes to it.
- `widget-summary.json`, written by `drinkpulse/Services/WidgetSummaryService.swift` and read by the Today widget.

**Caching:**
- None beyond in-memory caches.

## Authentication & Identity

**Auth Provider:**
- None. The app has no accounts, sign-in, Keychain use or biometric lock.

## Monitoring & Observability

**Error Tracking:**
- None. Analytics, crash reporters and attribution SDKs are not allowed. `drinkpulse/PrivacyInfo.xcprivacy` declares no tracking and no collected data. It lists three categories of required-reason APIs: UserDefaults (`CA92.1`), file timestamps (`C617.1`) and disk space (`E174.1`, and `7D9E.1` for what the startup diagnostics derive from the free space). Update it when code starts to use another one. The widget extension uses none, so it has no manifest; Apple asks for one in each bundle whose own code does.

**Logs:**
- `os.Logger`, subsystem `com.drinkpulse.app`, one category per area (for example `persistence`, `migration`, `HealthService`).
- `drinkpulse/Diagnostics/ViewLoadLogger.swift` logs view load times; its logger is Debug only.
- Users can send startup diagnostics themselves; the text is built in `drinkpulse/Domain/Persistence/StartupDiagnostics+Text.swift`.

## CI/CD & Deployment

**Hosting:**
- Not applicable (on-device app). Not yet released on the App Store according to `README.md`.

**CI Pipeline:**
- None in the repo: no `.github/` folder or other CI configuration was found. Builds and tests run locally through Xcode or `xcodebuild`.

## Environment Configuration

**Required env vars:**
- None for the app. The CLI commands in `AGENTS.md` use a local `LOCAL_IOS_27_UDID` shell variable to select a simulator.

**Secrets location:**
- None needed. Personal export files (`drinkcontrol.csv`, `drinkpulse-backup-*.json`) can be present in the repo root; `.gitignore` excludes them. Never read them into docs or commit them.

## Webhooks & Callbacks

**Incoming:**
- No webhooks, registered URL schemes or universal links. The only App Intent configures the Drinks by Day widget (`DrinkPulseWidgets/DrinksByDayIntent.swift`) and is not discoverable.
- The Today widget (`DrinkPulseWidgets/`) opens `drinkpulse://add-drink`, which only the app's own widget can do. `RootShellView` handles it.
- Notification taps arrive in `drinkpulse/Services/NotificationActionHandler.swift`. It sets a pending flag in `UserDefaults` for a cold launch and posts an in-app `Notification` for a running app. The reminder opens Add Drink; the weekly summary opens Insights. `drinkpulse/drinkpulseApp.swift` assigns the delegate in `init()`; keep it there so a cold-launch tap is not lost.

**Outgoing:**
- None.

## Test Doubles for Integrations

- With `-dp_uitest`, the app uses `drinkpulse/Services/UITestHealthStore.swift`, `drinkpulse/Services/UITestNotificationCenter.swift` and an in-memory store instead of the system services.
- Unit tests use fakes in `drinkpulseTests/Services/`: `FakeHealthStore.swift`, `SlowHealthStore.swift`, `SlowNotificationCenter.swift`, `FakePasteboard.swift`, `FakeProtectedData.swift`, `FakeStorageCapacity.swift`.
- For a new system capability, add a protocol and adapter in `drinkpulse/Services/` and a fake in `drinkpulseTests/Services/`.

---

*Integration audit: 2026-12-25*
