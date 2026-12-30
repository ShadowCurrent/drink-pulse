import Foundation
import Testing
import SwiftData
@testable import drinkpulse

@MainActor
struct DrinkTemplateTests {

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: DrinkTemplate.self, ConsumptionEvent.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test func init_storesAllFields() throws {
        let c = try makeContainer()
        let t = DrinkTemplate(
            name: "Lager",
            category: .beer,
            defaultVolumeMl: 500,
            abv: 0.05,
            icon: "🍺"
        )
        c.mainContext.insert(t)
        try c.mainContext.save()

        let fetched = try c.mainContext.fetch(FetchDescriptor<DrinkTemplate>())
        #expect(fetched.count == 1)
        let stored = fetched[0]
        #expect(stored.name == "Lager")
        #expect(stored.category == .beer)
        #expect(stored.defaultVolumeMl == 500)
        #expect(stored.abv == 0.05)
        #expect(stored.icon == "🍺")
    }

    @Test func init_defaultsToShown_withoutPriceAndNotes() throws {
        let c = try makeContainer()
        let t = DrinkTemplate(
            name: "Test",
            category: .wine,
            defaultVolumeMl: 175,
            abv: 0.135,
            icon: "🍷"
        )
        c.mainContext.insert(t)
        #expect(!t.isArchived)
        #expect(t.price == nil)
        #expect(t.priceCurrency == nil)
        #expect(t.notes == nil)
    }

    @Test func init_eventsStartEmpty() throws {
        let c = try makeContainer()
        let t = DrinkTemplate(
            name: "Test",
            category: .spirits,
            defaultVolumeMl: 50,
            abv: 0.40,
            icon: "🥃"
        )
        c.mainContext.insert(t)
        #expect(t.events == [])
    }

    @Test func init_storesPriceNotesAndArchived() throws {
        let c = try makeContainer()
        c.mainContext.insert(DrinkTemplate(
            name: "Lager", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺",
            price: 4.5, priceCurrency: "EUR", notes: "Local", isArchived: true
        ))
        try c.mainContext.save()

        let stored = try #require(try c.mainContext.fetch(FetchDescriptor<DrinkTemplate>()).first)
        #expect(stored.price == 4.5)
        #expect(stored.priceCurrency == "EUR")
        #expect(stored.notes == "Local")
        #expect(stored.isArchived)
    }

    @Test func touch_advancesModifiedDate() {
        let past = Date(timeIntervalSince1970: 1_000)
        let template = DrinkTemplate.previewBeer
        template.modifiedDate = past
        template.touch()
        #expect(template.modifiedDate > past)
    }

    @Test func previews_haveTheIconOfTheirType() {
        #expect(DrinkTemplate.previewBeer.icon == "🍺")
        #expect(DrinkTemplate.previewWine.icon == "🍷")
        #expect(DrinkTemplate.previewSpirits.icon == "🥃")
    }
}
