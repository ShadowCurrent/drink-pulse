import Foundation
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

    @Test(arguments: [(-0.1, false), (0, true), (1000, true), (1000.1, false)])
    func bodyWeight_limits(kg: Double, isValid: Bool) {
        #expect(ImportValidation.bodyWeightsKg.contains(kg) == isValid)
    }

    @Test(arguments: [(-0.1, false), (0, true), (10_000, true), (10_000.1, false)])
    func weeklyGoal_limits(grams: Double, isValid: Bool) {
        #expect(ImportValidation.weeklyGoalsGrams.contains(grams) == isValid)
    }

    @Test(arguments: [(-1, false), (0, false), (1, true), (5, true), (6, false)])
    func abvPrecision_acceptsTheStepsInSettings(permille: Int, isValid: Bool) {
        #expect(ImportValidation.abvPrecisionsPermille.contains(permille) == isValid)
    }

    @Test(arguments: [
        ("1899-12-31T23:59:59Z", false), ("1900-01-01T00:00:00Z", true),
        ("2026-12-23T12:00:00Z", true), ("2026-12-23T12:00:01Z", false),
    ])
    func date_limits(text: String, isValid: Bool) throws {
        let now = try Date("2026-12-22T12:00:00Z", strategy: .iso8601)
        let date = try Date(text, strategy: .iso8601)
        #expect(ImportValidation.isValidDate(date, now: now) == isValid)
    }
}
