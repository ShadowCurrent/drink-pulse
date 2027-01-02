import Testing
import Foundation
@testable import drinkpulse

struct ConsumptionEventTests {

    // MARK: - duplicated (plan-0026 + plan-0031 enteredUnit)

    @Test func duplicated_copiesEveryValueField() {
        let template = DrinkTemplate(name: "House Lager", category: .beer,
                                     defaultVolumeMl: 500, abv: 0.05, icon: "🍺")
        let original = ConsumptionEvent(
            volumeMl: 500, abv: 0.052, quantity: 3, enteredUnit: .imperial,
            category: .beer, icon: "🍺", template: template,
            customName: "Tyskie", notes: "with dinner", price: 12.5, priceCurrency: "PLN"
        )

        let copy = original.duplicated()

        #expect(copy.priceCurrency == original.priceCurrency)
        #expect(copy.volumeMl == original.volumeMl)
        #expect(copy.abv == original.abv)
        #expect(copy.quantity == original.quantity)
        #expect(copy.enteredUnit == original.enteredUnit)
        #expect(copy.uuid != original.uuid)
        #expect(copy.category == original.category)
        #expect(copy.icon == original.icon)
        #expect(copy.customName == original.customName)
        #expect(copy.notes == original.notes)
        #expect(copy.price == original.price)
    }

    @Test func duplicated_preservesTemplateReference() {
        let template = DrinkTemplate(name: "House Lager", category: .beer,
                                     defaultVolumeMl: 500, abv: 0.05, icon: "🍺")
        let original = ConsumptionEvent(volumeMl: 500, abv: 0.05,
                                        category: .beer, icon: "🍺", template: template)

        let copy = original.duplicated()

        #expect(copy.template === template)
    }

    @Test func duplicated_resetsTimestampToNowByDefault() {
        let lastYear = Date(timeIntervalSinceNow: -60 * 60 * 24 * 365)
        let original = ConsumptionEvent(consumptionDate: lastYear, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")

        let before = Date.now
        let copy = original.duplicated()
        let after = Date.now

        #expect(copy.consumptionDate >= before)
        #expect(copy.consumptionDate <= after)
    }

    @Test func duplicated_respectsExplicitTimestamp() {
        let target = Date(timeIntervalSince1970: 1_700_000_000)
        let original = ConsumptionEvent(volumeMl: 500, abv: 0.05,
                                        category: .beer, icon: "🍺")

        let copy = original.duplicated(consumptionDate: target)

        #expect(copy.consumptionDate == target)
    }

    @Test func duplicated_returnsDistinctInstance() {
        let original = ConsumptionEvent(volumeMl: 500, abv: 0.05,
                                        category: .beer, icon: "🍺")

        let copy = original.duplicated()

        #expect(copy !== original)
    }
}
