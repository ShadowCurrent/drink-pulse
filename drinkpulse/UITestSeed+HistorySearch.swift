#if DEBUG
import Foundation
import SwiftData

extension UITestSeed {
    /// Dataset `historysearch`: named drinks with several volumes and strengths, for the Add Drink
    /// history search. "tys" matches three rows: Tyskie 5.1 % (500 ml), Tyskie Klasyczne 5.6 % and
    /// Tyskie 5.0 % (330 ml). Pils has a strength off both picker grids and a volume Wine lacks.
    /// "Köstritzer" (430 days ago, outside the History list window) is found by "koest".
    @MainActor
    static func seedHistorySearch(into context: ModelContext) {
        let seeds: [(name: String?, daysAgo: Int, volumeMl: Double, abv: Double, category: DrinkCategory, icon: String)] = [
            ("Żywiec", 0, 500, 0.056, .beer, "🍺"),
            (nil, 1, 175, 0.13, .wine, "🍷"),
            ("Guinness", 1, 568, 0.042, .beer, "🍺"),
            ("Tyskie", 2, 330, 0.051, .beer, "🍺"),
            ("Pils", 3, 440, 0.0525, .beer, "🍺"),
            ("tyskie ", 4, 500, 0.051, .beer, "🍺"),
            ("Tyskie", 6, 500, 0.051, .beer, "🍺"),
            ("Tyskie Klasyczne", 9, 500, 0.056, .beer, "🍺"),
            ("IPA", 12, 330, 0.065, .beer, "🍺"),
            ("IPA", 20, 500, 0.055, .beer, "🍺"),
            ("Tyskie", 400, 330, 0.05, .beer, "🍺"),
            ("Tyskie", 410, 500, 0.05, .beer, "🍺"),
            ("Tyskie", 420, 330, 0.05, .beer, "🍺"),
            ("Köstritzer", 430, 500, 0.048, .beer, "🍺"),
        ]
        for seed in seeds {
            context.insert(ConsumptionEvent(
                consumptionDate: .now.addingTimeInterval(Double(-seed.daysAgo) * 86_400 - 60),
                volumeMl: seed.volumeMl, abv: seed.abv,
                category: seed.category, icon: seed.icon, customName: seed.name,
                notes: "note \(seed.daysAgo)", price: Double(seed.daysAgo), priceCurrency: "PLN"
            ))
        }
    }
}
#endif
