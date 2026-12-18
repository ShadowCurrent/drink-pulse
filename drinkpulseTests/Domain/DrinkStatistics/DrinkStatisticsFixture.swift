import Foundation
@testable import drinkpulse

/// The worked example of plan 0053 ("Calculation rules, for hand verification"): today is Friday
/// 18 December 2026; December holds 233.5 ml of pure alcohol, November 278 ml.
enum DrinkStatisticsFixture {
    static let calendar = makeCalendar("Europe/Warsaw")

    static func makeCalendar(_ zone: String, firstWeekday: Int = 2) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone) ?? .gmt
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0,
                     in calendar: Calendar = calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))
            ?? .distantPast
    }

    static func day(_ year: Int, _ month: Int, _ day: Int, in calendar: Calendar = calendar) -> Date {
        calendar.startOfDay(for: date(year, month, day, in: calendar))
    }

    static func drink(_ date: Date, name: String? = nil, category: DrinkCategory = .beer, volumeMl: Double = 500,
                      abv: Double = 0.05, count: Int = 1, in calendar: Calendar = calendar) -> LoggedDrink {
        LoggedDrink(day: calendar.startOfDay(for: date), date: date, name: name, category: category, icon: "🍺",
                    volumeMl: volumeMl, abv: abv, count: count)
    }

    static func lager(_ date: Date, _ count: Int = 1) -> LoggedDrink {
        drink(date, name: "Lager", count: count)
    }

    static func redWine(_ date: Date, _ count: Int = 1) -> LoggedDrink {
        drink(date, name: "Red Wine", category: .wine, volumeMl: 150, abv: 0.13, count: count)
    }

    static func whiskey(_ date: Date) -> LoggedDrink {
        drink(date, name: "Whiskey", category: .whiskey, volumeMl: 40, abv: 0.4)
    }

    static func ginAndTonic(_ date: Date) -> LoggedDrink {
        drink(date, name: "Gin & Tonic", category: .cocktail, volumeMl: 250, abv: 0.08)
    }

    static let now = date(2026, 12, 18, 20)

    static let december: [LoggedDrink] = [
        lager(date(2026, 12, 1)),
        lager(date(2026, 12, 2), 2),
        redWine(date(2026, 12, 5), 3),
        lager(date(2026, 12, 6)), whiskey(date(2026, 12, 6, 21)),
        redWine(date(2026, 12, 12), 2),
        ginAndTonic(date(2026, 12, 18)),
    ]

    static let november: [LoggedDrink] = [lager(date(2026, 11, 7), 8), redWine(date(2026, 11, 14), 4)]
}
