import SwiftUI
import SwiftData

/// The "From your history" rows for a non-empty Add Drink search.
struct HistoryMatchesSection: View {
    let query: String
    let unitSystem: UnitSystem
    @Query private var events: [ConsumptionEvent]

    init(query: String, unitSystem: UnitSystem) {
        self.query = query
        self.unitSystem = unitSystem
        _events = Query(
            filter: HistorySearchFilter(text: query, scope: .named).predicate,
            sort: \ConsumptionEvent.consumptionDate,
            order: .reverse
        )
    }

    var body: some View {
        let drinks = HistoryDrinkMatches.make(from: events)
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

/// The no-results state, shown only when the history has no match either.
struct HistoryNoMatchOverlay: View {
    let query: String
    @Query private var events: [ConsumptionEvent]

    init(query: String) {
        self.query = query
        var descriptor = FetchDescriptor<ConsumptionEvent>(
            predicate: HistorySearchFilter(text: query, scope: .named).predicate
        )
        descriptor.fetchLimit = 1
        _events = Query(descriptor)
    }

    var body: some View {
        if events.isEmpty {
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
