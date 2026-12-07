import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// FOUND-03: every shipped schema version is pinned by a structural and a store fingerprint
/// (Phase 12 D-02 to D-05). The golden table is a Swift constant; this suite only reads it and,
/// on a mismatch, prints the fresh entry for a deliberate manual paste.
@MainActor
struct SchemaGoldenHashTests {

    @Test func everyShippedSchema_matchesGoldenRow() throws {
        let schemas = MigrationPlan.schemas
        for (index, versioned) in schemas.enumerated() {
            try check(versioned, isLatest: index == schemas.count - 1)
        }
    }

    /// Two shipped versions with one store digest would make SwiftData reject the plan
    /// (duplicate version checksums), for example a future SchemaV6 without a shape change.
    @Test func shippedSchemas_haveDistinctStoreDigests() throws {
        let digests = try MigrationPlan.schemas.map { try SchemaFingerprint.store(for: $0).digest }
        #expect(digests.count == MigrationPlan.schemas.count)
        #expect(Set(digests).count == digests.count)
    }

    @Test func goldenTable_hasExactlyOneRowPerShippedSchema() {
        let shipped = MigrationPlan.schemas.map { String(describing: $0) }
        let rowNames = GoldenSchemaTable.rows.map(\.name)
        #expect(Set(rowNames).count == rowNames.count, "duplicate golden rows")
        #expect(rowNames == shipped)
    }

    // MARK: - Helpers

    private func check(_ versioned: any VersionedSchema.Type, isLatest: Bool) throws {
        let fresh = try Self.freshFingerprint(of: versioned)
        let golden = GoldenSchemaTable.rows.first { $0.name == fresh.name }
        let verdict = GoldenSchemaCheck.evaluate(golden: golden, fresh: fresh)
        if verdict != .match {
            let message = GoldenSchemaCheck.message(for: verdict, golden: golden, fresh: fresh, isLatest: isLatest)
            Issue.record(Comment(rawValue: message))
        }
    }

    static func freshFingerprint(of versioned: any VersionedSchema.Type) throws -> FreshSchemaFingerprint {
        let version = versioned.versionIdentifier
        let store = try SchemaFingerprint.store(for: versioned)
        return FreshSchemaFingerprint(
            name: String(describing: versioned),
            identifier: "\(version.major).\(version.minor).\(version.patch)",
            structural: SchemaFingerprint.structural(of: Schema(versionedSchema: versioned)),
            entityHashes: store.entityHashes,
            digest: store.digest,
            hashesVersion: store.hashesVersion,
            frameworkVersion: store.frameworkVersion
        )
    }
}
