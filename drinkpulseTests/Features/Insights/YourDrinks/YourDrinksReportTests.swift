import Foundation
import Testing
@testable import drinkpulse

/// Which parts show in which period, and when the report is computed again.
@MainActor
struct YourDrinksReportTests {
    private typealias Fixture = YourDrinksFixture

    private func longHistory(_ period: InsightsPeriod) -> YourDrinksReport {
        let old = [Fixture.event(Fixture.lager, Fixture.date(2025, 3, 4), 3),
                   Fixture.event(Fixture.redWine, Fixture.date(2026, 2, 3), 2),
                   Fixture.event(Fixture.lager, Fixture.date(2026, 12, 8))]
        return Fixture.viewModel(old + Fixture.november + Fixture.december, period).yourDrinks
    }

    // MARK: - Which parts show

    @Test func month_workedExample() {
        let vm = Fixture.viewModel(Fixture.november + Fixture.december)
        let report = vm.yourDrinks
        #expect(report.drinkCount == 11)
        #expect(report.dayCount == 6)
        #expect(report.top.map { vm.drinkName($0) } == ["Red Wine", "Lager", "Gin & Tonic", "Whiskey"])
        #expect(report.split.parts.map(\.percent) == [36, 46, 9, 9])
        #expect(report.alcoholFree == AlcoholFreeTime?.some(.init(free: 12, counted: 18)))
        #expect(report.walk?.minutesPerDay == 16)
        #expect(report.previousWalk?.duration == .hours(6))
        #expect(report.glass.totalMl == 3040)
        #expect(report.change?.mainType == .beerCider)
    }

    @Test func week_hidesHabitsAndMonthParts() {
        let report = longHistory(.week)
        #expect(report.hasDrinks)
        #expect(report.habits == nil && report.weekend == nil)
        #expect(report.byMonth == nil && report.extremes == nil)
        #expect(report.change != nil && report.alcoholFree != nil && report.walk != nil)
    }

    @Test func month_hidesOnlyMonthParts() {
        let report = longHistory(.month)
        #expect(report.habits != nil && report.weekend != nil)
        #expect(report.byMonth == nil && report.extremes == nil)
        #expect(report.change != nil)
    }

    @Test func year_showsEverything() {
        let report = longHistory(.year)
        #expect(report.habits != nil && report.weekend != nil)
        #expect(report.byMonth?.months.count == 12)
        #expect(report.extremes != nil && report.change != nil && report.previousWalk != nil)
    }

    @Test func allTime_hasNothingToCompareWith() {
        let report = longHistory(.allTime)
        #expect(report.habits != nil && report.weekend != nil && report.byMonth != nil && report.extremes != nil)
        #expect(report.change == nil && report.previousWalk == nil)
    }

    @Test func top_hasAtMostFiveDrinks() {
        let events = (1...7).map { Fixture.event(("Beer \($0)", .beer, 500, 0.05), Fixture.date(2026, 12, $0)) }
        #expect(Fixture.viewModel(events).yourDrinks.top.count == 5)
    }

    // MARK: - Nothing to show

    @Test func noDrinks_showsNothing() {
        let report = Fixture.viewModel([]).yourDrinks
        #expect(!report.hasDrinks)
        #expect(report.alcoholFree == nil && report.change == nil && report.walk == nil)
    }

    @Test func alcoholFreeDrinks_neverCount_butStartTheHistory() {
        let zero: Fixture.Serving = ("Zero", .beer, 500, 0)
        let report = Fixture.viewModel([Fixture.event(zero, Fixture.date(2026, 12, 10))]).yourDrinks
        #expect(!report.hasDrinks)
        #expect(report.glass.totalMl == 0)
        #expect(report.alcoholFree == AlcoholFreeTime?.some(.init(free: 8, counted: 8)))
    }

    @Test func periodWithoutDrinks_keepsAlcoholFreeTime() {
        let report = Fixture.viewModel(Fixture.november).yourDrinks
        #expect(!report.hasDrinks)
        #expect(report.alcoholFree?.free == 17)
    }

    @Test func drinkDatedMoreThanTwoDaysAhead_isIgnored() {
        let future = Fixture.event(Fixture.lager, Fixture.date(2026, 12, 21), 5)
        for period in InsightsPeriod.allCases {
            let report = Fixture.viewModel(Fixture.december + [future], period).yourDrinks
            #expect(!report.top.contains { $0.count > 5 })
            #expect(report.drinkCount == Fixture.viewModel(Fixture.december, period).yourDrinks.drinkCount)
        }
        #expect(!Fixture.viewModel([future], .allTime).yourDrinks.hasDrinks)
    }

    @Test func daysBeforeTheFirstLog_doNotCount() {
        // First log on Saturday the 12th: 7 days, of which 12, 13 and 18 are Friday to Sunday.
        let report = Fixture.viewModel(Fixture.december.suffix(2)).yourDrinks
        #expect(report.alcoholFree?.counted == 7)
        #expect(abs((report.weekend?.reference ?? 0) - 3.0 / 7) < 1e-9)
    }

    // MARK: - Agreement with the hero card

    @Test func change_agreesWithTheTrend() throws {
        let vm = Fixture.viewModel(Fixture.november + Fixture.december)
        let change = try #require(vm.yourDrinks.change)
        #expect(abs(change.grams - (vm.periodTotalGrams - vm.prevPeriodTotalGrams)) < 1e-9)
        #expect(vm.trend?.symbolName == "arrow.down.right")
    }

    // MARK: - Cache

    @Test func sameInput_isComputedOnce() {
        let events = Fixture.december
        let vm = Fixture.viewModel(events)
        _ = vm.yourDrinks
        // Changed behind the view model's back: only a second computation would see it.
        events[0].quantity = 50
        #expect(vm.yourDrinks.drinkCount == 11)
        vm.events = events
        #expect(vm.yourDrinks.drinkCount == 60)
    }

    @Test func everyInput_computesAgain() {
        let vm = Fixture.viewModel(Fixture.november + Fixture.december)
        #expect(vm.yourDrinks.drinkCount == 11)
        vm.navigatePrev()
        #expect(vm.yourDrinks.drinkCount == 12)
        vm.jumpToNow()
        vm.period = .year
        #expect(vm.yourDrinks.drinkCount == 23)
        vm.period = .month
        vm.now = Fixture.date(2026, 12, 19, 8)
        #expect(vm.yourDrinks.alcoholFree?.counted == 18, "the 19th counts once it is over or has alcohol")
        vm.now = Fixture.date(2026, 12, 20, 8)
        #expect(vm.yourDrinks.alcoholFree?.counted == 19)
        let grams = vm.yourDrinks.change?.grams ?? 0
        vm.profile = UserProfile(guidelineChoice: .who, alcoholUnit: .standardDrinks)
        #expect(abs((vm.yourDrinks.change?.grams ?? 0) - grams / 0.789 * 0.8) < 1e-9)
    }
}
