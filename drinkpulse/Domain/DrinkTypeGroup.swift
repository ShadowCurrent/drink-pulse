import Foundation

/// The four drink types: sections of the Add Drink list (titles and presets in
/// `Features/AddDrink/`) and the types of the Your Drinks statistics.
nonisolated enum DrinkTypeGroup: CaseIterable, Sendable {
    case beerCider, wine, spirits, mixed

    /// Stack and legend order of the charts. The chart colours were checked for colour-vision
    /// deficiency in this order.
    static let chartOrder: [DrinkTypeGroup] = [.beerCider, .wine, .mixed, .spirits]

    /// Every category has exactly one type. Cognac has no own Add Drink row but is a spirit.
    init(category: DrinkCategory) {
        switch category {
        case .beer, .cider: self = .beerCider
        case .wine, .champagne, .fortifiedWine: self = .wine
        case .spirits, .brandy, .cognac, .vodka, .whiskey, .tequila, .shot, .liqueur: self = .spirits
        case .cocktail, .alcopop, .hotDrink, .custom: self = .mixed
        }
    }
}
