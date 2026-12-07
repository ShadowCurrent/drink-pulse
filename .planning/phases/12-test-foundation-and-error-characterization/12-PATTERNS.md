# Phase 12: Test foundation and error characterization - Pattern Map

**Mapped:** 2026-12-07
**Files analyzed:** 13 new (+1 modified, +1 phase doc), 0 production files
**Analogs found:** 11 / 13 (2 have no in-repo analog; use RESEARCH.md Patterns 1-3)

All analog paths verified tracked (`git ls-files drinkpulseTests/Domain/Persistence` lists 15 files). All new files go in `drinkpulseTests/Domain/Persistence/` (target is a PBXFileSystemSynchronizedRootGroup: no pbxproj edit). Swift Testing, `@MainActor struct` suites, 300-line cap. Phase touches nothing under `drinkpulse/`.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| `StoreMetadataReader.swift` | test-support utility (SQLite3 read-only) | file-I/O | none in repo | no analog (RESEARCH Pattern 2) |
| `StoreFailureFixture.swift` (+`+Seeding.swift`) | test-support fixture builder | file-I/O | `MigrationFixtures.swift` + `StoreBootstrapTests.swift:35-57` | role-match |
| `SchemaV99+TestOnly.swift` | test-only VersionedSchema | transform | `drinkpulse/Domain/Persistence/Schemas/SchemaV5.swift` | role-match |
| `StoreErrorShapeTests.swift` | test (parameterized characterization) | request-response (open -> error) | `StoreBootstrapTests.swift` | role-match |
| `StoreFailureFixtureTests.swift` | test | file-I/O | `StoreBootstrapTests.swift` | role-match |
| `SchemaFingerprint.swift` | test-support utility | transform | `MigrationV4ToV5Tests.swift:52-58` (Schema API use) | partial; RESEARCH Pattern 1 |
| `GoldenSchemaTable.swift` (split per version if >300) | test constants | transform | none | no analog |
| `SchemaGoldenHashTests.swift` | test | transform | `MigrationV4ToV5Tests.swift` | role-match |
| `MigrationPlanTests.swift` | test | transform | `MigrationV4ToV5Tests.swift` | role-match |
| `MigrationFixtures+V5.swift` | test fixture | CRUD seed | `MigrationFixtures+V4.swift` | exact |
| `MigrationPropertyCoverage.swift` (registry) | test-support | transform | `MigrationFixtureValues.swift` | role-match |
| `MigrationPropertyCoverageTests.swift` | test | CRUD (seed, reopen, assert) | `MigrationV4ToV5Tests.swift` | exact |
| `StoreBootstrapTests.swift` (modify, G3 test lines 35-57) | test | file-I/O | itself | exact |
| `12-ERROR-SHAPES.md` | phase doc | n/a | RESEARCH.md "Measured Behaviour" tables | n/a |

## Pattern Assignments

### `MigrationFixtures+V5.swift` (fixture, seed)

**Analog:** `MigrationFixtures+V4.swift` (lines 1-106).

Header/extension pattern (lines 1-22, 45-49): `@testable import drinkpulse`, `extension MigrationFixtures`, expectation struct (`V4Expectation`), `static func seedV4Store(at:) throws -> V4Expectation`.
```swift
let schema = Schema(versionedSchema: SchemaV4.self)
let container = try ModelContainer(
    for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]
)
let context = container.mainContext
...
context.insert(profile); context.insert(template)
context.insert(makeEvent(exp.linked, linkedTo: template, healthKitUUID: exp.linkedHealthKitUUID))
context.insert(makeEvent(exp.plain, linkedTo: nil, healthKitUUID: nil))
try context.save()
return exp
```
Two events: one with every optional set, one with none (lines 101-102). Reuse `legacyProfileValues`, `legacyTemplateValues`, `legacyLinkedEventValues`, `legacyPlainEventValues`, `LegacyEventExpectation` from `MigrationFixtures+LegacyV2V3.swift`.
V5 differences: V5 types are the LIVE classes (`SchemaV5.models` = live `DrinkTemplate/ConsumptionEvent/UserProfile`), so `ConsumptionEvent` has no `init()` (needs `volumeMl, abv, category, icon`; ConsumptionEvent.swift:36-49). Keep seeding behind one function and add a one-line comment naming the Phase 17 retarget (Pitfall 6). Container must be released on return (local scope), same as V1-V4. Seed through `Schema(versionedSchema: SchemaV5.self)`.

### `MigrationPropertyCoverageTests.swift` / `MigrationPlanTests.swift` (test)

**Analog:** `MigrationV4ToV5Tests.swift`.

Suite skeleton + reopen under plan (lines 1-25):
```swift
@MainActor
struct MigrationV4ToV5Tests {
    @Test func v4Store_migratesToV5_... () throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV4Store(at: url)
        let schema = MigrationFixtures.liveSchema()
        let (container, didRecover) = try StoreBootstrap.makeContainerReportingRecovery(
            schema: schema, configuration: MigrationFixtures.liveConfiguration(at: url), recoveryRoot: nil
        )
        #expect(!didRecover)
```
Per-record assertions (lines 27-49): `#require(try context.fetch(...).first)`, `events.first { $0.uuid == expected.uuid }`, `ProfileValues(profile) == seeded.profile`, `EventValues(live) == expected.values`, link checks `linked.template?.uuid`. Schema API use for coverage guard (lines 52-58):
```swift
let v4 = try #require(Schema(versionedSchema: SchemaV4.self).entitiesByName["UserProfile"])
#expect(v4.storedPropertiesByName["dateOfBirth"] != nil)
```
Use `storedPropertiesByName` / `entitiesByName` for the D-08 both-direction key-set check. Plan tests iterate `MigrationPlan.schemas` / `.stages` (MigrationPlan.swift:8-14; `MigrationStage` enum, switch + `ObjectIdentifier` for from/to). Existing `MigrationChainV1Tests`, `MigrationChainV2V3Tests` stay as V1-V3 coverage.

### `StoreFailureFixture.swift` (builder)

**Analogs:** `MigrationFixtures.swift` (temp dir + cleanup) and `StoreBootstrapTests.swift:35-57` (chmod).

Temp URL/cleanup (MigrationFixtures.swift:22-35):
```swift
static func makeTempStoreURL() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathExtension("sqlite")
}
static func removeStoreFiles(at url: URL) {
    for suffix in ["", "-wal", "-shm"] { ... try? fm.removeItem(at: file) }
}
```
chmod with restore (StoreBootstrapTests.swift:45-50):
```swift
try fm.setAttributes([.posixPermissions: 0o000], ofItemAtPath: url.path)
defer { try? fm.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path) ... }
```
Builder differs: use one UUID directory per fixture (not a bare temp file), closure-based `with(_:_:)` that restores `0o755` dir and `0o644` files before `removeItem` (RESEARCH Pattern 4). Seed valid stores via `Schema(versionedSchema: SchemaV5.self)` + `ModelContainer(for:configurations:)` (as in MigrationFixtures+V4.swift:45-49). `mainWithoutWal` must wrap the copy in `withExtendedLifetime(container)` and `#require` source `-wal` size > 0.
G3 test: migrate its setup onto the builder (`.unreadable`) or match it; do not rewrite its behavior (Phase 14). Note it uses `makeContainerReportingRecovery`; leave as is.

### `StoreErrorShapeTests.swift` (characterization)

**Analog:** `StoreBootstrapTests.swift` (suite shape: `@MainActor struct`, `@Test`, `try #require`). Use `@Test(arguments: StoreFailureCategory.allCases)`.
**Critical:** open with a raw `ModelContainer(for: schema, migrationPlan: MigrationPlan.self, configurations: [config])` (copy the exact call from StoreBootstrap.swift:44), NOT `makeContainerReportingRecovery` (which catches, recovers and moves files aside, StoreBootstrap.swift:38-50). Use hard-pin assertion shape from RESEARCH "Code Examples" (`~=`, domain `SwiftData.SwiftDataError`, code 1, empty userInfo, no `NSUnderlyingErrorKey`); never assert on `String(describing: error)`. Expected outcomes: RESEARCH "Measured Behaviour" table rows 1-8.

### `SchemaV99+TestOnly.swift`

**Analog:** `drinkpulse/Domain/Persistence/Schemas/SchemaV5.swift:4-13`:
```swift
enum SchemaV5: VersionedSchema {
    nonisolated static var versionIdentifier: Schema.Version { Schema.Version(5, 0, 0) }
    nonisolated static var models: [any PersistentModel.Type] { [DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self] }
}
```
V99: `Schema.Version(99, 0, 0)`, nested `@Model` classes shaped as V5 plus one stored property (nested-snapshot style per SchemaV1-V4; see `SchemaV4.swift` for the nested `@Model` layout, CloudKit-safe defaults on every property). Write the store through an unversioned `Schema(SchemaV99.models)`. Keep strictly in `drinkpulseTests`.

### `SchemaGoldenHashTests.swift`, `SchemaFingerprint.swift`, `StoreMetadataReader.swift`, `GoldenSchemaTable.swift`

No close analog. Use RESEARCH.md Pattern 1 (structural text), Pattern 2 (`Z_METADATA` reader, `SQLITE_OPEN_READONLY`, every rc checked, `as?` guards, no force unwrap), Pattern 3 (three-way verdict as pure `evaluate(golden:fresh:) -> Verdict` so negative tests inject altered rows). Suite shape from `MigrationV4ToV5Tests`. Containers for the store fingerprint: `Schema(versionedSchema: SchemaVn.self)`, read metadata while container alive, temp URL from `MigrationFixtures.makeTempStoreURL()`/`removeStoreFiles`.

## Shared Patterns

### Test suite shape
**Source:** `MigrationV4ToV5Tests.swift:6-9`: `import Testing/Foundation/SwiftData`, `@testable import drinkpulse`, `@MainActor struct XTests`, `@Test func behaviour_underCondition()`.
**Apply to:** all new test files. Test names describe behaviour.

### Temp store lifecycle
**Source:** `MigrationFixtures.makeTempStoreURL()` / `removeStoreFiles(at:)`, used with `defer`.
**Apply to:** all tests creating a store outside the failure builder.

### Seed-through-frozen-schema, release, reopen under plan
**Source:** `MigrationFixtures+V4.swift:45-104` plus `MigrationFixtures.liveSchema()/liveConfiguration(at:)` (MigrationFixtures.swift:37-43).
**Apply to:** V5 fixture, `SchemaV99` writer, golden store-fingerprint containers.

### Plain-value comparison
**Source:** `MigrationFixtureValues.swift` (`ProfileValues`, `TemplateValues`, `EventValues`, each with `init(_ model)` and `Equatable`).
**Apply to:** coverage tests; extend only if a V5 property is not covered.

### Privacy
No `print`/Logger of paths or error descriptions; synthetic values only; no committed `.sqlite` binaries; no Core Data types (D-01).

## No Analog Found

| File | Role | Reason |
|---|---|---|
| `StoreMetadataReader.swift` | SQLite3 reader | no `import SQLite3` in repo; follow RESEARCH Pattern 2 |
| `SchemaFingerprint.swift` | canonical schema text | no existing fingerprinting; RESEARCH Pattern 1 |
| `GoldenSchemaTable.swift` | golden constants | generated by first run, pasted (D-05); split per version range if >300 lines |
| `12-ERROR-SHAPES.md` | doc | write from pinned results; append OS/simulator/date header |

## Metadata

**Analog search scope:** `drinkpulseTests/Domain/Persistence/`, `drinkpulse/Domain/Persistence/` (+ Schemas)
**Files read:** MigrationFixtures.swift, +V4, MigrationFixtureValues (head), MigrationV4ToV5Tests, MigrationSweepTests (head), StoreBootstrapTests (head), MigrationPlan (head), SchemaV5, StoreBootstrap (open call)
**Extraction date:** 2026-12-07
