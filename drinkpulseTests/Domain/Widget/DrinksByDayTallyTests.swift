import Foundation
import Testing
@testable import drinkpulse

/// The count has to follow the rules of Your Drinks, which the tests ask for and do not repeat.
@MainActor
struct DrinksByDayTallyTests {
    private typealias Fixture = DrinkStatisticsFixture
    private static let calendar = DrinkStatisticsFixture.calendar
    private static let now = DrinkStatisticsFixture.now

    private func tally(_ events: [ConsumptionEvent], _ choice: DrinksByDayChoice, now: Date = now) -> DrinksByDayResult? {
        var tally = DrinksByDayTally(choice: choice, now: now, calendar: Self.calendar)
        for event in events { tally.add(event) }
        return tally.result
    }

    private func event(_ day: Int = 5, category: DrinkCategory = .beer, volumeMl: Double = 500, abv: Double = 0.05,
                       quantity: Int = 1) -> ConsumptionEvent {
        StoredDrink(date: Fixture.date(2026, 12, day), category: category, volumeMl: volumeMl, abv: abv,
                    quantity: quantity).event
    }

    // MARK: - One drink at a time, against LoggedDrink

    @Test(arguments: DrinkCategory.allCases) func aCategory_countsForTheTypeOfLoggedDrink(category: DrinkCategory) throws {
        let event = event(category: category)
        let logged = try #require(LoggedDrink(event, calendar: Self.calendar))
        for type in DrinkTypeGroup.allCases {
            let result = tally([event], DrinksByDayChoice(type: type, days: .everyDay, period: .last90Days))
            #expect(result?.drinks == (logged.type == type ? 1 : 0))
        }
        #expect(tally([event], .everything)?.drinks == 1)
    }

    /// 0 %, noise around 0 %, "less than 0.5 %", a strength that is no number, and amounts that are no drink.
    @Test(arguments: [
        (500, 0, 1), (500, -0.01, 1), (500, 0.000_000_001, 1), (500, 0.0001, 1), (500, 0.005, 1), (500, 0.4, 2),
        (500, .nan, 1), (0, 0.05, 1), (-500, 0.05, 1), (.nan, 0.05, 1), (.infinity, 0.05, 1), (500, 0.05, 0),
        (500, 0.05, -3), (500, 0.05, 1000), (500, 0.05, 5000), (500, 0.05, .max)
    ] as [(Double, Double, Int)])
    func aDrink_countsAsInLoggedDrink(volumeMl: Double, abv: Double, quantity: Int) {
        let event = event(volumeMl: volumeMl, abv: abv, quantity: quantity)
        let logged = LoggedDrink(event, calendar: Self.calendar)
        #expect(tally([event], .everything) == DrinksByDayResult(drinks: logged?.count ?? 0, days: logged == nil ? 0 : 1))
    }

    // MARK: - Days

    @Test func days_areCountedOnce_andOnlyWithACountedDrink() {
        let events = [
            event(5), event(5, quantity: 3), event(6, category: .wine), event(7, abv: 0), event(18), event(18, category: .cider)
        ]
        #expect(tally(events, .everything) == DrinksByDayResult(drinks: 7, days: 3))
        let beer = DrinksByDayChoice(type: .beerCider, days: .weekends, period: .thisMonth)
        #expect(tally(events, beer) == DrinksByDayResult(drinks: 6, days: 2))
        let others = DrinksByDayChoice(type: nil, days: .mondayToThursday, period: .thisMonth)
        #expect(tally(events, others) == DrinksByDayResult(drinks: 0, days: 0))
    }

    @Test func withoutDrinks_isZero() {
        #expect(tally([], .everything) == DrinksByDayResult(drinks: 0, days: 0))
    }

    // MARK: - Against the Your Drinks screen

    /// Drinks in zones on both sides, 0 % drinks, one of tomorrow, one of the next month and one with a wrong date.
    private func history(around now: Date) -> [ConsumptionEvent] {
        let zones = ["Europe/Warsaw", "Pacific/Kiritimati", "Pacific/Pago_Pago", nil]
        let hours = (-2...420).map { now.addingTimeInterval(Double(-$0) * 21 * 3600) }
        return hours.enumerated().map { index, date in
            StoredDrink(date: date, zone: zones[index % 4],
                        category: DrinkCategory.allCases[index % DrinkCategory.allCases.count],
                        abv: index % 5 == 0 ? 0 : 0.05, quantity: 1 + index % 4).event
        } + [StoredDrink(date: Fixture.date(2031, 1, 1)).event]
    }

    @Test(arguments: [
        DrinkStatisticsFixture.now, DrinkStatisticsFixture.date(2026, 12, 31, 20),
        DrinkStatisticsFixture.date(2027, 1, 1, 1), DrinkStatisticsFixture.date(2026, 3, 29, 3)
    ])
    func monthAndYear_equalYourDrinks(now: Date) {
        let viewModel = InsightsViewModel()
        viewModel.calendar = Self.calendar
        viewModel.now = now
        viewModel.events = history(around: now)
        for (period, own) in [(InsightsPeriod.month, DrinksByDayChoice.Period.thisMonth), (.year, .thisYear)] {
            viewModel.period = period
            let report = viewModel.yourDrinks
            #expect(report.drinkCount > 0)
            #expect(tally(viewModel.events, DrinksByDayChoice(type: nil, days: .everyDay, period: own), now: now)
                == DrinksByDayResult(drinks: report.drinkCount, days: report.dayCount))
            for part in report.split.parts {
                #expect(tally(viewModel.events, DrinksByDayChoice(type: part.type, days: .everyDay, period: own), now: now)?
                    .drinks == part.count)
            }
        }
    }
}
