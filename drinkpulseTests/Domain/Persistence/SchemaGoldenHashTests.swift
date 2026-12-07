import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// FOUND-03: every shipped schema version is pinned by a structural and a store fingerprint
/// (Phase 12 D-02 to D-05). The golden table is a Swift constant; this suite only reads it and,
/// on a mismatch, prints the fresh entry for a deliberate manual paste.
@MainActor
struct SchemaGoldenHashTests {

    @Test func schemaV1_matchesGoldenRow() throws {
        try check(SchemaV1.self, isLatest: false)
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
