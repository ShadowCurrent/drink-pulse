import Foundation
import SwiftData
import OSLog

private nonisolated let migrationLog = Logger(subsystem: "com.drinkpulse.app", category: "migration")

enum MigrationPlan: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self, SchemaV5.self, SchemaV6.self,
         SchemaV7.self]
    }

    nonisolated static var stages: [MigrationStage] {
        [v1ToV2, v2ToV3, v3ToV4, v4ToV5, v5ToV6, v6ToV7]
    }

    /// Whether the last stage is `.custom` (see `StoreOpenEnvironment.lastStageIsCustom`).
    nonisolated static var lastStageIsCustom: Bool { isCustom(stages.last) }

    nonisolated static func isCustom(_ stage: MigrationStage?) -> Bool {
        guard let stage, case .custom = stage else { return false }
        return true
    }

    nonisolated static let v1ToV2 = MigrationStage.custom(
        fromVersion: SchemaV1.self,
        toVersion: SchemaV2.self,
        willMigrate: nil,
        didMigrate: { context in
            let events = try context.fetch(FetchDescriptor<SchemaV2.ConsumptionEvent>())
            for event in events {
                event.uuid = UUID()
                event.modifiedDate = event.timestamp
            }
            let templates = try context.fetch(FetchDescriptor<SchemaV2.DrinkTemplate>())
            for template in templates {
                template.uuid = UUID()
                template.modifiedDate = .now
            }
            let profiles = try context.fetch(FetchDescriptor<SchemaV2.UserProfile>())
            for profile in profiles {
                profile.modifiedDate = .now
            }
            try context.save()
            migrationLog.info(
                "Migrated V1→V2: identity/clock on \(events.count, privacy: .public) events, \(templates.count, privacy: .public) templates"
            )
        }
    )

    nonisolated static let v2ToV3 = MigrationStage.custom(
        fromVersion: SchemaV2.self,
        toVersion: SchemaV3.self,
        willMigrate: nil,
        didMigrate: { context in
            let events = try context.fetch(FetchDescriptor<SchemaV3.ConsumptionEvent>())
            for event in events {
                event.creationDate = event.consumptionDate
            }
            try context.save()
            migrationLog.info(
                "Migrated V2→V3: backfilled creationDate on \(events.count, privacy: .public) events"
            )
        }
    )

    nonisolated static let v3ToV4 = MigrationStage.lightweight(
        fromVersion: SchemaV3.self,
        toVersion: SchemaV4.self
    )

    /// Drops the stored date of birth (quick 261127-l7y). Removing an attribute is a change
    /// lightweight migration can infer, so no custom stage is needed.
    nonisolated static let v4ToV5 = MigrationStage.lightweight(
        fromVersion: SchemaV4.self,
        toVersion: SchemaV5.self
    )

    /// Adds the time zone of a drink (plan 0055). SwiftData fills existing rows with the default of the
    /// property. Apple does not document that, so `MigrationV5ToV6Tests` pins it. Not a custom stage: a
    /// process killed in its `didMigrate` would leave drinks without a zone that nothing fills (ADR 0021).
    nonisolated static let v5ToV6 = MigrationStage.lightweight(
        fromVersion: SchemaV5.self,
        toVersion: SchemaV6.self
    )

    /// Adds the drink list to the profile, adds price and notes to the template, drops the unused
    /// `isFavorite` and `colorHex`, and makes `DrinkTemplate.events` optional (plan 0057). Existing rows
    /// get the property defaults and keep their links; `MigrationV6ToV7Tests` pins both. Not a custom
    /// stage, for the reason given at `v5ToV6`.
    nonisolated static let v6ToV7 = MigrationStage.lightweight(
        fromVersion: SchemaV6.self,
        toVersion: SchemaV7.self
    )
}
