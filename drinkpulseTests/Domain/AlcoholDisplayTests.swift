import Foundation
import Testing
@testable import drinkpulse

/// The one rule for the unit of displayed amounts, with and without a profile (15 D-17).
@MainActor
@Suite struct AlcoholDisplayTests {

    /// 500 ml x 5 % x 0.789 = 19.725 g, shown as 19.7 g.
    @Test func display_isGrams_withoutProfile() {
        let display = AlcoholDisplay(profile: nil)
        #expect(display.unit == .grams)
        #expect(display.density == 0.789)
        #expect(display.formattedValue(500 * 0.05 * display.density) == "19.7")
        #expect(display.unitLabel == "g")
    }

    @Test(arguments: AlcoholUnit.allCases, GuidelineChoice.allCases)
    func display_followsTheProfile(unit: AlcoholUnit, guideline: GuidelineChoice) {
        let display = AlcoholDisplay(profile: UserProfile(guidelineChoice: guideline, alcoholUnit: unit))
        #expect(display == AlcoholDisplay(unit: unit, guideline: guideline))
        #expect(display.density == unit.density(for: guideline))
        #expect(display.formattedValue(20) == unit.formattedValue(20, guideline: guideline))
        #expect(display.unitLabel == unit.unitLabel(for: guideline))
    }
}
