import Foundation

nonisolated extension DrinkTypeGroup {
    /// One word for legends and chart rows; `title` is the full name ("Beer & Cider").
    var shortTitle: String {
        switch self {
        case .beerCider: String(localized: "insights.yourDrinks.type.beer")
        case .wine: String(localized: "insights.yourDrinks.type.wine")
        case .mixed: String(localized: "insights.yourDrinks.type.mixed")
        case .spirits: String(localized: "insights.yourDrinks.type.spirits")
        }
    }

    /// The name inside a sentence ("mostly less mixed drinks").
    var nameInSentence: String {
        switch self {
        case .beerCider: String(localized: "insights.yourDrinks.change.main.beer")
        case .wine: String(localized: "insights.yourDrinks.change.main.wine")
        case .mixed: String(localized: "insights.yourDrinks.change.main.mixed")
        case .spirits: String(localized: "insights.yourDrinks.change.main.spirits")
        }
    }
}
