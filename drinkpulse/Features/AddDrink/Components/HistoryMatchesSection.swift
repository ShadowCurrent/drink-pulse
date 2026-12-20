import SwiftUI
import SwiftData

/// The "From your history" rows for a non-empty Add Drink search.
struct HistoryMatchesSection: View {
    let query: String
    let unitSystem: UnitSystem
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
        let drinks = HistoryDrinkMatches.make(from: filter.apply(to: events))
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

/// The no-results state, shown only when the history has no match either. The text match runs
/// in memory (`HistorySearchFilter.apply(to:)`, each distinct name once), so the fetch takes every
/// named event, not just one.
struct HistoryNoMatchOverlay: View {
    let query: String
    private let filter: HistorySearchFilter
    @Query private var events: [ConsumptionEvent]

    init(query: String) {
        self.query = query
        let filter = HistorySearchFilter(text: query, scope: .named)
        self.filter = filter
        _events = Query(filter: filter.predicate)
    }

    var body: some View {
        if filter.apply(to: events).isEmpty {
            ContentUnavailableView.search(text: query)
                .accessibilityIdentifier("addDrink.searchEmpty")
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
        List { HistoryMatchesSection(query: "tys", unitSystem: .metric).brandRowBackground() }
            .brandListBackground()
    }
    .modelContainer(container)
}
