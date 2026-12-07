import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// FOUND-04 / D-06 / D-08 for the older shipped schemas: a code-seeded store from each
/// of SchemaV1-V4 migrates to the latest version under the production MigrationPlan
/// without recovery. Every stored property of the source version has a disposition,
/// every live stored property is asserted after migration, and every seeded attribute
/// differs from its default (or is explicitly exempt).
@MainActor
struct MigrationPropertyCoverageLegacyTests {

    private func openUnderPlan(_ url: URL) throws -> (container: ModelContainer, didRecover: Bool) {
        try StoreBootstrap.makeContainerReportingRecovery(
            schema: MigrationFixtures.liveSchema(),
            configuration: MigrationFixtures.liveConfiguration(at: url), recoveryRoot: nil
        )
    }

    @Test func v4Store_migratesToLatest_withEveryStoredPropertyAccountedFor() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV4Store(at: url)

        let (container, didRecover) = try openUnderPlan(url)

        #expect(!didRecover)
        let ledger = try Self.assertMigratedStore(container.mainContext, .v4(seeded))
        Self.expectComplete(ledger, .v4, liveSchema: MigrationFixtures.liveSchema())
    }

    @Test func dispositionMismatches_reportsDispositionsTheLiveSchemaContradicts() {
        var coverage = VersionCoverage.v5
        coverage.dispositions["UserProfile"]?["bodyWeightKg"] = .dropped
        coverage.dispositions["UserProfile"]?["currency"] = .renamed(to: "money")
        coverage.dispositions["UserProfile"]?["dateOfBirth"] = .preserved

        let mismatches = MigrationPropertyCoverage.dispositionMismatches(
            for: coverage, liveSchema: MigrationFixtures.liveSchema()
        )

        #expect(mismatches == [
            "dropped but still live: UserProfile.bodyWeightKg",
            "preserved but not live: UserProfile.dateOfBirth",
            "renamed but target missing or source still live: UserProfile.currency -> money",
        ])
    }
}

// MARK: - Expectations built from each version's seed

extension MigratedStoreExpectation {

    /// V4 keeps every identity and clock; only the linked event has a healthKitUUID.
    static func v4(_ seeded: V4Expectation) -> MigratedStoreExpectation {
        MigratedStoreExpectation(
            profile: seeded.profile, profileModifiedDate: .exactly(seeded.profileModifiedDate),
            template: seeded.template, templateUUID: seeded.templateUUID,
            templateModifiedDate: .exactly(seeded.templateModifiedDate),
            linked: .preserved(seeded.linked, healthKitUUID: seeded.linkedHealthKitUUID),
            plain: .preserved(seeded.plain, healthKitUUID: nil)
        )
    }
}

extension MigratedEventExpectation {

    /// Every seeded value survives exactly (V2-V4 seeds; a V2 seed's creationDate is
    /// already the consumptionDate v2ToV3 derives).
    static func preserved(_ e: LegacyEventExpectation, healthKitUUID: UUID?) -> MigratedEventExpectation {
        MigratedEventExpectation(
            uuid: e.uuid, consumptionDate: .exactly(e.consumptionDate),
            creationDate: .exactly(e.creationDate), modifiedDate: .exactly(e.modifiedDate),
            healthKitUUID: healthKitUUID, values: e.values
        )
    }
}
