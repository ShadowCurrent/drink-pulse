import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// ADR 0021, sweep part: rows that share a uuid and all carry the 1970 default clock come from a
/// first migration that never gave them an identity. They are different records, not duplicates.
@MainActor
struct RecordDeduplicatorUnstampedTests {

    private static let epoch = Date(timeIntervalSince1970: 0)
    private static let consumed = Date(timeIntervalSince1970: 1_234_567)

    private func makeContext() throws -> ModelContext {
        let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return ModelContext(try ModelContainer(for: schema, configurations: [config]))
    }

    private func insertDrink(uuid: UUID, stamp: Date, into context: ModelContext) {
        let event = ConsumptionEvent(consumptionDate: Self.consumed, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        event.uuid = uuid
        event.modifiedDate = stamp
        context.insert(event)
    }

    /// Equal in every field: two beers in one minute are still two drinks.
    @Test func sweep_givesUnstampedDrinksTheirOwnIdentity() throws {
        let context = try makeContext()
        let shared = UUID()
        for _ in 0..<3 { insertDrink(uuid: shared, stamp: Self.epoch, into: context) }

        RecordDeduplicator.sweep(in: context)
        try context.save()

        let drinks = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(drinks.count == 3)
        #expect(Set(drinks.map(\.uuid)).count == 3)
        #expect(drinks.allSatisfy { $0.modifiedDate == Self.consumed })
    }

    @Test func sweep_givesUnstampedTemplatesTheirOwnIdentity() throws {
        let context = try makeContext()
        let shared = UUID()
        for name in ["Lager", "Stout"] {
            let template = DrinkTemplate(
                name: name, category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺", colorHex: "#000"
            )
            template.uuid = shared
            template.modifiedDate = Self.epoch
            context.insert(template)
        }

        RecordDeduplicator.sweep(in: context)
        try context.save()

        let templates = try context.fetch(FetchDescriptor<DrinkTemplate>())
        #expect(Set(templates.map(\.name)) == ["Lager", "Stout"])
        #expect(Set(templates.map(\.uuid)).count == 2)
        #expect(templates.allSatisfy { $0.modifiedDate > Self.epoch })
    }

    /// One drink was edited after the interrupted migration: it keeps its uuid, the others stay too.
    @Test func sweep_keepsUnstampedDrinks_nextToAnEditedOne() throws {
        let context = try makeContext()
        let shared = UUID()
        let edited = Date(timeIntervalSince1970: 2_000_000)
        insertDrink(uuid: shared, stamp: Self.epoch, into: context)
        insertDrink(uuid: shared, stamp: edited, into: context)
        insertDrink(uuid: shared, stamp: Self.epoch, into: context)

        RecordDeduplicator.sweep(in: context)
        try context.save()

        let drinks = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(drinks.count == 3)
        #expect(drinks.first { $0.uuid == shared }?.modifiedDate == edited)
    }

    @Test func sweep_leavesASingleUnstampedDrinkAlone() throws {
        let context = try makeContext()
        let uuid = UUID()
        insertDrink(uuid: uuid, stamp: Self.epoch, into: context)

        RecordDeduplicator.sweep(in: context)

        let drink = try #require(try context.fetch(FetchDescriptor<ConsumptionEvent>()).first)
        #expect(drink.uuid == uuid)
        #expect(drink.modifiedDate == Self.epoch)
    }

    @Test(arguments: [true, false])
    func sweep_keepsTheZoneOfTheNewestRecord(newestFirst: Bool) throws {
        let context = try makeContext()
        let shared = UUID()
        let copies = [(2_000_000.0, "Asia/Tokyo"), (1_000_000.0, "Europe/Berlin")]
        for (clock, zone) in newestFirst ? copies : copies.reversed() {
            let event = ConsumptionEvent(
                consumptionDate: Self.consumed, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: zone
            )
            event.uuid = shared
            event.modifiedDate = Date(timeIntervalSince1970: clock)
            context.insert(event)
        }

        RecordDeduplicator.sweep(in: context)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<ConsumptionEvent>()).map(\.timeZoneIdentifier) == ["Asia/Tokyo"])
    }
}
