import Testing
@testable import drinkpulse

struct GuidelineLimitsTests {

    // MARK: - WHO

    @Test func whoMaleLimits() {
        let l = GuidelineChoice.who.limits(for: .male)
        #expect(l.dailyGrams == 20)
        #expect(l.weeklyGrams == 100)
    }

    @Test func whoFemaleLimits() {
        let l = GuidelineChoice.who.limits(for: .female)
        #expect(l.dailyGrams == 10)
        #expect(l.weeklyGrams == 50)
    }

    @Test func whoMaleWeekly_is100_notDailyTimesSeven() {
        let l = GuidelineChoice.who.limits(for: .male)
        #expect(l.weeklyGrams == 100, "WHO male weekly must be 100 g (daily×5); got \(l.weeklyGrams)")
        #expect(l.weeklyGrams != 140, "WHO male weekly must NOT be 140 g (the old daily×7 value)")
    }

    // MARK: - Germany (DHS)

    @Test func deMaleLimits() {
        let l = GuidelineChoice.de.limits(for: .male)
        #expect(l.dailyGrams == 24)
        #expect(l.weeklyGrams == 120)
    }

    @Test func deFemaleLimits() {
        let l = GuidelineChoice.de.limits(for: .female)
        #expect(l.dailyGrams == 12)
        #expect(l.weeklyGrams == 60)
    }

    @Test func deFemaleIsHalfOfMale() {
        let male   = GuidelineChoice.de.limits(for: .male)
        let female = GuidelineChoice.de.limits(for: .female)
        #expect(female.dailyGrams  == male.dailyGrams  / 2)
        #expect(female.weeklyGrams == male.weeklyGrams / 2)
    }

    // MARK: - UK (NHS) — same for both sexes

    @Test func ukSameLimitsForBothSexes() {
        let male   = GuidelineChoice.uk.limits(for: .male)
        let female = GuidelineChoice.uk.limits(for: .female)
        #expect(male.dailyGrams   == female.dailyGrams)
        #expect(male.weeklyGrams  == female.weeklyGrams)
    }

    @Test func ukNoDailyLimit() {
        let l = GuidelineChoice.uk.limits(for: .male)
        #expect(l.dailyGrams == 0)
    }

    @Test func ukWeeklyLimit() {
        let l = GuidelineChoice.uk.limits(for: .female)
        #expect(l.weeklyGrams == 112)
    }

    // MARK: - US (NIAAA)

    @Test func usMaleLimits() {
        let l = GuidelineChoice.us.limits(for: .male)
        #expect(l.dailyGrams  == 28)
        #expect(l.weeklyGrams == 196)
    }

    @Test func usFemaleLimits() {
        let l = GuidelineChoice.us.limits(for: .female)
        #expect(l.dailyGrams  == 14)
        #expect(l.weeklyGrams == 98)
    }

    // MARK: - Australia (NHMRC 2020)

    @Test func auMaleLimits() {
        let l = GuidelineChoice.au.limits(for: .male)
        #expect(l.dailyGrams  == 40)
        #expect(l.weeklyGrams == 100)
    }

    @Test func auFemaleLimits() {
        let l = GuidelineChoice.au.limits(for: .female)
        #expect(l.dailyGrams  == 40)
        #expect(l.weeklyGrams == 100)
    }

    @Test func auSameLimitsForBothSexes() {
        let male   = GuidelineChoice.au.limits(for: .male)
        let female = GuidelineChoice.au.limits(for: .female)
        #expect(male.dailyGrams   == female.dailyGrams)
        #expect(male.weeklyGrams  == female.weeklyGrams)
    }

    @Test func auEffectiveDailyGrams_usesPublishedDaily() {
        let l = GuidelineChoice.au.limits(for: .male)
        #expect(l.effectiveDailyGrams == 40)
    }

    // MARK: - Canada (Health Canada LRDG-2011)

    @Test func caMaleLimits() {
        let l = GuidelineChoice.ca.limits(for: .male)
        #expect(abs(l.dailyGrams  - 3 * 13.45) < 0.001)
        #expect(abs(l.weeklyGrams - 15 * 13.45) < 0.001)
    }

    @Test func caFemaleLimits() {
        let l = GuidelineChoice.ca.limits(for: .female)
        #expect(abs(l.dailyGrams  - 2 * 13.45) < 0.001)
        #expect(abs(l.weeklyGrams - 10 * 13.45) < 0.001)
    }

    @Test func caMaleLimitsExactGrams() {
        let l = GuidelineChoice.ca.limits(for: .male)
        #expect(abs(l.dailyGrams  - 40.35) < 0.001)
        #expect(abs(l.weeklyGrams - 201.75) < 0.001)
    }

    @Test func caFemaleLimitsExactGrams() {
        let l = GuidelineChoice.ca.limits(for: .female)
        #expect(abs(l.dailyGrams  - 26.9) < 0.001)
        #expect(abs(l.weeklyGrams - 134.5) < 0.001)
    }

    @Test func caEffectiveDailyGrams_usesPublishedDaily() {
        let lMale   = GuidelineChoice.ca.limits(for: .male)
        let lFemale = GuidelineChoice.ca.limits(for: .female)
        #expect(abs(lMale.effectiveDailyGrams   - 40.35) < 0.001)
        #expect(abs(lFemale.effectiveDailyGrams - 26.9)  < 0.001)
    }

    @Test func caEffectiveLimits_resolveCorrectly() {
        let resolved = GuidelineChoice.ca.effectiveLimits(weeklyGoalGrams: 999, for: .male)
        #expect(abs(resolved.dailyGrams  - 40.35) < 0.001)
        #expect(abs(resolved.weeklyGrams - 201.75) < 0.001)
    }

    @Test func auEffectiveLimits_resolveCorrectly() {
        let resolved = GuidelineChoice.au.effectiveLimits(weeklyGoalGrams: 999, for: .female)
        #expect(resolved.dailyGrams  == 40)
        #expect(resolved.weeklyGrams == 100)
    }

    // MARK: - Custom

    @Test func customReturnsZeroSentinel() {
        let l = GuidelineChoice.custom.limits(for: .male)
        #expect(l.dailyGrams  == 0)
        #expect(l.weeklyGrams == 0)
    }

    // MARK: - effectiveDailyGrams

    @Test func effectiveDailyGrams_usesDailyWhenNonZero() {
        let l = GuidelineLimits(dailyGrams: 20, weeklyGrams: 100)
        #expect(l.effectiveDailyGrams == 20)
    }

    @Test func effectiveDailyGrams_fallsBackToWeeklyOver7_whenNoDaily() {
        let l = GuidelineLimits(dailyGrams: 0, weeklyGrams: 110.46)
        #expect(abs(l.effectiveDailyGrams - 110.46 / 7) < 0.0001)
    }

    // MARK: - effectiveLimits resolver

    @Test func effectiveLimits_nonCustom_matchesRawLimits() {
        let raw = GuidelineChoice.who.limits(for: .female)
        let resolved = GuidelineChoice.who.effectiveLimits(weeklyGoalGrams: 999, for: .female)
        #expect(resolved.dailyGrams == raw.dailyGrams)
        #expect(resolved.weeklyGrams == raw.weeklyGrams)
    }

    @Test func effectiveLimits_custom_usesWeeklyGoal() {
        let l = GuidelineChoice.custom.effectiveLimits(weeklyGoalGrams: 140, for: .male)
        #expect(l.weeklyGrams == 140)
        #expect(abs(l.dailyGrams - 140.0 / 7) < 0.0001)
        #expect(l.effectiveDailyGrams > 0)
    }

    @Test func effectiveLimits_custom_clampsZeroGoalToOne() {
        let l = GuidelineChoice.custom.effectiveLimits(weeklyGoalGrams: 0, for: .male)
        #expect(l.weeklyGrams == 1.0)
        #expect(l.effectiveDailyGrams > 0)
    }

    // MARK: - periodLimitGrams (plan 0053: weekly limit / 7 x days)

    @Test(arguments: [
        (GuidelineChoice.who, 100.0), (.uk, 112), (.de, 120), (.us, 196), (.au, 100), (.ca, 201.75),
    ])
    func periodLimit_sevenDays_isTheWeeklyLimit_forMen(guideline: GuidelineChoice, expected: Double) {
        let limit = guideline.limits(for: .male).periodLimitGrams(days: 7)
        #expect(abs(limit - expected) < 1e-9)
    }

    @Test(arguments: [
        (GuidelineChoice.who, 50.0), (.uk, 112), (.de, 60), (.us, 98), (.au, 100), (.ca, 134.5),
    ])
    func periodLimit_sevenDays_isTheWeeklyLimit_forWomen(guideline: GuidelineChoice, expected: Double) {
        let limit = guideline.limits(for: .female).periodLimitGrams(days: 7)
        #expect(abs(limit - expected) < 1e-9)
    }

    @Test func periodLimit_thirtyDays_scalesTheWeeklyLimit() {
        // 100 g / 7 x 30 = 428.571 g
        let limit = GuidelineChoice.who.limits(for: .male).periodLimitGrams(days: 30)
        #expect(abs(limit - 428.571_428) < 1e-5)
    }

    @Test func periodLimit_zeroDays_isZero() {
        #expect(GuidelineChoice.who.limits(for: .male).periodLimitGrams(days: 0) == 0)
    }

    @Test func periodLimit_customGoal_isTheWeeklyGoal() {
        let limits = GuidelineChoice.custom.effectiveLimits(weeklyGoalGrams: 70, for: .male)
        #expect(abs(limits.periodLimitGrams(days: 7) - 70) < 1e-9)
    }
}
