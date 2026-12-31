import Foundation
import SwiftData

// Debug only (plan 0052, D0052-5). Release needs no stub: only `seedFixtures` calls these, and that has one.
#if DEBUG
extension UITestSeed {
    /// Test hooks for the drink list, honored only with `-dp_uitest`, with any dataset:
    /// - `-dp_uitest_hidden_types <raw values joined by commas, or all>`
    /// - `-dp_uitest_template_layout <ownSection|byCategory>`
    /// - `-dp_uitest_hide_recent YES`
    static func applyDrinkListArguments(_ arguments: [String], to profile: UserProfile) {
        guard arguments.contains("-dp_uitest") else { return }
        func value(after flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
            return arguments[index + 1]
        }
        if let types = value(after: "-dp_uitest_hidden_types") {
            let hidden = types == "all"
                ? DrinkCategory.allCases
                : types.split(separator: ",").compactMap { DrinkCategory(rawValue: String($0)) }
            for type in hidden { profile.setHidden(true, type: type) }
        }
        if let layout = value(after: "-dp_uitest_template_layout").flatMap(TemplateLayout.init(rawValue:)) {
            profile.templateLayout = layout
        }
        if value(after: "-dp_uitest_hide_recent")?.uppercased() == "YES" { profile.showsRecent = false }
    }

    /// Dataset `templates`: visible House Lager and Cellar Red (with price and notes), hidden Zubr, and
    /// two drinks of now: one logged from House Lager, with a price and notes of its own, and, a minute
    /// older, one unnamed cider.
    static func seedTemplates(into context: ModelContext) {
        let lager = DrinkTemplate(name: "House Lager", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺")
        context.insert(lager)
        context.insert(DrinkTemplate(name: "Cellar Red", category: .wine, defaultVolumeMl: 175, abv: 0.135, icon: "🍷",
                                     price: 7.5, priceCurrency: "EUR", notes: "Cellar"))
        context.insert(DrinkTemplate(name: "Zubr", category: .beer, defaultVolumeMl: 330, abv: 0.06, icon: "🍺",
                                     isArchived: true))
        let now = Date.now
        context.insert(ConsumptionEvent(consumptionDate: now, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺",
                                        template: lager, customName: "House Lager", notes: "On the porch",
                                        price: 4.5, priceCurrency: "EUR"))
        context.insert(ConsumptionEvent(consumptionDate: now.addingTimeInterval(-60), volumeMl: 500, abv: 0.045,
                                        category: .cider, icon: "🍏"))
    }
}
#endif
