import Foundation
import SwiftData
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The `Z_METADATA` digest of a store at a given schema, read from a throwaway store created in a
/// scratch folder and removed again. No digest table is hardcoded and no Core Data type is used.
/// The cost is one empty store. Two callers: the completed-migration guard (plan 14-04, current
/// schema), only after a failed open with an active journal; and `RecoveredCopyReader` (plan
/// 15-01, first schema), once per read of a recovered copy.
///
/// Apple source (Xcode DocumentationSearch, 2026-12-12): `ModelConfiguration.init(_:schema:url:
/// allowsSave:cloudKitDatabase:)`; `cloudKitDatabase: .none` keeps the scratch store out of sync.
nonisolated enum CurrentSchemaDigest {

    static func read(schema: Schema, scratchRoot: URL = FileManager.default.temporaryDirectory) -> String? {
        let folder = scratchRoot.appendingPathComponent("schema-digest-\(PreMigrationBackup.shortID())", isDirectory: true)
        defer {
            do { try FileManager.default.removeItem(at: folder) } catch { log.error("Schema digest scratch removal failed") }
        }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent("Current.sqlite")
            return try autoreleasepool {
                let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
                let container = try ModelContainer(for: schema, configurations: [configuration])
                return withExtendedLifetime(container) { QuiescentStoreReader.digest(at: url) }
            }
        } catch {
            log.error("Schema digest scratch store failed")
            return nil
        }
    }
}
