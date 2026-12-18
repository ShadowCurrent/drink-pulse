import Foundation
import SwiftData

// UI-test fixture compiles in Debug only (plan 0052, D0052-5).
#if DEBUG
extension UITestSeed {
    /// `yourdrinks`: the same figures on every calendar day. Today: 3 Lager and 2 Red Wine, so Week,
    /// Month and Year show 5 drinks on 1 day. 400 days ago: 4 Whiskey, so All Time shows 9 on 2.
    /// `yourdrinkshistory` adds drinks in two finished months, for the cards that compare months.
    @MainActor
    static func seedYourDrinks(into context: ModelContext) {
        let today = Date.now
        let past = Calendar.current.date(byAdding: .day, value: -400, to: today) ?? today
        context.insert(ConsumptionEvent(consumptionDate: today, volumeMl: 500, abv: 0.05, quantity: 3,
                                        category: .beer, icon: "🍺", customName: "Lager"))
        context.insert(ConsumptionEvent(consumptionDate: today, volumeMl: 150, abv: 0.13, quantity: 2,
                                        category: .wine, icon: "🍷", customName: "Red Wine"))
        context.insert(ConsumptionEvent(consumptionDate: past, volumeMl: 40, abv: 0.4, quantity: 4,
                                        category: .whiskey, icon: "🥃", customName: "Whiskey"))
        guard datasetArgument == "yourdrinkshistory" else { return }
        for (daysAgo, quantity) in [(100, 2), (200, 1)] {
            let day = Calendar.current.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            context.insert(ConsumptionEvent(consumptionDate: day, volumeMl: 250, abv: 0.08, quantity: quantity,
                                            category: .cocktail, icon: "🍸", customName: "Gin & Tonic"))
        }
    }
}
#endif
