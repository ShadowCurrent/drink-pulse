import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct YourDrinksComparisonTextTests {
    private typealias Fixture = YourDrinksFixture

    private var example: InsightsViewModel { Fixture.viewModel(Fixture.november + Fixture.december) }

    private func lagers(now: Int, before: Int, unit: AlcoholUnit = .grams) -> InsightsViewModel {
        Fixture.viewModel([Fixture.event(Fixture.lager, Fixture.date(2026, 11, 7), before),
                           Fixture.event(Fixture.lager, Fixture.date(2026, 12, 7), now)], unit: unit)
    }

    // MARK: - What Changed

    @Test func change_runningPeriod_saysSoFar() throws {
        #expect(example.changeFigure(try #require(example.yourDrinks.change)) == .init(
            value: "35.1 g", unit: "less alcohol",
            caption: "so far, compared with all of last month, mostly less beer"))
    }

    @Test func change_pastPeriod_namesThePeriodBefore() throws {
        let vm = Fixture.viewModel(
            Fixture.november + Fixture.december + [Fixture.event(Fixture.lager, Fixture.date(2026, 10, 3))])
        vm.navigatePrev()
        #expect(vm.changeFigure(try #require(vm.yourDrinks.change)) == .init(
            value: "199.6 g", unit: "more alcohol", caption: "than the month before, mostly more beer"))
    }

    @Test(arguments: [(InsightsPeriod.week, "last week"), (.month, "last month"), (.year, "last year")])
    func change_namesThePreviousPeriod(period: InsightsPeriod, name: String) {
        let vm = Fixture.viewModel([], period)
        #expect(vm.previousPeriodName == name)
    }

    @Test func change_inStandardDrinks() throws {
        // 3 x 25 ml x 0.8 = 60 g = 6 standard drinks.
        let vm = lagers(now: 4, before: 1, unit: .standardDrinks)
        #expect(vm.changeFigure(try #require(vm.yourDrinks.change)).value == "6.0 std")
    }

    @Test func change_sameAmount() throws {
        let vm = lagers(now: 2, before: 2)
        #expect(vm.changeFigure(try #require(vm.yourDrinks.change)) == .init(
            value: "About the same", unit: "", caption: "so far, compared with all of last month"))
    }

    @Test func change_sameAmount_inAPastPeriod() throws {
        let vm = Fixture.viewModel([Fixture.event(Fixture.lager, Fixture.date(2026, 10, 7)),
                                    Fixture.event(Fixture.lager, Fixture.date(2026, 11, 7))])
        vm.navigatePrev()
        #expect(vm.changeFigure(try #require(vm.yourDrinks.change)).caption == "as the month before")
    }

    @Test func change_nothingBefore_usesTheWordsOfTheHero() throws {
        let vm = Fixture.viewModel(Fixture.december)
        let figure = vm.changeFigure(try #require(vm.yourDrinks.change))
        #expect(figure == .init(value: "", unit: "", caption: vm.trendDisplay?.text ?? "missing"))
    }

    @Test func typeChange_hasASign_andIsSpokenInWords() {
        #expect(example.signedAmount(-78.9) == "−78.9 g")
        #expect(example.signedAmount(15.4) == "+15.4 g")
        #expect(example.signedAmount(0.01) == "0.0 g")
        #expect(example.spokenAmountChange(-78.9) == "78.9 g less")
        #expect(example.spokenAmountChange(15.4) == "15.4 g more")
        #expect(example.spokenAmountChange(-0.01) == "About the same")
    }

    // MARK: - Alcohol-Free Time

    @Test func alcoholFree_runningMonth_drawsOneMoonPerDay() throws {
        let time = try #require(example.yourDrinks.alcoholFree)
        #expect(example.alcoholFreeFigure(time) == .init(value: "12", unit: "days", caption: "out of 18 days so far"))
        #expect(example.alcoholFreeMoons(time) == .init(filled: 12, outlined: 6))
    }

    @Test func alcoholFree_pastMonth_isNotSoFar() throws {
        let vm = example
        vm.navigatePrev()
        // First log on 7 November: 24 days, 2 with alcohol.
        #expect(vm.alcoholFreeFigure(try #require(vm.yourDrinks.alcoholFree)).caption == "out of 24 days")
    }

    @Test func alcoholFree_year_isPutTogetherAsMonths() throws {
        let vm = Fixture.viewModel([Fixture.event(Fixture.lager, Fixture.date(2026, 1, 1))], .year)
        let time = try #require(vm.yourDrinks.alcoholFree)
        #expect(time.free == 350)
        #expect(vm.alcoholFreeFigure(time).caption == "Put together, that is about 11 months.")
        #expect(vm.alcoholFreeMoons(time) == .init(filled: 11, outlined: 0))
    }

    @Test func alcoholFree_yearWithOneMonth_isSingular() {
        let vm = Fixture.viewModel([], .year)
        #expect(vm.alcoholFreeFigure(.init(free: 30, counted: 40)).caption == "Put together, that is about 1 month.")
        #expect(vm.alcoholFreeFigure(.init(free: 1, counted: 4)) == .init(
            value: "1", unit: "day", caption: "out of 4 days so far"))
        #expect(vm.alcoholFreeMoons(.init(free: 1, counted: 4)) == .init(filled: 0, outlined: 0))
    }

    // MARK: - Lightest and Heaviest

    @Test func extremes_nameTheMonth_withTheYearInAllTime() {
        let november = MonthExtremes.Month(start: Fixture.date(2026, 11, 1, 0), grams: 219.342)
        let october = MonthExtremes.Month(start: Fixture.date(2026, 10, 1, 0), grams: 0)
        #expect(Fixture.viewModel([], .year).monthName(november)
                == november.start.formatted(.dateTime.month(.wide)))
        #expect(Fixture.viewModel([], .allTime).monthName(november)
                == november.start.formatted(.dateTime.month(.wide).year()))
        #expect(example.monthDetail(november) == "219.3 g")
        #expect(example.monthDetail(october) == "no alcohol")
    }

    // MARK: - Fun Facts

    @Test func walk_namesItsBasis_andThePreviousPeriod() {
        #expect(example.walkFigure(example.yourDrinks) == .init(
            value: "About 5 h", unit: "of walking",
            caption: "to burn the calories from the alcohol you drank. Spread over this period, that is 16 minutes a day. "
                + "Estimate for a person of 70 kg (154 lb). Last month: about 6 h."))
    }

    @Test func walk_shortOne_isInMinutes_withoutAPreviousPeriod() {
        // One whiskey: 16 ml x 0.789 x 7 / 266 h = 19.9 min.
        let vm = Fixture.viewModel([Fixture.event(Fixture.whiskey, Fixture.now)])
        #expect(vm.walkFigure(vm.yourDrinks) == .init(
            value: "About 20 min", unit: "of walking",
            caption: "to burn the calories from the alcohol you drank. Spread over this period, that is 20 minutes a day. "
                + "Estimate for a person of 70 kg (154 lb)."))
    }

    @Test func walk_halfHours_keepOneDecimal() {
        #expect(example.durationText(.hours(4.5)) == "4.5 h")
        #expect(example.durationText(.hours(12)) == "12 h")
    }

    @Test func walk_withoutAlcohol_hasNoText() {
        let vm = Fixture.viewModel([])
        #expect(vm.walkFigure(vm.yourDrinks) == nil)
    }

    @Test func glass_usesTheVolumeUnitOfTheProfile() {
        #expect(example.glassTotal(example.yourDrinks.glass) == .init(value: "3.0", unit: "liters"))
        #expect(example.glassPure(example.yourDrinks.glass) == .init(value: "234", unit: "ml"))
        let vm = example
        vm.profile?.unitSystem = .usCustomary
        #expect(vm.glassTotal(vm.yourDrinks.glass) == .init(value: "103", unit: "fl oz"))
    }

    @Test func types_haveShortNames() {
        #expect(DrinkTypeGroup.chartOrder.map(\.shortTitle) == ["Beer", "Wine", "Mixed", "Spirits"])
    }
}
