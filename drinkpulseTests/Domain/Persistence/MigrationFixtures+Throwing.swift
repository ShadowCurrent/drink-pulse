import Foundation
import SwiftData
@testable import drinkpulse

/// The error a throwing test stage raises. Carries no user data.
struct ThrowingStageError: Error {}

/// TEST TARGET ONLY (plan 14-05). The shipped schemas and stages, except that the last stage
/// (V6 to V7) is a custom stage whose `willMigrate` throws before any save. Built from
/// `MigrationStage.custom(fromVersion:toVersion:willMigrate:didMigrate:)` (SwiftData,
/// DocumentationSearch 2026-12-13). No shipped `VersionedSchema` is touched.
enum ThrowingWillMigratePlan: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] { MigrationPlan.schemas }

    nonisolated static var stages: [MigrationStage] {
        [MigrationPlan.v1ToV2, MigrationPlan.v2ToV3, MigrationPlan.v3ToV4,
         MigrationPlan.v4ToV5, MigrationPlan.v5ToV6, v6ToV7]
    }

    nonisolated static let v6ToV7 = MigrationStage.custom(
        fromVersion: SchemaV6.self,
        toVersion: SchemaV7.self,
        willMigrate: { _ in throw ThrowingStageError() },
        didMigrate: nil
    )
}

/// TEST TARGET ONLY (15-05 review). The first migration ends after SwiftData rewrote the store to
/// the V2 shape and before `didMigrate` gave the rows their uuids.
enum InterruptedFirstMigrationPlan: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    nonisolated static var stages: [MigrationStage] { [v1ToV2] }

    nonisolated static let v1ToV2 = MigrationStage.custom(
        fromVersion: SchemaV1.self, toVersion: SchemaV2.self, willMigrate: nil,
        didMigrate: { _ in throw ThrowingStageError() }
    )
}

/// TEST TARGET ONLY (plan 14-05). Like `ThrowingWillMigratePlan`, but the V6 to V7 stage throws
/// in `didMigrate`, after SwiftData rewrote the store to the V7 shape and a change was saved.
enum ThrowingDidMigratePlan: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] { MigrationPlan.schemas }

    nonisolated static var stages: [MigrationStage] {
        [MigrationPlan.v1ToV2, MigrationPlan.v2ToV3, MigrationPlan.v3ToV4,
         MigrationPlan.v4ToV5, MigrationPlan.v5ToV6, v6ToV7]
    }

    nonisolated static let v6ToV7 = MigrationStage.custom(
        fromVersion: SchemaV6.self,
        toVersion: SchemaV7.self,
        willMigrate: nil,
        didMigrate: { context in try saveChangeAndThrow(context) }
    )

    nonisolated static func saveChangeAndThrow(_ context: ModelContext) throws {
        let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        for event in events {
            event.modifiedDate = Date(timeIntervalSince1970: 2_000_000)
        }
        try context.save()
        throw ThrowingStageError()
    }
}
