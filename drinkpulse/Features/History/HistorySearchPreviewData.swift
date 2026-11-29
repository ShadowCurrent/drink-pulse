import SwiftData
import Foundation

#if DEBUG
/// In-memory sample data for the History previews (Debug only).
enum HistorySearchPreviewData {
    @MainActor
    static func container() -> ModelContainer {
        let container = try! ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let old = Calendar.current.date(byAdding: .day, value: -200, to: .now) ?? .now
        let seeds: [(String?, Date, Double)] = [
            ("Guinness", .now, 500), ("Tyskie", old, 500), (nil, .now, 330)
        ]
        for (name, date, volume) in seeds {
            container.mainContext.insert(ConsumptionEvent(
                consumptionDate: date, volumeMl: volume, abv: 0.05,
                category: .beer, icon: "🍺", customName: name
            ))
        }
        return container
    }

    /// A container with no events, for the empty-state preview.
    @MainActor
    static func emptyContainer() -> ModelContainer {
        try! ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }
}
#endif
