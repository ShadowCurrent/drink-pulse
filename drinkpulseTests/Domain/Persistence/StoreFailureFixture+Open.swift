import Foundation
import SwiftData
@testable import drinkpulse

// Opens a fixture the way the app does, without the recovery branch: the recovering bootstrap
// helper would move the fixture's files aside, so it is never used here.
extension StoreFailureFixture {

    enum OpenOutcome {
        /// The container opened; `eventCount` is the `ConsumptionEvent` count in its main context.
        case opened(eventCount: Int)
        /// Opening (or the first fetch) threw this error.
        case threw(any Error)
    }

    /// Opens `fixture` with the production call: the unversioned live `Schema` plus
    /// `MigrationPlan`, exactly as `StoreBootstrap` opens the real store. Never moves files.
    ///
    /// Exception: `unknownModelVersion` opens its V5 store with `Schema(versionedSchema:
    /// SchemaV4.self)` and the test-only `PlanV1toV4`, a plan that does not know V5 (RESEARCH
    /// row 6a).
    static func open(_ fixture: Fixture) -> OpenOutcome {
        do {
            if fixture.category == .unknownModelVersion {
                let schema = Schema(versionedSchema: SchemaV4.self)
                let configuration = ModelConfiguration(schema: schema, url: fixture.storeURL)
                let container = try ModelContainer(
                    for: schema, migrationPlan: PlanV1toV4.self, configurations: [configuration]
                )
                return .opened(eventCount: try container.mainContext.fetchCount(FetchDescriptor<SchemaV4.ConsumptionEvent>()))
            }
            let schema = MigrationFixtures.liveSchema()
            let configuration = ModelConfiguration(schema: schema, url: fixture.storeURL)
            let container = try ModelContainer(
                for: schema, migrationPlan: MigrationPlan.self, configurations: [configuration]
            )
            return .opened(eventCount: try container.mainContext.fetchCount(FetchDescriptor<ConsumptionEvent>()))
        } catch {
            return .threw(error)
        }
    }
}

/// TEST TARGET ONLY. The shipped plan without its last version: schemas V1 to V4 and the stages
/// between them, reused from `MigrationPlan`. A V5 store opened through it is a store whose
/// version the plan does not know. Never move this type under `drinkpulse/`.
enum PlanV1toV4: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self]
    }

    nonisolated static var stages: [MigrationStage] {
        [MigrationPlan.v1ToV2, MigrationPlan.v2ToV3, MigrationPlan.v3ToV4]
    }
}
