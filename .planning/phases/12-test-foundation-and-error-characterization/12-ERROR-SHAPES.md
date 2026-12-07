# Phase 12: Store error shapes (Phase 14 classifier reference)

**Source of truth:** the tests in drinkpulseTests/Domain/Persistence/ (suite StoreErrorShapeTests, including its StoreErrorShapeTests+Variants.swift extension file, and suite StoreProbeCharacterizationTests). This table mirrors them for Phase 14 planners; update both together.

- **OS:** iOS 27.2 (simulator runtime)
- **Simulator:** iPhone 18 Pro
- **Xcode:** 27.2 (27B52)
- **Measured:** 2026-12-07, through Xcode MCP `RunSomeTests`, confirmed in the xcresult
- **Failure message on drift:** `error shape changed for <category>: review the Phase 14 classifier`

Privacy: only the case name, bridged domain, code, `userInfo` emptiness and underlying-error presence are recorded. No error description and no file path appears here or in the test messages.

## Open-path error shapes (D-10, D-13)

Open path names the schema and plan the test passed to `ModelContainer(for:migrationPlan:configurations:)`. "Production" is the call `StoreBootstrap` makes: the unversioned live `Schema` plus `MigrationPlan`.

| Category | Fixture recipe | Open path | Outcome | Domain | Code | userInfo | Underlying error | Device status |
|----------|----------------|-----------|---------|--------|------|----------|------------------|---------------|
| garbage | 4096 deterministic bytes (`i % 251`) as the store file, no sidecars | production: unversioned live Schema + MigrationPlan | throws `loadIssueModelContainer` | SwiftData.SwiftDataError | 1 | empty | none | simulator-verified |

Every throwing row also asserts that none of the other known cases (`loadIssueModelContainer`, `unknownDataStoreSchema`, `backwardMigration`, `unknownSchema`) matches the error.
