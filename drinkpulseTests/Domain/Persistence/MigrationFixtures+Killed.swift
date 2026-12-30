import Foundation
import SwiftData
@testable import drinkpulse

/// TEST TARGET ONLY. The shipped schemas and stages, except that the first stage (V1 to V2) stops
/// in `didMigrate`, after SwiftData rewrote the store and before the rows get their own uuids.
/// Before it throws, it copies the whole store directory (store, sidecars, state file, backup)
/// into `KilledProcessImage.folderName`: what a process killed at this moment leaves on disk.
/// The throw itself would run the rollback, which a killed process never does.
enum KilledFirstMigrationPlan: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] { MigrationPlan.schemas }

    nonisolated static var stages: [MigrationStage] {
        [v1ToV2, MigrationPlan.v2ToV3, MigrationPlan.v3ToV4, MigrationPlan.v4ToV5,
         MigrationPlan.v5ToV6, MigrationPlan.v6ToV7]
    }

    nonisolated static let v1ToV2 = MigrationStage.custom(
        fromVersion: SchemaV1.self, toVersion: SchemaV2.self, willMigrate: nil,
        didMigrate: { context in
            guard let storeURL = context.container.configurations.first?.url else { throw KilledProcessImage.NoStoreURL() }
            try KilledProcessImage.capture(directory: storeURL.deletingLastPathComponent())
            throw ThrowingStageError()
        }
    )
}

/// TEST TARGET ONLY. The same for the second stage (V2 to V3), before `creationDate` is filled in.
enum KilledSecondMigrationPlan: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] { MigrationPlan.schemas }

    nonisolated static var stages: [MigrationStage] {
        [MigrationPlan.v1ToV2, v2ToV3, MigrationPlan.v3ToV4, MigrationPlan.v4ToV5,
         MigrationPlan.v5ToV6, MigrationPlan.v6ToV7]
    }

    nonisolated static let v2ToV3 = MigrationStage.custom(
        fromVersion: SchemaV2.self, toVersion: SchemaV3.self, willMigrate: nil,
        didMigrate: { context in
            guard let storeURL = context.container.configurations.first?.url else { throw KilledProcessImage.NoStoreURL() }
            try KilledProcessImage.capture(directory: storeURL.deletingLastPathComponent())
            throw ThrowingStageError()
        }
    )
}

nonisolated enum KilledProcessImage {
    struct NoStoreURL: Error {}

    static let folderName = "killed-process-image"

    static func capture(directory: URL) throws {
        let image = directory.appendingPathComponent(folderName, isDirectory: true)
        try FileManager.default.createDirectory(at: image, withIntermediateDirectories: false)
        for name in try FileManager.default.contentsOfDirectory(atPath: directory.path) where name != folderName {
            try FileManager.default.copyItem(
                at: directory.appendingPathComponent(name), to: image.appendingPathComponent(name)
            )
        }
    }
}
