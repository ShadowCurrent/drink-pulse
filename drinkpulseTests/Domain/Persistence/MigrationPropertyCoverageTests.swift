import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// FOUND-04 / D-08: a code-seeded V7 store reopens under the production MigrationPlan
/// without recovery, and every V7 stored property is registered, seeded with a
/// non-default value (or explicitly exempt) and asserted after migration.
@MainActor
struct MigrationPropertyCoverageTests {

    @Test func v7Store_reopensUnderPlan_withEveryStoredPropertyAsserted() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV7Store(at: url)

        let liveSchema = MigrationFixtures.liveSchema()
        let container = try StoreBootstrap.openContainer(
            schema: liveSchema, configuration: MigrationFixtures.liveConfiguration(at: url)
        )
        let context = container.mainContext

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 2)
        #expect(try context.fetchCount(FetchDescriptor<DrinkTemplate>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)

        var ledger = PropertyAssertionLedger()
        let profile = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
        Self.assertProfile(profile, seeded, &ledger)
        let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
        Self.assertTemplate(template, seeded, &ledger)
        let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        let linked = try #require(events.first { $0.uuid == seeded.linked.uuid })
        let plain = try #require(events.first { $0.uuid == seeded.plain.uuid })
        Self.assertEvent(linked, seeded.linked, healthKitUUID: seeded.linkedHealthKitUUID,
                         templateUUID: seeded.templateUUID, timeZone: V6Seed.linkedTimeZone, &ledger)
        Self.assertEvent(plain, seeded.plain, healthKitUUID: nil, templateUUID: nil, timeZone: nil, &ledger)

        let unasserted = MigrationPropertyCoverage.ledgerGaps(ledger, liveSchema: liveSchema)
        #expect(unasserted.isEmpty, "Live stored properties without an executed assertion: \(unasserted)")

        let coverage = VersionCoverage.v7
        let gaps = MigrationPropertyCoverage.coverageGaps(for: coverage, schema: coverage.makeSchema())
        #expect(gaps.isEmpty, "SchemaV7 registry gaps: \(gaps)")
        let defaults = MigrationPropertyCoverage.nonDefaultViolations(for: coverage, schema: coverage.makeSchema())
        #expect(defaults.isEmpty, "SchemaV7 seeded values equal to their default: \(defaults)")
    }
}

// MARK: - Per-property assertions (each wrapped in the ledger)

extension MigrationPropertyCoverageTests {

    static func assertProfile(_ live: UserProfile, _ seeded: V5Expectation, _ ledger: inout PropertyAssertionLedger) {
        let e = "UserProfile", p = seeded.profile
        ledger.check(e, "id") { #expect(live.id == "singleton") }
        ledger.check(e, "bodyWeightKg") { #expect(live.bodyWeightKg == p.bodyWeightKg) }
        ledger.check(e, "biologicalSex") { #expect(live.biologicalSex == p.biologicalSex) }
        ledger.check(e, "guidelineChoice") { #expect(live.guidelineChoice == p.guidelineChoice) }
        ledger.check(e, "weeklyGoalGrams") { #expect(live.weeklyGoalGrams == p.weeklyGoalGrams) }
        ledger.check(e, "unitSystem") { #expect(live.unitSystem == p.unitSystem) }
        ledger.check(e, "currency") { #expect(live.currency == p.currency) }
        ledger.check(e, "abvPrecisionPermille") { #expect(live.abvPrecisionPermille == p.abvPrecisionPermille) }
        ledger.check(e, "alcoholUnit") { #expect(live.alcoholUnit == p.alcoholUnit) }
        ledger.check(e, "hiddenTypesRaw") { #expect(live.hiddenTypesRaw == p.hiddenTypesRaw) }
        ledger.check(e, "templateLayoutRaw") { #expect(live.templateLayoutRaw == p.templateLayoutRaw) }
        ledger.check(e, "showsRecent") { #expect(live.showsRecent == p.showsRecent) }
        ledger.check(e, "modifiedDate") { #expect(live.modifiedDate == seeded.profileModifiedDate) }
    }

    static func assertTemplate(_ live: DrinkTemplate, _ seeded: V5Expectation, _ ledger: inout PropertyAssertionLedger) {
        let e = "DrinkTemplate", t = seeded.template
        ledger.check(e, "uuid") { #expect(live.uuid == seeded.templateUUID) }
        ledger.check(e, "name") { #expect(live.name == t.name) }
        ledger.check(e, "category") { #expect(live.category == t.category) }
        ledger.check(e, "defaultVolumeMl") { #expect(live.defaultVolumeMl == t.defaultVolumeMl) }
        ledger.check(e, "abv") { #expect(live.abv == t.abv) }
        ledger.check(e, "icon") { #expect(live.icon == t.icon) }
        ledger.check(e, "price") { #expect(live.price == t.price) }
        ledger.check(e, "priceCurrency") { #expect(live.priceCurrency == t.priceCurrency) }
        ledger.check(e, "notes") { #expect(live.notes == t.notes) }
        ledger.check(e, "isArchived") { #expect(live.isArchived == t.isArchived) }
        ledger.check(e, "modifiedDate") { #expect(live.modifiedDate == seeded.templateModifiedDate) }
        // Relationship: checked by linkage, not by value.
        ledger.check(e, "events") { #expect(Set((live.events ?? []).map(\.uuid)) == [seeded.linked.uuid]) }
    }

    static func assertEvent(
        _ live: ConsumptionEvent, _ expected: LegacyEventExpectation, healthKitUUID: UUID?,
        templateUUID: UUID?, timeZone: String?, _ ledger: inout PropertyAssertionLedger
    ) {
        let e = "ConsumptionEvent", v = expected.values
        ledger.check(e, "uuid") { #expect(live.uuid == expected.uuid) }
        ledger.check(e, "consumptionDate") { #expect(live.consumptionDate == expected.consumptionDate) }
        ledger.check(e, "creationDate") { #expect(live.creationDate == expected.creationDate) }
        ledger.check(e, "volumeMl") { #expect(live.volumeMl == v.volumeMl) }
        ledger.check(e, "abv") { #expect(live.abv == v.abv) }
        ledger.check(e, "quantity") { #expect(live.quantity == v.quantity) }
        ledger.check(e, "enteredUnit") { #expect(live.enteredUnit == v.enteredUnit) }
        ledger.check(e, "category") { #expect(live.category == v.category) }
        ledger.check(e, "icon") { #expect(live.icon == v.icon) }
        ledger.check(e, "customName") { #expect(live.customName == v.customName) }
        ledger.check(e, "notes") { #expect(live.notes == v.notes) }
        ledger.check(e, "price") { #expect(live.price == v.price) }
        ledger.check(e, "priceCurrency") { #expect(live.priceCurrency == v.priceCurrency) }
        ledger.check(e, "modifiedDate") { #expect(live.modifiedDate == expected.modifiedDate) }
        ledger.check(e, "healthKitUUID") { #expect(live.healthKitUUID == healthKitUUID) }
        ledger.check(e, "timeZoneIdentifier") { #expect(live.timeZoneIdentifier == timeZone) }
        // Relationship: checked by linkage, not by value.
        ledger.check(e, "template") { #expect(live.template?.uuid == templateUUID) }
    }
}
