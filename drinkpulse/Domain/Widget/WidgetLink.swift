import Foundation

/// The link of the widget. The scheme is not registered: a widget opens its own app without it, and
/// no other app or web page can open Add Drink.
nonisolated enum WidgetLink {
    private static let scheme = "drinkpulse"
    private static let addDrinkHost = "add-drink"

    static let addDrinkURL = URL(string: "\(scheme)://\(addDrinkHost)")

    static func isAddDrink(_ url: URL) -> Bool {
        url.scheme == scheme && url.host() == addDrinkHost
    }
}
