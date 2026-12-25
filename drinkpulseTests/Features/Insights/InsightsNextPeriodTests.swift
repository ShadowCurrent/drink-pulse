import Foundation
import Testing
@testable import drinkpulse

/// The phone is in New York, where it is still the day before the own day of a drink logged in Istanbul.
@MainActor
struct InsightsNextPeriodTests {
    private static let newYork = "America/New_York"
    private static let istanbul = "Europe/Istanbul"
    private let beerGrams = 19.725

    /// 500 ml of 5 % at that local time in `zone`.
    private func beer(_ zone: String, _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> ConsumptionEvent {
        ConsumptionEvent(consumptionDate: TestZone.date(zone, year, month, day, hour), volumeMl: 500, abv: 0.05,
                         category: .beer, icon: "🍺", timeZoneIdentifier: zone)
    }

    private func viewModel(_ period: InsightsPeriod, now: Date, events: [ConsumptionEvent]) -> InsightsViewModel {
        let vm = InsightsViewModel()
        vm.calendar = TestZone.calendar(Self.newYork)
        vm.now = now
        vm.period = period
        vm.profile = UserProfile(guidelineChoice: .who, alcoholUnit: .grams)
        vm.events = events
        return vm
    }

    /// Each pair is (now in New York, drink in Istanbul).
    /// week:  Sun 3 Jan 2027 18:00  | Mon 4 Jan 02:00 (weeks start on Monday)
    /// month: Mon 30 Nov 2026 18:00 | Tue 1 Dec 02:00
    /// year:  Thu 31 Dec 2026 18:00 | Fri 1 Jan 2027 02:00
    private func viewModel(_ period: InsightsPeriod, older: [ConsumptionEvent] = []) -> InsightsViewModel {
        switch period {
        case .week:
            viewModel(period, now: TestZone.date(Self.newYork, 2027, 1, 3, 18), events: [beer(Self.istanbul, 2027, 1, 4, 2)] + older)
        case .month:
            viewModel(period, now: TestZone.date(Self.newYork, 2026, 11, 30, 18), events: [beer(Self.istanbul, 2026, 12, 1, 2)] + older)
        case .year, .allTime:
            viewModel(period, now: TestZone.date(Self.newYork, 2026, 12, 31, 18), events: [beer(Self.istanbul, 2027, 1, 1, 2)] + older)
        }
    }

    /// Tuesday 22 December 18:00, with a beer dated Wednesday 23 December.
    private func sameWeek(_ period: InsightsPeriod, older: [ConsumptionEvent] = []) -> InsightsViewModel {
        viewModel(period, now: TestZone.date(Self.newYork, 2026, 12, 22, 18), events: [beer(Self.istanbul, 2026, 12, 23, 2)] + older)
    }

    // MARK: - Navigation

    @Test(arguments: [InsightsPeriod.week, .month, .year])
    func forward_goesToTheNextPeriod_andNoFurther(period: InsightsPeriod) {
        let vm = viewModel(period)
        #expect(vm.activeOffset == 0)
        #expect(vm.periodTotalGrams == 0)
        #expect(vm.maxAllowedOffset == 1)
        vm.navigateNext()
        vm.navigateNext()
        #expect(vm.activeOffset == 1)
        #expect(abs(vm.periodTotalGrams - beerGrams) < 1e-9)
        #expect(vm.yourDrinks.drinkCount == 1)
        #expect(vm.drinkFreeDays.total == 0)
    }

    @Test func midnight_keepsTheShownPeriod() {
        let vm = viewModel(.week)
        vm.navigateNext()
        let shown = vm.rangeLabel
        #expect(vm.activeOffset == 1)
        vm.now = TestZone.date(Self.newYork, 2027, 1, 4, 0, 1)
        #expect(vm.activeOffset == 0)
        #expect(vm.rangeLabel == shown)
        #expect(abs(vm.periodTotalGrams - beerGrams) < 1e-9)
        #expect(vm.maxAllowedOffset == 0)
    }

    /// Each period moves by itself, also one that is not on screen.
    @Test func midnight_keepsTheShownPeriod_inEveryScope() {
        let vm = viewModel(.month, older: [beer(Self.newYork, 2026, 12, 1)])
        vm.now = TestZone.date(Self.newYork, 2026, 12, 31, 18)
        vm.events = [beer(Self.istanbul, 2027, 1, 1, 2)]
        vm.navigateNext()
        vm.period = .year
        vm.navigateNext()
        #expect(vm.monthOffset == 1)
        #expect(vm.yearOffset == 1)
        vm.now = TestZone.date(Self.newYork, 2027, 1, 1, 0, 1)
        #expect(vm.monthOffset == 0)
        #expect(vm.yearOffset == 0)
    }

    @Test func midnight_onAPastPeriod_behavesAsBefore() {
        let vm = viewModel(.week, older: [beer(Self.newYork, 2026, 12, 10)])
        vm.navigatePrev()
        #expect(vm.activeOffset == -1)
        vm.now = TestZone.date(Self.newYork, 2027, 1, 4, 0, 1)
        #expect(vm.activeOffset == -1)
    }

    @Test func midnight_onTheCurrentPeriod_staysOnTheCurrentOne() {
        let vm = viewModel(.week)
        vm.now = TestZone.date(Self.newYork, 2027, 1, 4, 0, 1)
        #expect(vm.activeOffset == 0)
        #expect(abs(vm.periodTotalGrams - beerGrams) < 1e-9)
    }

    @Test func zoneChange_onTheNextPeriod_keepsIt() {
        let vm = viewModel(.week)
        vm.navigateNext()
        let shown = vm.rangeLabel
        vm.calendar = TestZone.calendar(Self.istanbul)
        #expect(vm.activeOffset == 0)
        #expect(vm.rangeLabel == shown)
        #expect(abs(vm.periodTotalGrams - beerGrams) < 1e-9)
    }

    /// A phone that was off during a flight: the view sets the calendar first and then the time.
    @Test func zoneChangeAndMidnight_onTheNextPeriod_keepIt() {
        let vm = viewModel(.week)
        vm.navigateNext()
        let shown = vm.rangeLabel
        vm.calendar = TestZone.calendar("America/Los_Angeles")
        #expect(vm.activeOffset == 1)
        vm.now = TestZone.date("America/Los_Angeles", 2027, 1, 4, 0, 1)
        #expect(vm.activeOffset == 0)
        #expect(vm.rangeLabel == shown)
    }

    @Test func deletingTheDrink_returnsToTheCurrentPeriod() {
        let older = beer(Self.newYork, 2026, 12, 10)
        let vm = viewModel(.week, older: [older])
        vm.navigateNext()
        #expect(vm.activeOffset == 1)
        vm.events = [older]
        #expect(vm.activeOffset == 0)
        #expect(vm.maxAllowedOffset == 0)
    }

    @Test func jumpToNow_returnsFromTheNextPeriod() {
        let vm = viewModel(.week)
        vm.navigateNext()
        #expect(!vm.isCurrentPeriod)
        vm.jumpToNow()
        #expect(vm.isCurrentPeriod)
    }

    @Test(arguments: [InsightsPeriod.week, .month, .year])
    func onlyDrinkIsTomorrow_minOffsetIsZero(period: InsightsPeriod) {
        let vm = viewModel(period)
        #expect(vm.minAllowedOffset == 0)
        vm.navigatePrev()
        #expect(vm.activeOffset == 0)
    }

    @Test func onlyDrinkIsTomorrow_allTimeShowsIt() {
        #expect(abs(viewModel(.allTime).periodTotalGrams - beerGrams) < 1e-9)
    }

    // MARK: - The last day

    @Test func sameWeek_reachesTomorrow_withoutANextWeek() {
        let vm = sameWeek(.week)
        #expect(vm.maxAllowedOffset == 0)
        #expect(vm.lastDay == TestZone.date(Self.newYork, 2026, 12, 23, 0))
        #expect(abs(vm.weekdayAverages[2].averageGrams - beerGrams) < 1e-9)
        for period in [InsightsPeriod.year, .allTime] {
            vm.period = period
            #expect(vm.maxAllowedOffset == 0)
            #expect(abs(vm.periodTotalGrams - beerGrams) < 1e-9)
            #expect(vm.yourDrinks.drinkCount == 1)
        }
    }

    /// Q7: the total and the trend agree, so the same amount as last week is no change.
    @Test func trend_countsTomorrow() {
        let vm = sameWeek(.week, older: [beer(Self.newYork, 2026, 12, 15)])
        #expect(vm.prevPeriodTotalGrams > 0)
        #expect(abs(vm.trendFraction) < 1e-9)
    }

    /// Monday is alcohol-free, Tuesday is running, Wednesday has not arrived.
    @Test(arguments: [0.05, 0])
    func tomorrow_isNotAlcoholFree_andNotInAStreak(abv: Double) {
        let vm = sameWeek(.week, older: [beer(Self.newYork, 2026, 12, 20)])
        vm.events[0].abv = abv
        vm.events = vm.events
        for period in [InsightsPeriod.week, .allTime] {
            vm.period = period
            #expect(vm.drinkFreeDays.count == 1)
            #expect(vm.longestSoberStreak == 1)
            #expect(vm.yourDrinks.alcoholFree?.free == 1)
        }
    }

    /// The cached report of Your Drinks has to notice a new last day.
    @Test func yourDrinks_followsTheLastDay() {
        let vm = viewModel(.allTime, now: TestZone.date(Self.newYork, 2026, 12, 19, 18),
                           events: [beer(Self.istanbul, 2026, 12, 23, 2), beer(Self.newYork, 2026, 12, 15)])
        #expect(vm.yourDrinks.drinkCount == 1)
        vm.now = TestZone.date(Self.newYork, 2026, 12, 22, 18)
        #expect(vm.yourDrinks.drinkCount == 2)
    }

    @Test func withoutADrinkDatedTomorrow_lastDayIsNow() {
        let now = TestZone.date(Self.newYork, 2026, 12, 31, 18)
        let vm = viewModel(.year, now: now, events: [beer(Self.newYork, 2026, 12, 30), beer(Self.newYork, 2030, 1, 1)])
        #expect(vm.lastDay == now)
        #expect(vm.effectiveDateRange.upperBound == now)
        #expect(vm.maxAllowedOffset == 0)
        vm.navigateNext()
        #expect(vm.activeOffset == 0)
        vm.now = now + 60
        #expect(vm.lastDay == now + 60)
    }
}
