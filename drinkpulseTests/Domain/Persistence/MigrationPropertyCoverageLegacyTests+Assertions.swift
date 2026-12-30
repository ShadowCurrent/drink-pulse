import Testing
import Foundation
import SwiftData
@testable import drinkpulse

// What the live store must hold after a legacy (V1-V6) fixture migrates to the latest
// schema. Values a stage backfills (the V1 identity and clocks, the V1/V2 creationDate)
// are expressed through DateExpectation and a nil uuid, so one ledger-wrapped helper
// asserts every live stored property for every legacy version.

/// How a migrated date is checked.
enum DateExpectation {
    /// Exactly the seeded value.
    case exactly(Date)
    /// Within one second of the value, as MigrationChainV1Tests checks V1 timestamps.
    case near(Date)
    /// Stamped by a migration stage while the store was opened.
    case within(ClosedRange<Date>)

    func matches(_ date: Date) -> Bool {
        switch self {
        case .exactly(let expected): date == expected
        case .near(let expected): abs(date.timeIntervalSince(expected)) < 1
        case .within(let window): window.contains(date)
        }
    }
}

struct MigratedEventExpectation {
    /// nil: backfilled by v1ToV2, so it must differ from every other migrated uuid.
    let uuid: UUID?
    let consumptionDate: DateExpectation
    let creationDate: DateExpectation
    let modifiedDate: DateExpectation
    let healthKitUUID: UUID?
    /// V6 has the zone; v5ToV6 fills the rows of an older store with the property default.
    var timeZone: String? = "Europe/Berlin"
    let values: EventValues
}

struct MigratedStoreExpectation {
    let profile: StoredProfileValues
    let profileModifiedDate: DateExpectation
    let template: StoredTemplateValues
    /// nil: backfilled by v1ToV2.
    let templateUUID: UUID?
    let templateModifiedDate: DateExpectation
    /// The event linked to the template.
    let linked: MigratedEventExpectation
    /// The event without a template.
    let plain: MigratedEventExpectation
}

extension MigrationPropertyCoverageLegacyTests {

    /// Checks the record counts, then asserts every live stored property of every
    /// migrated record inside the returned ledger.
    static func assertMigratedStore(
        _ context: ModelContext, _ exp: MigratedStoreExpectation
    ) throws -> PropertyAssertionLedger {
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 2)
        #expect(try context.fetchCount(FetchDescriptor<DrinkTemplate>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)

        var ledger = PropertyAssertionLedger()
        let profile = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
        assertProfile(profile, exp, &ledger)

        let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
        let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        let linked = try #require(events.first { exp.linked.consumptionDate.matches($0.consumptionDate) })
        let plain = try #require(events.first { exp.plain.consumptionDate.matches($0.consumptionDate) })
        let allUUIDs = events.map(\.uuid) + [template.uuid]

        assertTemplate(template, exp, linkedUUID: linked.uuid, allUUIDs: allUUIDs, &ledger)
        assertEvent(linked, exp.linked, templateUUID: template.uuid, allUUIDs: allUUIDs, &ledger)
        assertEvent(plain, exp.plain, templateUUID: nil, allUUIDs: allUUIDs, &ledger)
        return ledger
    }

    /// The ledger covers every live stored property, and the version's registry has no
    /// gap in either direction, no disposition the live schema contradicts and no
    /// default-valued seed.
    static func expectComplete(
        _ ledger: PropertyAssertionLedger, _ coverage: VersionCoverage, liveSchema: Schema
    ) {
        let unasserted = MigrationPropertyCoverage.ledgerGaps(ledger, liveSchema: liveSchema)
        #expect(unasserted.isEmpty, "Live stored properties without an executed assertion:\n\(unasserted.joined(separator: "\n"))")
        let gaps = MigrationPropertyCoverage.coverageGaps(for: coverage, schema: coverage.makeSchema())
        #expect(gaps.isEmpty, "\(coverage.name) registry gaps:\n\(gaps.joined(separator: "\n"))")
        let contradictions = MigrationPropertyCoverage.dispositionMismatches(for: coverage, liveSchema: liveSchema)
        #expect(contradictions.isEmpty, "\(coverage.name) dispositions the live schema contradicts:\n\(contradictions.joined(separator: "\n"))")
        let fills = MigrationPropertyCoverage.fillMismatches(for: coverage, liveSchema: liveSchema)
        #expect(fills.isEmpty, "\(coverage.name) fills the live schema contradicts:\n\(fills.joined(separator: "\n"))")
        let defaults = MigrationPropertyCoverage.nonDefaultViolations(for: coverage, schema: coverage.makeSchema())
        #expect(defaults.isEmpty, "\(coverage.name) seeded values equal to their default:\n\(defaults.joined(separator: "\n"))")
    }

    /// A known uuid must survive; a backfilled one must occur exactly once among all
    /// migrated uuids.
    private static func expectIdentity(_ live: UUID, _ expected: UUID?, among all: [UUID]) {
        if let expected {
            #expect(live == expected)
        } else {
            #expect(all.filter { $0 == live }.count == 1, "A backfilled uuid must be distinct")
        }
    }

    private static func assertProfile(
        _ live: UserProfile, _ exp: MigratedStoreExpectation, _ ledger: inout PropertyAssertionLedger
    ) {
        let e = "UserProfile", p = exp.profile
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
        ledger.check(e, "modifiedDate") { #expect(exp.profileModifiedDate.matches(live.modifiedDate)) }
    }

    private static func assertTemplate(
        _ live: DrinkTemplate, _ exp: MigratedStoreExpectation, linkedUUID: UUID, allUUIDs: [UUID],
        _ ledger: inout PropertyAssertionLedger
    ) {
        let e = "DrinkTemplate", t = exp.template
        ledger.check(e, "uuid") { expectIdentity(live.uuid, exp.templateUUID, among: allUUIDs) }
        ledger.check(e, "name") { #expect(live.name == t.name) }
        ledger.check(e, "category") { #expect(live.category == t.category) }
        ledger.check(e, "defaultVolumeMl") { #expect(live.defaultVolumeMl == t.defaultVolumeMl) }
        ledger.check(e, "abv") { #expect(live.abv == t.abv) }
        ledger.check(e, "icon") { #expect(live.icon == t.icon) }
        ledger.check(e, "price") { #expect(live.price == t.price) }
        ledger.check(e, "priceCurrency") { #expect(live.priceCurrency == t.priceCurrency) }
        ledger.check(e, "notes") { #expect(live.notes == t.notes) }
        ledger.check(e, "isArchived") { #expect(live.isArchived == t.isArchived) }
        ledger.check(e, "modifiedDate") { #expect(exp.templateModifiedDate.matches(live.modifiedDate)) }
        // Relationship: checked by linkage, not by value.
        ledger.check(e, "events") { #expect(Set((live.events ?? []).map(\.uuid)) == [linkedUUID]) }
    }

    private static func assertEvent(
        _ live: ConsumptionEvent, _ exp: MigratedEventExpectation, templateUUID: UUID?,
        allUUIDs: [UUID], _ ledger: inout PropertyAssertionLedger
    ) {
        let e = "ConsumptionEvent", v = exp.values
        ledger.check(e, "uuid") { expectIdentity(live.uuid, exp.uuid, among: allUUIDs) }
        ledger.check(e, "consumptionDate") { #expect(exp.consumptionDate.matches(live.consumptionDate)) }
        ledger.check(e, "creationDate") { #expect(exp.creationDate.matches(live.creationDate)) }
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
        ledger.check(e, "modifiedDate") { #expect(exp.modifiedDate.matches(live.modifiedDate)) }
        ledger.check(e, "healthKitUUID") { #expect(live.healthKitUUID == exp.healthKitUUID) }
        ledger.check(e, "timeZoneIdentifier") { #expect(live.timeZoneIdentifier == exp.timeZone) }
        // Relationship: checked by linkage, not by value.
        ledger.check(e, "template") { #expect(live.template?.uuid == templateUUID) }
    }
}
