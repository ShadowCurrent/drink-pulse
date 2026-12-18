import Testing
@testable import drinkpulse

struct GlassContentsTests {
    @Test func glass_workedExample() {
        let glass = GlassContents(drinks: DrinkStatisticsFixture.december)
        #expect(glass.totalMl == 3040)
        #expect(abs(glass.pureMl - 233.5) < 1e-9)
        #expect(abs(glass.pureFraction - 0.076_809) < 1e-6)
    }

    @Test func glass_noDrinks_isEmptyWithoutNaN() {
        let glass = GlassContents(drinks: [])
        #expect(glass.totalMl == 0)
        #expect(glass.pureFraction == 0)
    }
}
