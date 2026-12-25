import Foundation
import Testing
@testable import drinkpulse

/// Plan 0055: Today counts a drink on the day it has in its own zone.
/// WHO female, grams mode: a beer of 500 ml at 5 % is 19.725 g.
@MainActor
struct DashboardOwnDayTests {
    private static let beerGrams = 19.725

    private func drink(_ zone: String, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0,
                       ml: Double = 500, abv: Double = 0.05) -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: TestZone.date(zone, 2026, month, day, hour, minute),
            volumeMl: ml, abv: abv, category: .beer, icon: "🍺", timeZoneIdentifier: zone
        )
    }

    private func viewModel(phone: String, now: Date, _ events: [ConsumptionEvent]) -> DashboardViewModel {
        let vm = DashboardViewModel()
        vm.calendar = TestZone.calendar(phone)
        vm.now = now
        vm.profile = UserProfile(biologicalSex: .female, guidelineChoice: .who, alcoholUnit: .grams)
        vm.events = events
        return vm
    }

    private func bar(_ day: Int, of vm: DashboardViewModel) -> WeekBarEntry? {
        vm.weekBarData.first { vm.calendar.component(.day, from: $0.day) == day }
    }

    private func isEqual(_ grams: Double?, _ expected: Double) -> Bool {
        grams.map { abs($0 - expected) < 1e-9 } ?? false
    }

    @Test func aLateDrink_staysOnItsDay_afterFlyingEast() {
        let vm = viewModel(phone: "Europe/Istanbul", now: TestZone.date("Europe/Istanbul", 2026, 12, 25, 9),
                           [drink("Europe/Warsaw", 12, 24, 23, 30)])
        #expect(vm.todayGrams == 0)
        #expect(vm.todayDrinkCount == 0)
        #expect(isEqual(bar(24, of: vm)?.grams, Self.beerGrams))
        #expect(isEqual(bar(25, of: vm)?.grams, 0))
    }

    // MARK: - A drink dated tomorrow: Istanbul Wednesday 02:00, phone in New York on Tuesday 18:00

    private static let tuesdayEvening = TestZone.date("America/New_York", 2026, 12, 22, 18)
    private var tomorrowsDrink: ConsumptionEvent { drink("Europe/Istanbul", 12, 23, 2) }

    @Test func aDrinkDatedTomorrow_isNotToday_butCountsIn7And30Days() {
        let vm = viewModel(phone: "America/New_York", now: Self.tuesdayEvening, [tomorrowsDrink])
        #expect(vm.todayGrams == 0)
        #expect(vm.todayDrinkCount == 0)
        #expect(isEqual(vm.sevenDayGrams, Self.beerGrams))
        #expect(isEqual(vm.thirtyDayGrams, Self.beerGrams))
    }

    /// Q4: the rolling amounts count it at once, the bar waits for its day.
    @Test func theBarOfTomorrow_staysEmpty_untilThatDayStarts() {
        let vm = viewModel(phone: "America/New_York", now: Self.tuesdayEvening, [tomorrowsDrink])
        #expect(vm.weekBarData.allSatisfy { $0.grams == 0 })
        #expect(bar(23, of: vm)?.isFuture == true)
        vm.now = TestZone.date("America/New_York", 2026, 12, 23, 0)
        #expect(isEqual(bar(23, of: vm)?.grams, Self.beerGrams))
    }

    @Test func theSameDrink_countsOnce_whenItsDayArrives() {
        let vm = viewModel(phone: "America/New_York", now: TestZone.date("America/New_York", 2026, 12, 23, 8),
                           [tomorrowsDrink])
        #expect(isEqual(vm.todayGrams, Self.beerGrams))
        #expect(vm.todayDrinkCount == 1)
        #expect(isEqual(vm.sevenDayGrams, Self.beerGrams))
        #expect(isEqual(bar(22, of: vm)?.grams, 0))
    }

    @Test func streak_ignoresTomorrow() {
        let earlier = drink("America/New_York", 12, 19, 20)
        let vm = viewModel(phone: "America/New_York", now: Self.tuesdayEvening, [earlier])
        #expect(vm.currentStreakDays == 2)
        vm.events = [earlier, tomorrowsDrink]
        #expect(vm.currentStreakDays == 2)
    }

    // MARK: - Edges of the periods

    /// Phone in Istanbul on 22 December. The first drink has an instant inside the period and a day
    /// before it, the second one the reverse.
    @Test func sevenDays_useOwnDays_atTheOldEdge() {
        let vm = viewModel(phone: "Europe/Istanbul", now: TestZone.date("Europe/Istanbul", 2026, 12, 22, 12),
                           [drink("America/New_York", 12, 15, 23), drink("Asia/Tokyo", 12, 16, 2, ml: 1000)])
        #expect(isEqual(vm.sevenDayGrams, 2 * Self.beerGrams))
    }

    @Test func thirtyDays_useOwnDays_atTheOldEdge() {
        let vm = viewModel(phone: "Europe/Istanbul", now: TestZone.date("Europe/Istanbul", 2026, 12, 22, 12),
                           [drink("America/New_York", 11, 22, 23), drink("Asia/Tokyo", 11, 23, 2, ml: 1000)])
        #expect(isEqual(vm.thirtyDayGrams, 2 * Self.beerGrams))
    }

    @Test func thisWeek_usesOwnDays_atTheOldEdge() {
        let vm = viewModel(phone: "Europe/Istanbul", now: TestZone.date("Europe/Istanbul", 2026, 12, 22, 12),
                           [drink("America/New_York", 12, 20, 23), drink("Asia/Tokyo", 12, 21, 2, ml: 1000)])
        #expect(isEqual(vm.weeklyGrams, 2 * Self.beerGrams))
        #expect(isEqual(bar(21, of: vm)?.grams, 2 * Self.beerGrams))
    }

    /// Santiago has no midnight on 6 September, so that day starts at 01:00. The first day of the
    /// period still starts at 00:00, and its drinks belong to the period.
    @Test func periods_keepTheirFirstDay_whenTodayHasNoMidnight() {
        let now = TestZone.date("America/Santiago", 2026, 9, 6, 12)
        let vm = viewModel(phone: "America/Santiago", now: now, [drink("America/Santiago", 8, 31, 20)])
        #expect(isEqual(vm.sevenDayGrams, Self.beerGrams))
        vm.events = [drink("America/Santiago", 8, 8, 20)]
        #expect(isEqual(vm.thirtyDayGrams, Self.beerGrams))
    }

    /// The first log is on 20 December in its zone and on the 21st here: 20 and 21 are alcohol-free.
    @Test func alcoholFreeDays_startOnTheOwnDayOfTheFirstDrink() {
        let vm = viewModel(phone: "Europe/Istanbul", now: TestZone.date("Europe/Istanbul", 2026, 12, 22, 12),
                           [drink("Europe/Warsaw", 12, 20, 23, 30, abv: 0)])
        #expect(vm.currentStreakDays == 2)
        #expect(vm.soberDaysThisMonth == 2)
    }
}
