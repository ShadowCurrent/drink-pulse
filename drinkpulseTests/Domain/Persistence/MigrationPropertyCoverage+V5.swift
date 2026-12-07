import Foundation
import SwiftData
@testable import drinkpulse

// V5 registry (D-08). SchemaV5 is the latest shipped version, so every stored property
// is preserved as is.

extension VersionCoverage {
    static let v5 = VersionCoverage(
        name: "SchemaV5",
        identifier: "5.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV5.self) },
        dispositions: [:],
        nonDefaultExemptions: [],
        seededDescriptions: [:]
    )
}
