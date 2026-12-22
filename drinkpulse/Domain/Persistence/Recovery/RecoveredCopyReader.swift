import Foundation
import SwiftData
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Why a recovered copy could not be read. The case name is the only detail that is logged.
nonisolated enum RecoveredCopyReadError: String, Error, Equatable {
    case notEnoughSpace, copyFailed, openFailed, versionUnreadable, fetchFailed
}

/// Reads one recovered copy into plain values (REC-08). The original files are only copied. The
/// copy is opened through the app's `MigrationPlan`, so a store of any shipped version can be
/// read; `ModelConfiguration(allowsSave: false)` cannot be used for that, because a pending
/// migration has to write.
///
/// Slow for a large store: call it off the main actor. A store that holds an enum value this app
/// does not know ends the process instead of throwing, so callers go through
/// `RecoveredCopyLoader`, which remembers an unfinished read.
///
/// Apple sources (Xcode DocumentationSearch, 2026-12-22): `ModelContainer.init(for:migrationPlan:
/// configurations:)`; `ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)` with
/// `.none`, which keeps the scratch store out of sync; "Syncing model data across a person's
/// devices" for `autoreleasepool` as the way to make sure a container is deallocated.
nonisolated enum RecoveredCopyReader {

    /// `available` is the free space; nil when it is unknown, which does not stop the read.
    /// `firstSchemaDigest` gets the scratch folder and is a parameter only for tests.
    static func read(
        storeURL: URL, scratchRoot: URL = .temporaryDirectory, available: Int64?, ops: StoreFileOps = .live,
        firstSchemaDigest: (URL) -> String? = Self.firstSchemaDigest(scratchRoot:)
    ) throws(RecoveredCopyReadError) -> RecoveredRecords {
        do throws(RecoveredCopyReadError) {
            let source = StoreFileSet(storeURL: storeURL)
            if case .insufficient = StoragePreflight.check(storeBytes: source.totalBytes(using: ops), available: available) {
                throw .notEnoughSpace
            }
            // Without a main file SwiftData would create an empty store in the scratch folder.
            guard ops.exists(storeURL) else { throw .copyFailed }
            let folder: URL
            do { folder = try RecoveredScratch.makeFolder(in: scratchRoot, ops: ops) } catch { throw .copyFailed }
            defer { RecoveredScratch.remove(folder, ops: ops) }
            let scratchURL = try copy(source, into: folder, ops: ops)
            return try autoreleasepool { () throws(RecoveredCopyReadError) in
                try records(at: scratchURL, firstSchemaDigest: firstSchemaDigest(folder))
            }
        } catch {
            log.error("Recovered copy read failed: \(error.rawValue, privacy: .public)")
            throw error
        }
    }

    /// Copies every present file and returns the main file of the copy.
    private static func copy(
        _ source: StoreFileSet, into folder: URL, ops: StoreFileOps
    ) throws(RecoveredCopyReadError) -> URL {
        for file in source.presentFiles(using: ops) {
            let target = folder.appendingPathComponent(file.lastPathComponent)
            do { try ops.copy(file, target) } catch { throw .copyFailed }
            FileProtection.copy(from: file, to: target)
        }
        return folder.appendingPathComponent(source.storeURL.lastPathComponent)
    }

    /// The digest of an empty store of the first schema. Its folder lies inside the scratch folder
    /// of the read, so an interrupted read leaves one folder to sweep.
    static func firstSchemaDigest(scratchRoot: URL) -> String? {
        CurrentSchemaDigest.read(schema: Schema(versionedSchema: SchemaV1.self), scratchRoot: scratchRoot)
    }

    /// Only the first schema stores no uuid. A version is known by its model-version digest, never
    /// by its identifiers: production opens its container with an unversioned schema, so every
    /// production store carries the identifier 1.0.0, whatever its version is. The digest is read
    /// before the open, because the migration replaces it, and judged after it, so a file that is
    /// no store at all fails as `openFailed`.
    private static func records(
        at url: URL, firstSchemaDigest: String?
    ) throws(RecoveredCopyReadError) -> RecoveredRecords {
        let storeDigest = QuiescentStoreReader.digest(at: url)
        let container: ModelContainer
        do {
            let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
            container = try ModelContainer(
                for: schema, migrationPlan: MigrationPlan.self,
                configurations: [ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)]
            )
        } catch {
            throw .openFailed
        }
        // No guess: a wrong one gives duplicate drinks, or new identities at every read.
        guard let storeDigest, let firstSchemaDigest else { throw .versionUnreadable }
        do {
            let context = ModelContext(container)
            let events = try context.fetch(FetchDescriptor<ConsumptionEvent>()).map(ExportRecord.init(from:))
            let templates = try context.fetch(FetchDescriptor<DrinkTemplate>()).map(TemplateRecord.init(from:))
            let profiles = try context.fetch(FetchDescriptor<UserProfile>()).map(ProfileRecord.init(from:))
            return RecoveredRecords(
                events: events, templates: templates,
                profile: profiles.max { ($0.modifiedDate ?? .distantPast) < ($1.modifiedDate ?? .distantPast) },
                hasStoredIdentity: storeDigest != firstSchemaDigest
            )
        } catch {
            throw .fetchFailed
        }
    }
}
