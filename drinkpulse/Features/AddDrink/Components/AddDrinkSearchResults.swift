import SwiftUI
import SwiftData

/// The content of the Add Drink list while searching: matching templates, past drinks from the whole
/// history and types, hidden ones included, then the way to log the phrase itself when nothing is
/// exactly the phrase.
struct AddDrinkSearchResults: View {
    private let query: String
    private let unitSystem: UnitSystem
    /// All templates, hidden ones too.
    private let templates: [TemplateValues]
    private let filter: HistorySearchFilter
    @Query private var events: [ConsumptionEvent]

    init(query: String, unitSystem: UnitSystem, templates: [TemplateValues]) {
        self.query = query
        self.unitSystem = unitSystem
        self.templates = templates
        let filter = HistorySearchFilter(text: query, scope: .named)
        self.filter = filter
        _events = Query(
            filter: filter.predicate,
            sort: \ConsumptionEvent.consumptionDate,
            order: .reverse
        )
    }

    var body: some View {
        // Rows and offer use the same events: the offer also knows the names beyond the listed rows.
        let matches = filter.apply(to: events)
        let templates = DrinkListContent.templates(templates, matching: query)
        TemplateRowsSection(templates: templates, unitSystem: unitSystem, searchQuery: query)
        historySection(HistoryDrinkMatches.make(
            from: matches, query: query, excluding: Set(templates.map(\.identity))))
        DrinkTypeSections(query: query) { preset in
            NavigationLink(value: AddDrinkRoute.preset(preset.category)) {
                DrinkTypeLabel(preset: preset, searchQuery: query)
            }
            .accessibilityIdentifier("addDrink.type.\(preset.category.rawValue)")
        }
        switch offer(for: matches, templates: templates) {
        case .nothing: EmptyView()
        case .addRow(let name): AddSearchedNameRow(name: name)
        case .typeChoice(let name): LogAsTypeSection(name: name)
        }
    }

    private func offer(for matches: [ConsumptionEvent], templates: [TemplateValues]) -> AddDrinkSearchOffer {
        let types = DrinkTypeGroup.allCases.flatMap { $0.presets(matching: query) }
        return .make(
            query: query,
            matchingNames: matches.compactMap(\.customName) + templates.map(\.displayName) + types.map(\.name))
    }

    @ViewBuilder
    private func historySection(_ drinks: [RecentDrink]) -> some View {
        if !drinks.isEmpty {
            Section {
                ForEach(drinks) { drink in
                    NavigationLink(value: AddDrinkRoute.recent(drink)) {
                        RecentDrinkRow(drink: drink, unitSystem: unitSystem, searchQuery: query)
                    }
                    .accessibilityIdentifier("addDrink.historyRow")
                }
            } header: {
                Text(String(localized: "addDrink.fromHistory"))
                    .foregroundStyle(Color.dpSecondaryText)
                    .accessibilityIdentifier("addDrink.section.history")
            }
        }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    container.mainContext.insert(ConsumptionEvent(
        volumeMl: 500, abv: 0.051, category: .beer, icon: "🍺", customName: "Tyskie"))
    let template = TemplateValues(DrinkTemplate(
        name: "Tyskie Can", category: .beer, defaultVolumeMl: 330, abv: 0.05, icon: "🍺"))
    return NavigationStack {
        List {
            AddDrinkSearchResults(query: "tys", unitSystem: .metric, templates: [template]).brandRowBackground()
        }
        .brandListBackground()
    }
    .modelContainer(container)
}
