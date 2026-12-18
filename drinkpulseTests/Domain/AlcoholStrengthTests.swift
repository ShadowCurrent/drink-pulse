import Testing
@testable import drinkpulse

@MainActor
struct AlcoholStrengthTests {

    @Test(arguments: [
        (0.05, "5.0%"), (0.051, "5.1%"), (0.0525, "5.25%"), (0.05375, "5.375%"),
        (0.0, "0.0%"), (0.4, "40.0%"), (1.0, "100.0%"),
    ])
    func test_label_showsTheFullValue_withAtLeastOneDecimal(abv: Double, expected: String) {
        #expect(AlcoholStrength.label(abv) == expected)
    }

    @Test(arguments: [
        (0.1 + 0.2, "30.0%"), (0.0525.nextUp, "5.25%"), (0.0525.nextDown, "5.25%"), (0.07 * 0.75, "5.25%"),
    ])
    func test_label_hidesFloatingPointNoise(abv: Double, expected: String) {
        #expect(AlcoholStrength.label(abv) == expected)
    }

    @Test func test_label_everyFinePickerValue_hasOneDecimal() {
        for permille in 1...1000 {
            #expect(AlcoholStrength.label(Double(permille) / 1000) == "\(permille / 10).\(permille % 10)%")
        }
    }

    @Test func test_comparisonKey_ignoresNoise() {
        #expect(AlcoholStrength.comparisonKey(0.0525.nextUp) == AlcoholStrength.comparisonKey(0.0525))
    }

    @Test func test_comparisonKey_separatesValuesThatLookDifferent() {
        #expect(AlcoholStrength.comparisonKey(0.0525) != AlcoholStrength.comparisonKey(0.053))
        #expect(AlcoholStrength.comparisonKey(0.0525) != AlcoholStrength.comparisonKey(0.0526))
    }
}
