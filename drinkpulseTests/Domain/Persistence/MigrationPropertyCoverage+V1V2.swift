import Foundation
import SwiftData
@testable import drinkpulse

// V1 and V2 registries (D-08).

extension VersionCoverage {
    static let v1 = VersionCoverage(
        name: "SchemaV1", identifier: "1.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV1.self) },
        dispositions: [:], nonDefaultExemptions: [], seededDescriptions: [:]
    )

    static let v2 = VersionCoverage(
        name: "SchemaV2", identifier: "2.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV2.self) },
        dispositions: [:], nonDefaultExemptions: [], seededDescriptions: [:]
    )
}
