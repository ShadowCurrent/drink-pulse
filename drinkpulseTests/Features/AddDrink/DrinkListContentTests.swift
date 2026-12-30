import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct DrinkListContentTests {

    private func template(
        _ name: String, _ category: DrinkCategory = .beer, _ volumeMl: Double = 500, _ abv: Double = 0.05,
        isHidden: Bool = false
    ) -> TemplateValues {
        TemplateValues(DrinkTemplate(
            name: name, category: category, defaultVolumeMl: volumeMl, abv: abv, icon: "🍻", isArchived: isHidden))
    }

    private func event(
        _ category: DrinkCategory, _ volumeMl: Double = 500, _ abv: Double = 0.05, name: String? = nil,
        minutesAgo: Double
    ) -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: Date(timeIntervalSince1970: 1_000_000 - minutesAgo * 60),
            volumeMl: volumeMl, abv: abv, category: category, icon: "🍺", customName: name
        )
    }

    private func content(
        events: [ConsumptionEvent] = [], templates: [TemplateValues] = [],
        hiding hiddenTypes: Set<DrinkCategory> = [], layout: TemplateLayout = .ownSection, showsRecent: Bool = true
    ) -> DrinkListContent {
        .make(
            events: events, templates: templates,
            settings: DrinkListSettings(hiddenTypes: hiddenTypes, layout: layout, showsRecent: showsRecent))
    }

    /// The rows as text: a type by its raw value, a template by its display name.
    private func rows(_ content: DrinkListContent, in group: DrinkTypeGroup) -> [String] {
        content.rows(in: group).map { row in
            switch row {
            case .type(let preset): preset.category.rawValue
            case .template(let template): template.displayName
            }
        }
    }

    private static let allRows = Set(DrinkTypeGroup.allCases.flatMap(\.presets).map(\.category))

    // MARK: - Types

    @Test func default_isTodaysList() {
        let events = [
            event(.beer, minutesAgo: 1), event(.beer, minutesAgo: 2), event(.wine, minutesAgo: 3),
            event(.cider, name: "Dry", minutesAgo: 4), event(.vodka, minutesAgo: 5),
        ]
        let content = DrinkListContent.make(events: events, templates: [], settings: DrinkListSettings())
        #expect(content.recent == RecentDrinks.make(from: events))
        #expect(content.recent.map(\.category) == [.beer, .wine, .cider])
        #expect(content.templates.isEmpty)
        #expect(!content.showsHint)
        for group in DrinkTypeGroup.allCases {
            #expect(content.rows(in: group) == group.presets.map { .type($0) })
        }
        #expect(DrinkTypeGroup.allCases.map { content.rows(in: $0).count }.reduce(0, +) == 16)
    }

    @Test func hiddenType_isLeftOut() {
        let content = content(hiding: [.beer, .custom])
        #expect(rows(content, in: .beerCider) == ["cider"])
        #expect(rows(content, in: .mixed) == ["cocktail", "alcopop", "hotDrink"])
        #expect(rows(content, in: .wine) == ["wine", "champagne", "fortifiedWine"])
        #expect(!content.showsHint)
    }

    @Test func hiddenGroup_hasNoRows() {
        let content = content(hiding: [.beer, .cider])
        #expect(content.rows(in: .beerCider).isEmpty)
        #expect(content.rows(in: .wine).count == 3)
    }

    @Test func hiddenBrandy_leavesOutTheSharedRow() {
        #expect(rows(content(hiding: [.brandy]), in: .spirits)
            == ["vodka", "whiskey", "tequila", "spirits", "liqueur", "shot"])
    }

    // MARK: - Own section

    @Test func ownSection_sortsVisibleTemplatesByName_andLeavesOutHidden() {
        let content = content(templates: [
            template("Pils 10"), template("Zubr", isHidden: true), template("Ale", .wine), template("Pils 9"),
        ])
        #expect(content.templates.map(\.name) == ["Ale", "Pils 9", "Pils 10"])
        #expect(rows(content, in: .beerCider) == ["beer", "cider"])
        #expect(rows(content, in: .wine) == ["wine", "champagne", "fortifiedWine"])
    }

    @Test func ownSection_equalTemplates_bothStay_withTheirOwnIds() {
        let content = content(templates: [template("Ale"), template("Ale")])
        #expect(content.templates.count == 2)
        #expect(Set(content.templates.map(\.id)).count == 2)
    }

    // MARK: - By category

    @Test func byCategory_putsTemplatesAfterTheirType_sorted() {
        let content = content(
            templates: [
                template("Porter"), template("Cellar Red", .wine), template("Ale"), template("Zubr", isHidden: true),
                template(" ", .custom),
            ],
            layout: .byCategory)
        #expect(rows(content, in: .beerCider) == ["beer", "Ale", "Porter", "cider"])
        #expect(rows(content, in: .wine) == ["wine", "Cellar Red", "champagne", "fortifiedWine"])
        #expect(rows(content, in: .mixed) == ["cocktail", "alcopop", "hotDrink", "custom", DrinkTypePreset.custom.name])
    }

    @Test func byCategory_keepsTheTemplateOfAHiddenType() {
        let content = content(
            templates: [template("House Lager")], hiding: [.beer], layout: .byCategory)
        #expect(rows(content, in: .beerCider) == ["House Lager", "cider"])
    }

    @Test func byCategory_cognacTemplate_standsAfterBrandy() {
        let templates = [template("Vieux", .cognac), template("Alter", .brandy)]
        #expect(rows(content(templates: templates, layout: .byCategory), in: .spirits)
            == ["vodka", "whiskey", "tequila", "brandy", "Alter", "Vieux", "spirits", "liqueur", "shot"])
        #expect(rows(content(templates: templates, hiding: [.brandy], layout: .byCategory), in: .spirits)
            == ["vodka", "whiskey", "tequila", "Alter", "Vieux", "spirits", "liqueur", "shot"])
    }

    @Test func byCategory_hasNoOwnSection() {
        let content = content(templates: [template("Ale")], layout: .byCategory)
        #expect(content.templates.isEmpty)
        #expect(rows(content, in: .beerCider) == ["beer", "Ale", "cider"])
    }

    @Test func byCategory_equalTemplates_bothStay_withTheirOwnIds() {
        let rows = content(templates: [template("Ale"), template("Ale")], layout: .byCategory).rows(in: .beerCider)
        #expect(rows.count == 4)
        #expect(Set(rows.map(\.id)).count == 4)
    }

    // MARK: - Recent

    @Test(arguments: TemplateLayout.allCases)
    func recent_leavesOutADrinkEqualToAVisibleTemplate_andFillsUpToThree(layout: TemplateLayout) {
        let events = [
            event(.beer, name: "house lager ", minutesAgo: 1), event(.wine, minutesAgo: 2),
            event(.cider, minutesAgo: 3), event(.vodka, minutesAgo: 4), event(.shot, minutesAgo: 5),
        ]
        let content = content(events: events, templates: [template("House Lager")], layout: layout)
        #expect(content.recent.map(\.category) == [.wine, .cider, .vodka])
    }

    @Test func recent_keepsADrinkEqualToAHiddenTemplate() {
        let content = content(
            events: [event(.beer, 330, 0.06, name: "Zubr", minutesAgo: 1)],
            templates: [template("Zubr", .beer, 330, 0.06, isHidden: true)])
        #expect(content.recent.map(\.customName) == ["Zubr"])
    }

    @Test func recent_hidden_isEmpty() {
        #expect(content(events: [event(.beer, minutesAgo: 1)], showsRecent: false).recent.isEmpty)
    }

    // MARK: - Hint

    @Test(arguments: TemplateLayout.allCases)
    func hint_onlyWithoutTypesAndTemplates(layout: TemplateLayout) {
        let events = [event(.beer, minutesAgo: 1)]
        let hidden = template("Zubr", isHidden: true)
        let empty = content(events: events, templates: [hidden], hiding: Self.allRows, layout: layout)
        #expect(empty.showsHint)
        #expect(empty.recent.count == 1)
        #expect(!content(
            events: events, templates: [hidden, template("Ale")], hiding: Self.allRows, layout: layout).showsHint)
        #expect(!content(
            events: events, templates: [hidden], hiding: Self.allRows.subtracting([.custom]), layout: layout).showsHint)
    }

    // MARK: - Search

    @Test func search_findsVisibleAndHiddenTemplates_sorted() {
        let templates = [
            template("Żubr Ciemny", isHidden: true), template("House Lager"), template("Zubr"), template("Porter"),
        ]
        #expect(DrinkListContent.templates(templates, matching: " zubr\n").map(\.name) == ["Zubr", "Żubr Ciemny"])
        #expect(DrinkListContent.templates(templates, matching: "wine").isEmpty)
    }

    @Test func search_findsATemplateWithoutAName_byItsType() {
        let templates = [template(" ", .wine), template("Ale")]
        #expect(DrinkListContent.templates(templates, matching: "win").map(\.displayName) == ["Wine"])
    }

    @Test(arguments: [false, true])
    func search_leavesOutAPastDrinkEqualToAListedTemplate_alsoAHiddenOne(isHidden: Bool) {
        let listed = DrinkListContent.templates(
            [template("Zubr", .beer, 330, 0.06, isHidden: isHidden)], matching: "zubr")
        let events = [
            event(.beer, 330, 0.06, name: "zubr ", minutesAgo: 1), event(.beer, 500, 0.05, name: "Zubr", minutesAgo: 2),
        ]
        let drinks = DrinkListContent.pastDrinks(from: events, query: "zubr", besides: listed)
        #expect(drinks.map(\.volumeMl) == [500])
    }
}
