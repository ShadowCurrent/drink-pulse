import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// D-08 negative tests: the coverage guard reports an unregistered property, a phantom
/// registry entry, a default-valued seed and an unasserted live property. Each test
/// alters a local copy of `VersionCoverage.v5`; the shared static is never mutated.
@MainActor
struct MigrationPropertyCoverageGuardTests {

    private let v5Schema = Schema(versionedSchema: SchemaV5.self)

    @Test func coverageGaps_reportUnregistered_whenARegistryEntryIsMissing() {
        var coverage = VersionCoverage.v5
        coverage.dispositions["ConsumptionEvent"]?["notes"] = nil

        let gaps = MigrationPropertyCoverage.coverageGaps(for: coverage, schema: v5Schema)

        #expect(gaps == ["unregistered: ConsumptionEvent.notes"])
    }

    @Test func coverageGaps_reportPhantom_whenARegistryEntryIsNotInTheSchema() {
        var coverage = VersionCoverage.v5
        coverage.dispositions["ConsumptionEvent"]?["ghost"] = .preserved

        let gaps = MigrationPropertyCoverage.coverageGaps(for: coverage, schema: v5Schema)

        #expect(gaps == ["phantom: ConsumptionEvent.ghost"])
    }

    @Test func nonDefaultViolations_reportAttribute_whenSeededValueEqualsItsDefault() {
        var coverage = VersionCoverage.v5
        coverage.seededDescriptions["DrinkTemplate"]?["category"] =
            MigrationPropertyCoverage.describeUnwrapped(DrinkCategory.beer)

        let violations = MigrationPropertyCoverage.nonDefaultViolations(for: coverage, schema: v5Schema)

        #expect(violations.count == 1)
        #expect(violations.first?.contains("DrinkTemplate.category") == true)
    }

    @Test func describeUnwrapped_removesEveryOptionalLayer() {
        // Explicit `as Any?` keeps both Optional layers and avoids the implicit-coercion warning.
        let nested = Double??.some(0.0) as Any?
        let emptyInner = Double??.some(nil) as Any?

        #expect(MigrationPropertyCoverage.describeUnwrapped(nested) == MigrationPropertyCoverage.describeUnwrapped(0.0))
        #expect(MigrationPropertyCoverage.describeUnwrapped(nil) == "nil")
        #expect(MigrationPropertyCoverage.describeUnwrapped(emptyInner) == "nil")
    }

    @Test func ledgerGaps_reportLiveProperty_thatWasNeverChecked() {
        var ledger = PropertyAssertionLedger()
        for entity in v5Schema.entities {
            for property in entity.storedProperties
            where !(entity.name == "UserProfile" && property.name == "currency") {
                ledger.check(entity.name, property.name) {}
            }
        }

        let gaps = MigrationPropertyCoverage.ledgerGaps(ledger, liveSchema: v5Schema)

        #expect(gaps == ["unasserted: UserProfile.currency"])
    }

    @Test func ledgerGaps_reportCheckedName_thatTheLiveSchemaLacks() {
        var ledger = PropertyAssertionLedger()
        for entity in v5Schema.entities {
            for property in entity.storedProperties {
                ledger.check(entity.name, property.name) {}
            }
        }
        ledger.check("UserProfile", "dateOfBirth") {}

        let gaps = MigrationPropertyCoverage.ledgerGaps(ledger, liveSchema: v5Schema)

        #expect(gaps == ["not in live schema: UserProfile.dateOfBirth"])
    }
}
