import Testing
@testable import drinkpulse

struct ImportValidationTests {
    @Test(arguments: [0.1, 500, 100_000])
    func volume_withinLimits_isValid(ml: Double) {
        #expect(ImportValidation.isValidVolume(ml))
    }

    @Test(arguments: [0, -1, 100_000.1, .infinity, -.infinity, .nan])
    func volume_outsideLimits_isInvalid(ml: Double) {
        #expect(!ImportValidation.isValidVolume(ml))
    }

    @Test(arguments: [0, 0.05, 1])
    func strength_withinLimits_isValid(abv: Double) {
        #expect(ImportValidation.isValidStrength(abv))
    }

    @Test(arguments: [-0.001, 1.001, .infinity, .nan])
    func strength_outsideLimits_isInvalid(abv: Double) {
        #expect(!ImportValidation.isValidStrength(abv))
    }

    @Test(arguments: [(0, false), (1, true), (1000, true), (1001, false)])
    func quantity_limits(quantity: Int, isValid: Bool) {
        #expect(ImportValidation.quantities.contains(quantity) == isValid)
    }
}
