import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 14-04 (ruling): the digest a store at the current schema carries, used by the
/// completed-migration guard without a hardcoded digest table.
@MainActor
struct CurrentSchemaDigestTests {

    @Test func liveSchemaDigest_equalsDigestOfStoreSeededAtCurrentSchema() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            let seeded = QuiescentStoreReader.digest(at: harness.storeURL)
            let scratch = harness.directory.appendingPathComponent("scratch", isDirectory: true)
            #expect(seeded != nil)
            #expect(CurrentSchemaDigest.read(schema: MigrationFixtures.liveSchema(), scratchRoot: scratch) == seeded)
        }
    }

    @Test func read_leavesNoScratchFiles() throws {
        try StoreOpenHarness.with { harness in
            let scratch = harness.directory.appendingPathComponent("scratch", isDirectory: true)
            _ = CurrentSchemaDigest.read(schema: MigrationFixtures.liveSchema(), scratchRoot: scratch)
            #expect(harness.folders(in: scratch).isEmpty)
        }
    }

    /// `RecoveredCopyReader` fails its read on nil, so nil must mean "not known" and nothing else.
    @Test func read_returnsNil_whenTheScratchFolderCannotBeMade() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("digest-\(UUID().uuidString)")
        try Data().write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(CurrentSchemaDigest.read(schema: Schema(versionedSchema: SchemaV1.self), scratchRoot: file) == nil)
    }
}
