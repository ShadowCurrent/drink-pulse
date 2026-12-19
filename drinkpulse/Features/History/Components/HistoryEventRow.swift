import SwiftUI
import SwiftData

/// One drink in the History list, search results and calendar day. Tapping asks the UIKit
/// navigator to push Edit Drink (ADR-0015); a navigation link has no `NavigationStack` to push
/// onto under the UIKit header and renders dimmed.
struct HistoryEventRow: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.healthService) private var healthService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drinkLogged) private var drinkLogged
    @Environment(\.historyNavigation) private var navigation

    let event: ConsumptionEvent
    let unitContext: RowUnitContext
    /// The active search; its match in the name is drawn in bold.
    var searchQuery = ""

    var body: some View {
        // A row can still be built from a stale `@Query` array after its event was deleted and
        // saved (Delete All Data). Its unloaded attributes would trap, and the next query update
        // removes the row anyway, so it renders nothing in between.
        if !event.isDetached {
            content
        }
    }

    private var content: some View {
        // The default button style keeps the List's row tap highlight.
        Button {
            navigation.push(.editEvent(EditEventRoute(uuid: event.uuid)))
        } label: {
            HStack {
                EventRow(event: event, unitContext: unitContext, searchQuery: searchQuery)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Color.primary)
            .contentShape(.rect)
        }
        .accessibilityHint(String(localized: "history.row.editHint"))
        .accessibilityIdentifier(HistoryAccessibilityID.row(marker: LowAlcoholChoice(abv: event.abv)))
        .historyRowActions(for: event, in: modelContext,
                          healthService: healthService, reduceMotion: reduceMotion,
                          drinkLogged: drinkLogged)
    }
}

#Preview {
    let container = try! ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let beer = ConsumptionEvent.previewBeer
    let wine = ConsumptionEvent.previewWine
    container.mainContext.insert(beer)
    container.mainContext.insert(wine)
    return List {
        Section {
            HistoryEventRow(event: beer, unitContext: RowUnitContext(nil))
            HistoryEventRow(event: wine, unitContext: RowUnitContext(nil))
        }
    }
    .listStyle(.insetGrouped)
    .modelContainer(container)
}
