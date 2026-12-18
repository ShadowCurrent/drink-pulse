import Testing
@testable import drinkpulse

struct WalkEquivalentTests {
    @Test func walk_workedExample_isAboutFiveHours() throws {
        // 233.5 ml x 0.789 x 7 = 1289.62 kcal; / (3.8 x 70) = 4.848 h; 290.9 min / 18 days = 16 min
        let walk = try #require(WalkEquivalent(pureMl: 233.5, days: 18))
        #expect(abs(walk.kcal - 1289.6205) < 1e-6)
        #expect(abs(walk.hours - 4.848_197) < 1e-6)
        #expect(walk.duration == .hours(5))
        #expect(walk.minutesPerDay == 16)
    }

    @Test func walk_previousMonth_isAboutSixHours() {
        #expect(WalkEquivalent(pureMl: 278, days: 30)?.duration == .hours(6))
    }

    @Test(arguments: [
        (1.0, WalkEquivalent.Duration.minutes(5)), (31, .minutes(30)), (57, .minutes(55)), (59, .hours(1)),
        (100, .hours(1.5)), (9.7 * 60, .hours(9.5)), (9.9 * 60, .hours(10)), (10.4 * 60, .hours(10)),
        (10.6 * 60, .hours(11)),
    ])
    func duration_rounding(minutes: Double, expected: WalkEquivalent.Duration) {
        let pureMl = minutes / 60 * 3.8 * 70 / (0.789 * 7)
        #expect(WalkEquivalent(pureMl: pureMl, days: 1)?.duration == expected)
    }

    @Test func minutesPerDay_isAtLeastOne() {
        #expect(WalkEquivalent(pureMl: 1, days: 365)?.minutesPerDay == 1)
    }

    @Test func walk_heavierPerson_walksLess() throws {
        let walk = try #require(WalkEquivalent(pureMl: 233.5, weightKg: 140, days: 18))
        #expect(abs(walk.hours - 4.848_197 / 2) < 1e-6)
    }

    @Test(arguments: [(0.0, 70.0, 5), (25, 0, 5), (25, 70, 0)])
    func walk_withoutAlcoholWeightOrDays_isNil(pureMl: Double, weightKg: Double, days: Int) {
        #expect(WalkEquivalent(pureMl: pureMl, weightKg: weightKg, days: days) == nil)
    }
}
