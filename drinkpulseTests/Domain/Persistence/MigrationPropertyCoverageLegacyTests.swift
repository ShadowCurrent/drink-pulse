import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// FOUND-04 / D-06 / D-08 for the older shipped schemas: a code-seeded store from each
/// of SchemaV1-V6 migrates to the latest version under the production MigrationPlan
/// without recovery. Every stored property of the source version has a disposition,
/// every live stored property is asserted after migration, and every seeded attribute
/// differs from its default (or is explicitly exempt).
@MainActor
struct MigrationPropertyCoverageLegacyTests {

    private func openUnderPlan(_ url: URL) throws -> ModelContainer {
        try StoreBootstrap.openContainer(
            schema: MigrationFixtures.liveSchema(),
            configuration: MigrationFixtures.liveConfiguration(at: url)
        )
    }

    @Test func v1Store_migratesToLatest_withEveryStoredPropertyAccountedFor() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV1Store(at: url)

        let windowStart = Date.now.addingTimeInterval(-1)
        let container = try openUnderPlan(url)
        let window = windowStart...Date.now.addingTimeInterval(1)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        let ledger = try Self.assertMigratedStore(container.mainContext, .v1(seeded, stampedWithin: window))
        Self.expectComplete(ledger, .v1, liveSchema: MigrationFixtures.liveSchema())
    }

    @Test func v2Store_migratesToLatest_withEveryStoredPropertyAccountedFor() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV2Store(at: url)
        // v2ToV3 derives creationDate from consumptionDate; the expectation carries that.
        #expect(seeded.linked.creationDate == seeded.linked.consumptionDate)

        let container = try openUnderPlan(url)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        let ledger = try Self.assertMigratedStore(container.mainContext, .legacy(seeded))
        Self.expectComplete(ledger, .v2, liveSchema: MigrationFixtures.liveSchema())
    }

    @Test func v3Store_migratesToLatest_withEveryStoredPropertyAccountedFor() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV3Store(at: url)

        let container = try openUnderPlan(url)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        let ledger = try Self.assertMigratedStore(container.mainContext, .legacy(seeded))
        Self.expectComplete(ledger, .v3, liveSchema: MigrationFixtures.liveSchema())
    }

    @Test func v4Store_migratesToLatest_withEveryStoredPropertyAccountedFor() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV4Store(at: url)

        let container = try openUnderPlan(url)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        let ledger = try Self.assertMigratedStore(container.mainContext, .v4(seeded))
        Self.expectComplete(ledger, .v4, liveSchema: MigrationFixtures.liveSchema())
    }

    @Test func v5Store_migratesToLatest_withEveryStoredPropertyAccountedFor() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV5Store(at: url)

        let container = try openUnderPlan(url)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        let ledger = try Self.assertMigratedStore(container.mainContext, .v5(seeded))
        Self.expectComplete(ledger, .v5, liveSchema: MigrationFixtures.liveSchema())
    }

    @Test func v6Store_migratesToLatest_withEveryStoredPropertyAccountedFor() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV6Store(at: url)

        let container = try openUnderPlan(url)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        let ledger = try Self.assertMigratedStore(container.mainContext, .v6(seeded))
        Self.expectComplete(ledger, .v6, liveSchema: MigrationFixtures.liveSchema())
    }

    /// Ordering edge: the registries name exactly the plan's schemas, in plan order, and
    /// each registry builds the same schema as its plan entry.
    @Test func allShippedSchemas_haveACoverageRegistry() {
        let plan = MigrationPlan.schemas
        let all = MigrationPropertyCoverage.all
        #expect(all.map(\.name) == plan.map { String(describing: $0) })
        #expect(all.map(\.identifier) == plan.map {
            let v = $0.versionIdentifier
            return "\(v.major).\(v.minor).\(v.patch)"
        })
        for (coverage, schema) in zip(all, plan) {
            #expect(
                Self.storedPropertyKeys(coverage.makeSchema())
                    == Self.storedPropertyKeys(Schema(versionedSchema: schema)),
                "\(coverage.name) builds a different schema than its MigrationPlan entry"
            )
        }
    }

    @Test func dispositionMismatches_reportsDispositionsTheLiveSchemaContradicts() {
        var coverage = VersionCoverage.v7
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

extension MigrationPropertyCoverageLegacyTests {
    static func storedPropertyKeys(_ schema: Schema) -> Set<String> {
        Set(schema.entities.flatMap { entity in entity.storedProperties.map { "\(entity.name).\($0.name)" } })
    }
}

// MARK: - Expectations built from each version's seed

extension MigratedStoreExpectation {

    /// V1 had no identity or clocks: v1ToV2 gives every event and the template a fresh,
    /// distinct uuid, sets event modifiedDate to the timestamp and stamps the template
    /// and profile modifiedDate at migration time; v2ToV3 copies creationDate from
    /// consumptionDate. V1 timestamps are compared to the second, as in
    /// MigrationChainV1Tests.
    static func v1(_ seeded: V1Expectation, stampedWithin window: ClosedRange<Date>) -> MigratedStoreExpectation {
        func event(_ stamp: Date, _ values: EventValues) -> MigratedEventExpectation {
            MigratedEventExpectation(
                uuid: nil, consumptionDate: .near(stamp), creationDate: .near(stamp),
                modifiedDate: .near(stamp), healthKitUUID: nil, values: values
            )
        }
        return MigratedStoreExpectation(
            profile: seeded.profile, profileModifiedDate: .within(window),
            template: seeded.template, templateUUID: nil, templateModifiedDate: .within(window),
            linked: event(seeded.timestampA, seeded.eventA), plain: event(seeded.timestampB, seeded.eventB)
        )
    }

    /// V2 and V3 keep every identity and clock and have no healthKitUUID.
    static func legacy(_ seeded: LegacyExpectation) -> MigratedStoreExpectation {
        MigratedStoreExpectation(
            profile: seeded.profile, profileModifiedDate: .exactly(seeded.profileModifiedDate),
            template: seeded.template, templateUUID: seeded.templateUUID,
            templateModifiedDate: .exactly(seeded.templateModifiedDate),
            linked: .preserved(seeded.linked, healthKitUUID: nil),
            plain: .preserved(seeded.plain, healthKitUUID: nil)
        )
    }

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

    /// V5 keeps every identity and clock, like V4.
    static func v5(_ seeded: V5Expectation) -> MigratedStoreExpectation {
        MigratedStoreExpectation(
            profile: seeded.profile, profileModifiedDate: .exactly(seeded.profileModifiedDate),
            template: seeded.template, templateUUID: seeded.templateUUID,
            templateModifiedDate: .exactly(seeded.templateModifiedDate),
            linked: .preserved(seeded.linked, healthKitUUID: seeded.linkedHealthKitUUID),
            plain: .preserved(seeded.plain, healthKitUUID: nil)
        )
    }

    /// V6 keeps every identity and clock, and the zone of each drink.
    static func v6(_ seeded: V5Expectation) -> MigratedStoreExpectation {
        MigratedStoreExpectation(
            profile: seeded.profile, profileModifiedDate: .exactly(seeded.profileModifiedDate),
            template: seeded.template, templateUUID: seeded.templateUUID,
            templateModifiedDate: .exactly(seeded.templateModifiedDate),
            linked: .preserved(seeded.linked, healthKitUUID: seeded.linkedHealthKitUUID, timeZone: V6Seed.linkedTimeZone),
            plain: .preserved(seeded.plain, healthKitUUID: nil, timeZone: nil)
        )
    }
}

extension MigratedEventExpectation {

    /// Every seeded value survives exactly (V2-V6 seeds; a V2 seed's creationDate is
    /// already the consumptionDate v2ToV3 derives).
    static func preserved(
        _ e: LegacyEventExpectation, healthKitUUID: UUID?, timeZone: String? = "Europe/Berlin"
    ) -> MigratedEventExpectation {
        MigratedEventExpectation(
            uuid: e.uuid, consumptionDate: .exactly(e.consumptionDate),
            creationDate: .exactly(e.creationDate), modifiedDate: .exactly(e.modifiedDate),
            healthKitUUID: healthKitUUID, timeZone: timeZone, values: e.values
        )
    }
}
