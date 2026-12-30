import Foundation
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct TemplateValuesTests {

    private func values(_ name: String, category: DrinkCategory = .beer) -> TemplateValues {
        TemplateValues(DrinkTemplate(name: name, category: category, defaultVolumeMl: 500, abv: 0.05, icon: "🍻"))
    }

    @Test func init_copiesEveryField() {
        let template = DrinkTemplate(
            name: "Cellar Red", category: .wine, defaultVolumeMl: 175, abv: 0.135, icon: "🍷",
            price: 7.5, priceCurrency: "EUR", notes: "Cellar", isArchived: true
        )
        let values = TemplateValues(template)
        #expect(values.id == template.uuid)
        #expect(values.name == "Cellar Red")
        #expect(values.category == .wine)
        #expect(values.icon == "🍷")
        #expect(values.volumeMl == 175)
        #expect(values.abv == 0.135)
        #expect(values.price == 7.5)
        #expect(values.priceCurrency == "EUR")
        #expect(values.notes == "Cellar")
        #expect(values.isHidden)
    }

    /// A list can be rendered after a delete and before its `@Query` has the new result. Reading a
    /// removed template traps.
    @Test func all_leavesOutDeletedTemplates_savedOrNot_andKeepsTheOrder() throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let templates = ["Zebra", "Removed", "Porter", "Pending", "Ale"].map {
            DrinkTemplate(name: $0, category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺")
        }
        templates.forEach(context.insert)
        try context.save()
        try TemplateActions.delete(templates[1].uuid, in: context)
        context.delete(templates[3])
        try #require(templates[1].isRemoved)

        #expect(TemplateValues.all(templates).map(\.name) == ["Zebra", "Porter", "Ale"])
    }

    /// Previews and new templates are read before a save.
    @Test func all_keepsTemplatesThatWereNeverSaved() {
        #expect(TemplateValues.all([.previewBeer, .previewWine]).map(\.name) == ["Lager", "Red Wine"])
    }

    @Test func displayName_isTheTypesName_whenTheNameIsBlank() {
        #expect(values(" House Lager ").displayName == "House Lager")
        #expect(values("  ", category: .wine).displayName == DrinkTypePreset.wine.name)
    }

    @Test func identity_followsTheOneRule() {
        #expect(values(" house lager").identity
            == DrinkIdentity(category: .beer, volumeMl: 500, abv: 0.05, name: "House Lager"))
    }

    @Test func sorted_isByDisplayName_asPeopleRead() {
        let sorted = TemplateValues.sorted(
            ["Żubr", "beer 10", "Zebra", "Beer 9", "", "Ale"].map { values($0, category: .wine) })
        #expect(sorted.map(\.displayName) == ["Ale", "Beer 9", "beer 10", "Wine", "Zebra", "Żubr"])
    }

    @Test func sorted_equalNames_haveAFixedOrder() {
        let templates = (0..<8).map { _ in values("Lager") }
        let sorted = TemplateValues.sorted(templates)
        #expect(sorted == TemplateValues.sorted(templates.reversed()))
        #expect(sorted.map(\.uuid.uuidString) == templates.map(\.uuid.uuidString).sorted())
    }

    @Test func recentDrink_hasTheTemplatesValues() {
        let drink = RecentDrink(values(" House Lager "))
        #expect(drink == RecentDrink(
            category: .beer, icon: "🍻", volumeMl: 500, abv: 0.05, customName: "House Lager"))
        #expect(RecentDrink(values(" ")).customName == nil)
    }
}
