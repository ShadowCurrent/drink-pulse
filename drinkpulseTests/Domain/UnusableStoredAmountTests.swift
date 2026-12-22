import Foundation
import Testing
@testable import drinkpulse

/// Amounts that an import stored before `ImportValidation` existed. Converting them to `Int`
/// crashed the app.
@MainActor
struct UnusableStoredAmountTests {
    private nonisolated static let amounts: [Double] = [.infinity, .nan, 1e300]

    private func drink(_ volumeMl: Double) -> ConsumptionEvent {
        ConsumptionEvent(volumeMl: volumeMl, abv: 0.05, category: .beer, icon: "🍺")
    }

    @Test(arguments: zip(amounts, [0, 0, Int.max]))
    func todayCalories(volumeMl: Double, expected: Int) {
        let viewModel = DashboardViewModel()
        viewModel.events = [drink(volumeMl)]
        #expect(viewModel.todayCaloriesKcal == expected)
    }

    @Test(arguments: zip(amounts, [0, 0, Int.max]))
    func periodCalories(volumeMl: Double, expected: Int) {
        let viewModel = InsightsViewModel()
        viewModel.events = [drink(volumeMl)]
        #expect(viewModel.periodCaloriesKcal == expected)
    }

    @Test func walkEquivalent_infiniteAmount_isNone() {
        #expect(WalkEquivalent(pureMl: .infinity, days: 1) == nil)
    }

    @Test func walkEquivalent_hugeAmount_isCapped() {
        #expect(WalkEquivalent(pureMl: 1e300, days: 1)?.minutesPerDay == Int.max)
    }

    /// Infinity times 0 % is NaN, and a chart scale up to NaN traps.
    @Test(arguments: [(Double.infinity, 0.0), (.infinity, 0.05), (.nan, 0.05)])
    func grams_ofAnAmountThatIsNotFinite_areZero(volumeMl: Double, abv: Double) {
        let drink = ConsumptionEvent(volumeMl: volumeMl, abv: abv, category: .beer, icon: "🍺")
        #expect(drink.pureAlcoholGrams == 0)
    }

    @Test func hugeQuantity_isCappedInStatistics() throws {
        let drink = ConsumptionEvent(volumeMl: 500, abv: 0.05, quantity: .max, category: .beer, icon: "🍺")
        #expect(try #require(LoggedDrink(drink, calendar: .current)).count == 1000)
    }

    @Test func hugeQuantities_doNotOverflowTheDayTotal() {
        let drinks = [1, 2].map { _ in
            ConsumptionEvent(volumeMl: 500, abv: 0.05, quantity: .max, category: .beer, icon: "🍺")
        }
        #expect(drinks.reduce(0) { $0 + $1.countedQuantity } == 2000)
    }

    @Test(arguments: [(-5.0, nil, nil), (4.0, 4.0, "EUR")] as [(Double, Double?, String?)])
    func logAgain_copiesOnlyAUsablePrice(stored: Double, price: Double?, currency: String?) {
        let copy = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺",
                                    price: stored, priceCurrency: "EUR").duplicated()
        #expect(copy.price == price)
        #expect(copy.priceCurrency == currency)
    }

    @Test(arguments: amounts)
    func servingLabels_doNotTrap(volumeMl: Double) {
        for unit in UnitSystem.allCases {
            _ = unit.servingMlHint(volumeMl)
        }
        _ = UnitSystem.pintLabel(forMl: volumeMl)
    }
}
