import Foundation
import SwiftData
@testable import drinkpulse

// V3 and V4 registries (D-08).

extension VersionCoverage {
    static let v4 = VersionCoverage(
        name: "SchemaV4",
        identifier: "4.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV4.self) },
        dispositions: [:],
        nonDefaultExemptions: [],
        seededDescriptions: [:]
    )
}
