import Testing
@testable import drinkpulse

@MainActor
struct LowAlcoholChoiceTests {

    @Test(arguments: [0.0, -0.01])
    func test_choice_isZero_withoutAlcohol(abv: Double) {
        #expect(LowAlcoholChoice(abv: abv) == .zero)
    }

    @Test(arguments: [0.001, 0.002, 0.003, 0.004, 0.005])
    func test_choice_isLow_upToHalfAPercent(abv: Double) {
        #expect(LowAlcoholChoice(abv: abv) == .low)
    }

    @Test func test_choice_isLow_atHalfAPercentWithFloatingPointNoise() {
        #expect(LowAlcoholChoice(abv: 0.005.nextUp) == .low)
    }

    @Test(arguments: [0.0051, 0.006, 0.05, 1.0])
    func test_choice_isAbsent_aboveHalfAPercent(abv: Double) {
        #expect(LowAlcoholChoice(abv: abv) == nil)
    }

    @Test func test_abv_isTheStrengthATapSets() {
        #expect(LowAlcoholChoice.zero.abv == 0)
        #expect(LowAlcoholChoice.low.abv == 0.005)
    }

    @Test func test_labels() {
        #expect(LowAlcoholChoice.zero.label == "0.0%")
        #expect(LowAlcoholChoice.low.label == "≤0.5%")
        #expect(LowAlcoholChoice.zero.spokenLabel == "0 percent, alcohol-free")
        #expect(LowAlcoholChoice.low.spokenLabel == "Up to 0.5 percent")
    }
}
