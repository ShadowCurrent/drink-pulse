import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The UI tests of the drink list rely on these values.
@MainActor
struct UITestSeedTemplatesTests {

    private func profile(_ arguments: String...) -> UserProfile {
        let profile = UserProfile()
        UITestSeed.applyDrinkListArguments(arguments, to: profile)
        return profile
    }

    @Test func arguments_setTheProfile() {
        let profile = profile(
            "-dp_uitest", "YES", "-dp_uitest_hidden_types", "beer,fortifiedWine",
            "-dp_uitest_template_layout", "byCategory", "-dp_uitest_hide_recent", "YES")
        #expect(profile.hiddenTypes == [.beer, .fortifiedWine])
        #expect(profile.templateLayout == .byCategory)
        #expect(!profile.showsRecent)
    }

    @Test func hiddenTypes_all_hidesEveryRow() {
        let hidden = profile("-dp_uitest", "YES", "-dp_uitest_hidden_types", "all").hiddenTypes
        #expect(hidden == Set(DrinkTypeGroup.allCases.flatMap { $0.presets(matching: "") }.map(\.category)))
        #expect(hidden.count == 16)
    }

    @Test func withoutArguments_orWithoutTheGate_theProfileStaysAsItIs() {
        for profile in [
            profile("-dp_uitest", "YES"),
            profile("-dp_uitest_hidden_types", "all", "-dp_uitest_template_layout", "byCategory",
                    "-dp_uitest_hide_recent", "YES"),
        ] {
            #expect(DrinkListSettings(profile: profile) == DrinkListSettings())
        }
    }

    @Test func templates_areSeeded() throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        UITestSeed.seedTemplates(into: context)

        let templates = TemplateValues.sorted(
            try context.fetch(FetchDescriptor<DrinkTemplate>()).map(TemplateValues.init))
        #expect(templates.map(TemplateContent.init) == [
            TemplateContent(name: "Cellar Red", category: .wine, icon: "🍷", volumeMl: 175, abv: 0.135,
                            price: 7.5, priceCurrency: "EUR", notes: "Cellar"),
            TemplateContent(name: "House Lager", category: .beer, icon: "🍺", volumeMl: 500, abv: 0.05),
            TemplateContent(name: "Zubr", category: .beer, icon: "🍺", volumeMl: 330, abv: 0.06, isHidden: true),
        ])
        let drinks = try context.fetch(DrinkTypeListView.recentDescriptor)
        #expect(drinks.map(\.price) == [4.5, nil])
        #expect(drinks.map(\.priceCurrency) == ["EUR", nil])
        #expect(drinks.map(\.notes) == ["On the porch", nil])
        let recent = RecentDrinks.make(from: drinks)
        #expect(recent.map(\.category) == [.beer, .cider])
        #expect(recent.first?.id == templates[1].identity)
        #expect(recent.last?.customName == nil)
    }
}
