import Foundation
import SwiftData

// UI-test fixture compiles in Debug only (plan 0052, D0052-5).
#if DEBUG
extension UITestSeed {
    static var isYourDrinksDataset: Bool {
        ["yourdrinks", "yourdrinkshistory", "alcoholfreedrinks", "samenamedrinks", "categorynames"]
            .contains(datasetArgument)
    }

    /// `yourdrinks`: the same figures on every calendar day. Today: 3 Lager and 2 Red Wine, so Week,
    /// Month and Year show 5 drinks on 1 day. 400 days ago: 4 Whiskey, so All Time shows 9 on 2.
    /// `yourdrinkshistory` adds drinks in two finished months, for the cards that compare months, and 2 Lager Zero
    /// yesterday, for the audit of the alcohol-free card.
    /// `alcoholfreedrinks` has only 1 Lager 3 days ago and 2 Lager Zero (0 %) yesterday.
    /// `samenamedrinks` has only Lager, today: 2 of 500 ml and 1 of 330 ml at 5 %, 1 of 500 ml at 6 %.
    /// `categorynames` has only drinks of today at 5 %: 3 unnamed beers, 2 beers named "beer", 2 wines named "Beer"
    /// and 1 unnamed wine.
    @MainActor
    static func seedYourDrinks(into context: ModelContext) {
        let today = Date.now
        if datasetArgument == "alcoholfreedrinks" {
            for (daysAgo, quantity, abv, name) in [(3, 1, 0.05, "Lager"), (1, 2, 0, "Lager Zero")] {
                let day = Calendar.current.date(byAdding: .day, value: -daysAgo, to: today) ?? today
                context.insert(ConsumptionEvent(consumptionDate: day, volumeMl: 500, abv: abv, quantity: quantity,
                                                category: .beer, icon: "🍺", customName: name))
            }
            return
        }
        if datasetArgument == "samenamedrinks" {
            for (volumeMl, abv, quantity) in [(500.0, 0.05, 2), (330, 0.05, 1), (500, 0.06, 1)] {
                context.insert(ConsumptionEvent(consumptionDate: today, volumeMl: volumeMl, abv: abv, quantity: quantity,
                                                category: .beer, icon: "🍺", customName: "Lager"))
            }
            return
        }
        if datasetArgument == "categorynames" {
            let drinks: [(String?, DrinkCategory, String, Int)] = [
                (nil, .beer, "🍺", 3), ("beer", .beer, "🍺", 2), ("Beer", .wine, "🍷", 2), (nil, .wine, "🍷", 1),
            ]
            for (name, category, icon, quantity) in drinks {
                context.insert(ConsumptionEvent(consumptionDate: today, volumeMl: 330, abv: 0.05, quantity: quantity,
                                                category: category, icon: icon, customName: name))
            }
            return
        }
        let past = Calendar.current.date(byAdding: .day, value: -400, to: today) ?? today
        context.insert(ConsumptionEvent(consumptionDate: today, volumeMl: 500, abv: 0.05, quantity: 3,
                                        category: .beer, icon: "🍺", customName: "Lager"))
        context.insert(ConsumptionEvent(consumptionDate: today, volumeMl: 150, abv: 0.13, quantity: 2,
                                        category: .wine, icon: "🍷", customName: "Red Wine"))
        context.insert(ConsumptionEvent(consumptionDate: past, volumeMl: 40, abv: 0.4, quantity: 4,
                                        category: .whiskey, icon: "🥃", customName: "Whiskey"))
        guard datasetArgument == "yourdrinkshistory" else { return }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today
        context.insert(ConsumptionEvent(consumptionDate: yesterday, volumeMl: 500, abv: 0, quantity: 2,
                                        category: .beer, icon: "🍺", customName: "Lager Zero"))
        for (daysAgo, quantity) in [(100, 2), (200, 1)] {
            let day = Calendar.current.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            context.insert(ConsumptionEvent(consumptionDate: day, volumeMl: 250, abv: 0.08, quantity: quantity,
                                            category: .cocktail, icon: "🍸", customName: "Gin & Tonic"))
        }
    }
}
#endif
