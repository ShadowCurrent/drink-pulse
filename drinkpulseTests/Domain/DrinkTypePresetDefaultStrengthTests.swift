import Testing
@testable import drinkpulse

/// Pins the strength Add Drink starts with, so a change of the strength range can never move it.
@MainActor
struct DrinkTypePresetDefaultStrengthTests {

    private static let expected: [(category: DrinkCategory, abv: Double)] = [
        (.beer, 0.05), (.alcopop, 0.05), (.custom, 0.05), (.cider, 0.045),
        (.champagne, 0.12), (.hotDrink, 0.12), (.wine, 0.125), (.cocktail, 0.15),
        (.fortifiedWine, 0.18), (.liqueur, 0.2), (.vodka, 0.375), (.brandy, 0.38), (.tequila, 0.38),
        (.spirits, 0.4), (.cognac, 0.4), (.whiskey, 0.4), (.shot, 0.4),
    ]

    @Test(arguments: [5, 1])
    func test_defaultStrength_ofEveryType(step: Int) {
        #expect(Set(Self.expected.map(\.category)) == Set(DrinkCategory.allCases))
        for (category, abv) in Self.expected {
            let start = DrinkServingOptions.startingStrength(
                prefill: nil, for: .preset(for: category), stepPermille: step)
            #expect(start == abv, "\(category)")
        }
    }
}
