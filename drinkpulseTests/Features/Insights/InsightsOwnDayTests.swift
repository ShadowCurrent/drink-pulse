import Foundation
import Testing
@testable import drinkpulse

/// Insights counts a drink on the calendar day of its own zone, whatever day that instant has on the phone.
@MainActor
struct InsightsOwnDayTests {
    /// 1 January 2027 at noon on the phone, with one beer (500 ml, 5 %, 5.00) from another zone.
    private func viewModel(phone: String, drink: Date, zone: String) -> InsightsViewModel {
        let vm = InsightsViewModel()
        vm.calendar = TestZone.calendar(phone)
        vm.now = TestZone.date(phone, 2027, 1, 1)
        vm.profile = UserProfile(guidelineChoice: .who, alcoholUnit: .grams)
        vm.events = [ConsumptionEvent(consumptionDate: drink, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺",
                                      price: 5, timeZoneIdentifier: zone)]
        return vm
    }

    private func expectEmpty(_ vm: InsightsViewModel) {
        #expect(vm.periodTotalGrams == 0)
        #expect(vm.periodSpend == nil)
        #expect(vm.heaviestDay == nil)
        #expect(vm.yourDrinks.drinkCount == 0)
    }

    private func expectBeer(_ vm: InsightsViewModel, on day: Date) {
        #expect(abs(vm.periodTotalGrams - 19.725) < 1e-9)
        #expect(vm.periodSpend == 5)
        #expect(vm.heaviestDay?.date == day)
        #expect(vm.yourDrinks.drinkCount == 1)
    }

    /// 31 December 23:30 in Warsaw is 1 January 01:30 in Istanbul.
    @Test(arguments: [InsightsPeriod.month, .year])
    func warsawDrink_staysInTheOldYear_onAPhoneInIstanbul(period: InsightsPeriod) {
        let vm = viewModel(phone: "Europe/Istanbul", drink: TestZone.date("Europe/Warsaw", 2026, 12, 31, 23, 30),
                           zone: "Europe/Warsaw")
        vm.period = period
        expectEmpty(vm)
        #expect(vm.minAllowedOffset == -1)
        vm.navigatePrev()
        expectBeer(vm, on: TestZone.date("Europe/Istanbul", 2026, 12, 31, 0))
    }

    /// 1 January 00:30 in Istanbul is 31 December 22:30 in Warsaw.
    @Test(arguments: [InsightsPeriod.month, .year])
    func istanbulDrink_isInTheNewYear_onAPhoneInWarsaw(period: InsightsPeriod) {
        let vm = viewModel(phone: "Europe/Warsaw", drink: TestZone.date("Europe/Istanbul", 2027, 1, 1, 0, 30),
                           zone: "Europe/Istanbul")
        vm.period = period
        #expect(vm.minAllowedOffset == 0)
        expectBeer(vm, on: TestZone.date("Europe/Warsaw", 2027, 1, 1, 0))
    }

    @Test func allTime_startsOnTheOwnDay() {
        let vm = viewModel(phone: "Europe/Istanbul", drink: TestZone.date("Europe/Warsaw", 2026, 12, 31, 23, 30),
                           zone: "Europe/Warsaw")
        vm.period = .allTime
        #expect(vm.activeDateRange.lowerBound == TestZone.date("Europe/Istanbul", 2026, 12, 31, 0))
        expectBeer(vm, on: TestZone.date("Europe/Istanbul", 2026, 12, 31, 0))
    }

    /// The amounts are kept per start of day, so a new calendar has to move them; the own day stays 31 December.
    @Test(arguments: [("Europe/Warsaw", "Europe/Istanbul"), ("Europe/Istanbul", "Europe/Warsaw")])
    func calendarChange_keepsTheOwnDay(from: String, to: String) {
        let vm = viewModel(phone: from, drink: TestZone.date("Europe/Warsaw", 2026, 12, 31, 23, 30), zone: "Europe/Warsaw")
        vm.period = .allTime
        expectBeer(vm, on: TestZone.date(from, 2026, 12, 31, 0))
        vm.calendar = TestZone.calendar(to)
        expectBeer(vm, on: TestZone.date(to, 2026, 12, 31, 0))
        vm.period = .month
        expectEmpty(vm)
        vm.navigatePrev()
        expectBeer(vm, on: TestZone.date(to, 2026, 12, 31, 0))
    }

    /// A wrong date three days ahead is in the same year, but not in what Insights shows.
    @Test func yearSpend_ignoresAWrongDateThreeDaysAhead_likeTheTotal() {
        let zone = "Europe/Warsaw"
        let vm = viewModel(phone: zone, drink: TestZone.date(zone, 2027, 1, 4), zone: zone)
        vm.period = .year
        expectEmpty(vm)
    }
}
