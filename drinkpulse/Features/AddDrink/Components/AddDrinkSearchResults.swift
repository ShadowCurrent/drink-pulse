import SwiftUI
import SwiftData

/// The content of the Add Drink list while searching: matching past drinks from the whole history,
/// matching types, then the way to log the phrase itself when nothing is exactly the phrase.
struct AddDrinkSearchResults: View {
    private let query: String
    private let unitSystem: UnitSystem
    private let filter: HistorySearchFilter
    @Query private var events: [ConsumptionEvent]

    init(query: String, unitSystem: UnitSystem) {
        self.query = query
        self.unitSystem = unitSystem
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
        historySection(HistoryDrinkMatches.make(from: matches, query: query))
        DrinkTypeSections(query: query) { preset in
            NavigationLink(value: AddDrinkRoute.preset(preset.category)) {
                DrinkTypeLabel(preset: preset, searchQuery: query)
            }
            .accessibilityIdentifier("addDrink.type.\(preset.category.rawValue)")
        }
        switch offer(for: matches) {
        case .nothing: EmptyView()
        case .addRow(let name): AddSearchedNameRow(name: name)
        case .typeChoice(let name): LogAsTypeSection(name: name)
        }
    }

    private func offer(for matches: [ConsumptionEvent]) -> AddDrinkSearchOffer {
        let types = DrinkTypeGroup.allCases.flatMap { $0.presets(matching: query) }
        return .make(query: query, matchingNames: matches.compactMap(\.customName) + types.map(\.name))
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
    return NavigationStack {
        List { AddDrinkSearchResults(query: "tys", unitSystem: .metric).brandRowBackground() }
            .brandListBackground()
    }
    .modelContainer(container)
}
