import Foundation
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
}
