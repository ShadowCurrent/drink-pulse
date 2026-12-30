import Foundation
import Testing
@testable import drinkpulse

/// The one rule for "the same drink". Not on the main actor, because the type is `nonisolated`.
struct DrinkIdentityTests {

    private func identity(
        _ category: DrinkCategory = .beer, _ volumeMl: Double = 500, _ abv: Double = 0.05, _ name: String? = "Żywiec"
    ) -> DrinkIdentity {
        DrinkIdentity(category: category, volumeMl: volumeMl, abv: abv, name: name)
    }

    @Test func equal_forNoiseInTheStrength_caseAndSpaces() {
        #expect(identity(.beer, 500, 0.1 + 0.2) == identity(.beer, 500, 0.3))
        #expect(identity(.beer, 500, 0.05, " Żywiec \n") == identity(.beer, 500, 0.05, "żywiec"))
    }

    @Test func different_forTypeVolumeStrengthOrName() {
        #expect(identity() == identity())
        #expect(identity(.cider) != identity())
        #expect(identity(.beer, 330) != identity())
        #expect(identity(.beer, 500, 0.051) != identity())
        #expect(identity(.beer, 500, 0.05, "Tyskie") != identity())
    }

    @Test func blankName_equalsNoName() {
        #expect(identity(.beer, 500, 0.05, " \n") == identity(.beer, 500, 0.05, nil))
        #expect(identity(.beer, 500, 0.05, nil) != identity())
    }

    /// An import from before `ImportValidation` could store such a drink. Without this rule it would
    /// not equal itself, and a list could show it many times.
    @Test func equal_forAmountsThatAreNotANumber() {
        #expect(identity(.beer, .nan) == identity(.beer, .nan))
        #expect(identity(.beer, 500, .nan) == identity(.beer, 500, .nan))
        #expect(identity(.beer, .nan) != identity())
        #expect(identity(.beer, 500, .nan) != identity())
    }

    @Test func trimmedName_isNilWhenNothingIsLeft() {
        #expect(DrinkIdentity.trimmedName("  House Lager\n") == "House Lager")
        #expect(DrinkIdentity.trimmedName(" \n") == nil)
        #expect(DrinkIdentity.trimmedName(nil) == nil)
    }
}
