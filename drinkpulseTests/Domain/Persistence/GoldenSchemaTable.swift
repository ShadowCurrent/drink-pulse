import Foundation

// Golden fingerprints of every shipped schema version (Phase 12 D-02 to D-05, FOUND-03).
//
// Regenerate only on purpose, by pasting the entry printed by SchemaGoldenHashTests.
// Never regenerate on a structural change (that is an amendment). No test writes this file.

nonisolated enum GoldenSchemaTable {

    static let rows: [GoldenSchemaRow] = v1toV3 + v4toV5

    static let v1toV3: [GoldenSchemaRow] = []

    static let v4toV5: [GoldenSchemaRow] = []
}
