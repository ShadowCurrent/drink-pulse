import Foundation
import SwiftData
@testable import drinkpulse

/// Plan 14-04: every test that opens a store through the coordinator passes private backup and
/// recovery roots next to its store, so no test writes into the host app's Application Support and
/// parallel tests never share the single-latest backup folder.
extension StoreBootstrap {

    /// `<store path>.roots/PreMigrationBackups` and `<store path>.roots/RecoveredStores`.
    static func testRoots(for storeURL: URL) -> (backup: URL, recovery: URL) {
        let base = URL(fileURLWithPath: storeURL.path + ".roots", isDirectory: true)
        return (
            base.appendingPathComponent("PreMigrationBackups", isDirectory: true),
            base.appendingPathComponent("RecoveredStores", isDirectory: true)
        )
    }

    /// Opens a store where it lies, through the production coordinator and without a placement.
    @MainActor
    static func makeContainer(
        schema: Schema,
        configuration: ModelConfiguration,
        protectedData: any ProtectedDataProviding = SystemProtectedData(),
        backupRoot: URL,
        recoveryRoot: URL
    ) throws -> ModelContainer {
        try StoreOpenCoordinator(env: .production(
            schema: schema, configuration: configuration, protectedData: protectedData,
            backupRoot: backupRoot, recoveryRoot: recoveryRoot, holdsExclusiveAccess: true
        )).open()
    }

    @MainActor
    static func makeTestContainer(
        schema: Schema,
        configuration: ModelConfiguration,
        protectedData: any ProtectedDataProviding = SystemProtectedData()
    ) throws -> ModelContainer {
        let roots = testRoots(for: configuration.url)
        return try makeContainer(
            schema: schema, configuration: configuration, protectedData: protectedData,
            backupRoot: roots.backup, recoveryRoot: roots.recovery
        )
    }
}
