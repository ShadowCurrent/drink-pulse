import Foundation
@testable import drinkpulse

/// The worked example of plan 0053 as logged events, in the calendar the view model uses.
@MainActor
enum YourDrinksFixture {
    typealias Serving = (name: String, category: DrinkCategory, volumeMl: Double, abv: Double)

    static let lager: Serving = ("Lager", .beer, 500, 0.05)
    static let redWine: Serving = ("Red Wine", .wine, 150, 0.13)
    static let whiskey: Serving = ("Whiskey", .whiskey, 40, 0.4)
    static let ginAndTonic: Serving = ("Gin & Tonic", .cocktail, 250, 0.08)

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .distantPast
    }

    static func event(_ serving: Serving, _ date: Date, _ quantity: Int = 1) -> ConsumptionEvent {
        ConsumptionEvent(consumptionDate: date, volumeMl: serving.volumeMl, abv: serving.abv, quantity: quantity,
                         category: serving.category, icon: "🍺", customName: serving.name)
    }

    static let now = date(2026, 12, 18, 20)

    static var december: [ConsumptionEvent] {
        [event(lager, date(2026, 12, 1)), event(lager, date(2026, 12, 2), 2), event(redWine, date(2026, 12, 5), 3),
         event(lager, date(2026, 12, 6)), event(whiskey, date(2026, 12, 6, 21)),
         event(redWine, date(2026, 12, 12), 2), event(ginAndTonic, date(2026, 12, 18))]
    }

    static var november: [ConsumptionEvent] {
        [event(lager, date(2026, 11, 7), 8), event(redWine, date(2026, 11, 14), 4)]
    }

    static func viewModel(_ events: [ConsumptionEvent], _ period: InsightsPeriod = .month,
                          unit: AlcoholUnit = .grams, guideline: GuidelineChoice = .who,
                          now: Date = now) -> InsightsViewModel {
        let vm = InsightsViewModel()
        vm.profile = UserProfile(guidelineChoice: guideline, alcoholUnit: unit)
        vm.now = now
        vm.period = period
        vm.events = events
        return vm
    }
}
