import Foundation

/// The texts of the Drinks by Day widget. `DrinksByDayIntent` names the same choices with the same keys, because
/// App Intents accepts only literals.
nonisolated struct DrinksByDayText: Equatable, Sendable {
    let type: String
    let days: String
    let period: String

    init(_ choice: DrinksByDayChoice) {
        type = choice.type?.shortTitle ?? String(localized: "history.search.scope.all")
        days = switch choice.days {
        case .everyDay: String(localized: "settings.reminder.days.everyDay")
        case .weekends: String(localized: "widget.drinksByDay.days.weekends")
        case .mondayToThursday: String(localized: "widget.drinksByDay.days.mondayToThursday")
        }
        period = switch choice.period {
        case .thisMonth: String(localized: "widget.drinksByDay.period.thisMonth")
        case .last30Days: String(localized: "widget.drinksByDay.period.last30Days")
        case .last90Days: String(localized: "widget.drinksByDay.period.last90Days")
        case .thisYear: String(localized: "widget.drinksByDay.period.thisYear")
        }
    }

    /// "Beer · Weekends"
    var title: String { String(format: String(localized: "widget.drinksByDay.choice"), type, days) }

    /// "18 drinks"
    static func drinks(_ result: DrinksByDayResult) -> String {
        String(localized: "insights.yourDrinks.phrase.drinks \(result.drinks)")
    }

    /// The number as it is written in `drinks(_:)`.
    static func number(_ result: DrinksByDayResult) -> String { result.drinks.formatted() }

    /// The text of `drinks(_:)` without the number.
    static func word(_ result: DrinksByDayResult) -> String {
        drinks(result).replacing(number(result), with: "").trimmingCharacters(in: .whitespaces)
    }

    /// "drinks · Last 90 Days", for a number that leaves no room for the word beside it.
    func wordAndPeriod(_ result: DrinksByDayResult) -> String {
        String(format: String(localized: "widget.drinksByDay.choice"), Self.word(result), period)
    }

    /// "on 12 days", nil without a drink.
    static func days(_ result: DrinksByDayResult) -> String? {
        result.days > 0 ? String(localized: "widget.drinksByDay.onDays \(result.days)") : nil
    }

    /// What VoiceOver reads for the whole widget.
    func spoken(_ content: DrinksByDayContent) -> String {
        switch content {
        case .result(let result):
            var total = Self.drinks(result)
            if let days = Self.days(result) {
                total = String(format: String(localized: "widget.drinksByDay.totals"), total, days)
            }
            return String(format: String(localized: "widget.drinksByDay.spoken"), type, days, period, total)
        case .openApp: return String(localized: "widget.outdated")
        case .placeholder: return String(localized: "widget.drinksByDay.title")
        }
    }
}
