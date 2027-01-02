import Testing
import Foundation
@testable import drinkpulse

struct ConsumptionEventDisplayNameTests {

    // MARK: - displayName: customName override

    @Test func displayName_returnsCustomName_whenSet() {
        let event = ConsumptionEvent(volumeMl: 330, abv: 0.05,
                                     category: .beer, icon: "🍺", customName: "Tyskie")
        #expect(event.displayName(in: .metric) == "Tyskie")
    }

    @Test func displayName_trimsLeadingTrailingWhitespace() {
        let event = ConsumptionEvent(volumeMl: 330, abv: 0.05,
                                     category: .beer, icon: "🍺", customName: "  Tyskie  ")
        #expect(event.displayName(in: .metric) == "Tyskie")
    }

    @Test func displayName_preservesInternalWhitespace() {
        let event = ConsumptionEvent(volumeMl: 330, abv: 0.05,
                                     category: .beer, icon: "🍺", customName: "Tyskie Full")
        #expect(event.displayName(in: .metric) == "Tyskie Full")
    }

    // MARK: - displayName: derived from category + volume when customName absent

    @Test func displayName_derivedFromVolume_whenCustomNameIsNil() {
        let event = ConsumptionEvent(volumeMl: 330, abv: 0.05,
                                     category: .beer, icon: "🍺")
        #expect(event.displayName(in: .metric) == "Can")
    }

    @Test func displayName_derivedFromVolume_whenCustomNameIsEmpty() {
        let event = ConsumptionEvent(volumeMl: 330, abv: 0.05,
                                     category: .beer, icon: "🍺", customName: "")
        #expect(event.displayName(in: .metric) == "Can")
    }

    @Test func displayName_derivedFromVolume_whenCustomNameIsWhitespaceOnly() {
        let event = ConsumptionEvent(volumeMl: 330, abv: 0.05,
                                     category: .beer, icon: "🍺", customName: "   ")
        #expect(event.displayName(in: .metric) == "Can")
    }

    @Test func displayName_exactVolumeMatch_beer473_isUSPint() {
        let event = ConsumptionEvent(volumeMl: 473, abv: 0.05,
                                     category: .beer, icon: "🍺")
        #expect(event.displayName(in: .usCustomary) == "Pint")
    }

    @Test func displayName_exactVolumeMatch_beerPintUK() {
        let event = ConsumptionEvent(volumeMl: 568, abv: 0.05,
                                     category: .beer, icon: "🍺")
        #expect(event.displayName(in: .imperial) == "Pint")
    }

    @Test func displayName_perRegionName_568IsStovepipeInUS() {
        let event = ConsumptionEvent(volumeMl: 568, abv: 0.05,
                                     category: .beer, icon: "🍺")
        #expect(event.displayName(in: .usCustomary) == "Stovepipe")
    }

    @Test func displayName_orphanedVolume_fallsBackToFormatVolume() {
        let event = ConsumptionEvent(volumeMl: 490, abv: 0.05,
                                     category: .beer, icon: "🍺")
        #expect(event.displayName(in: .metric) == "490 ml")
    }

    @Test func displayName_wineStandardGlass() {
        let event = ConsumptionEvent(volumeMl: 150, abv: 0.13,
                                     category: .wine, icon: "🍷")
        #expect(event.displayName(in: .metric) == "Standard")
    }

    @Test func displayName_customCategory_emptyDescriptor_fallsBackToFormatVolume() {
        let event = ConsumptionEvent(volumeMl: 250, abv: 0.05,
                                     category: .custom, icon: "🥤")
        #expect(event.displayName(in: .metric) == "250 ml")
    }

    // MARK: - displayName: provenance (enteredUnit, plan-0031 / ADR-0007)

    @Test func displayName_resolvesViaEnteredUnit_notCurrentProfile() {
        let event = ConsumptionEvent(volumeMl: 568, abv: 0.05, enteredUnit: .imperial, category: .beer, icon: "🍺")
        #expect(event.displayName(in: .usCustomary) == "Pint")
        #expect(event.displayName(in: .metric) == "Pint")
    }

    @Test func displayName_enteredUnitUS_gives_StovepipeRegardlessOfProfile() {
        let event = ConsumptionEvent(volumeMl: 568, abv: 0.05, enteredUnit: .usCustomary, category: .beer, icon: "🍺")
        #expect(event.displayName(in: .imperial) == "Stovepipe")
    }

    @Test func displayName_nilEnteredUnit_fallsBackToCurrentProfileUnit() {
        let event = ConsumptionEvent(volumeMl: 568, abv: 0.05,
                                     category: .beer, icon: "🍺")
        #expect(event.displayName(in: .usCustomary) == "Stovepipe")
        #expect(event.displayName(in: .imperial) == "Pint")
    }

    // MARK: - displayName: quantity ×N (plan-0025)

    @Test func displayName_appendsQuantity_whenMoreThanOne() {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, quantity: 10, category: .beer, icon: "🍺")
        #expect(event.displayName(in: .metric) == "Bottle ×10")
    }

    @Test func displayName_noQuantitySuffix_whenOne() {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        #expect(event.displayName(in: .metric) == "Bottle")
    }

    @Test func displayName_customNameWithQuantity() {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, quantity: 3, category: .beer, icon: "🍺", customName: "Tyskie")
        #expect(event.displayName(in: .metric) == "Tyskie ×3")
    }
}
