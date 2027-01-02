import SwiftUI
import WidgetKit

private extension DrinksByDayEntry {
    static func count(_ drinks: Int, _ days: Int, _ choice: DrinksByDayChoice) -> DrinksByDayEntry {
        DrinksByDayEntry(date: .now, choice: choice, content: .result(DrinksByDayResult(drinks: drinks, days: days)))
    }

    /// A number, the longest texts, one drink, a real 0, "open the app", and the placeholder.
    static var states: [DrinksByDayEntry] {
        let beer = DrinksByDayChoice(type: .beerCider, days: .weekends, period: .last90Days)
        let longest = DrinksByDayChoice(type: .spirits, days: .mondayToThursday, period: .last90Days)
        return [
            count(18, 12, beer),
            count(1234, 208, longest),
            count(1, 1, .standard),
            count(123, 60, longest),
            count(0, 0, beer),
            DrinksByDayEntry(date: .now, choice: beer, content: .openApp),
            DrinksByDayEntry(date: .now, choice: beer, content: .placeholder),
        ]
    }
}

#Preview("Small", as: .systemSmall) { DrinksByDayWidget() } timeline: {
    for entry in DrinksByDayEntry.states { entry }
}
