import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// What the template button of Edit Drink opens the template form with, and the icon in the type row.
@MainActor
struct EditEventTemplateStartTests {

    private func values(
        category: DrinkCategory = .beer, volumeMl: Double = 500, abv: Double = 0.05, name: String = ""
    ) -> DrinkFormValues {
        DrinkFormValues(
            category: category, volumeMl: volumeMl, abv: abv, lastNormalABV: nil, count: 3, date: .now,
            customName: name, notes: "On the porch", priceText: "4.5", currency: "EUR", profileCurrency: "USD")
    }

    private func start(_ values: DrinkFormValues, icon: String = "🍺") -> TemplateFormStart {
        EditEventView.templateStart(from: values, icon: icon, unitSystem: .metric, abvStepPermille: 5)
    }

    private func serving(category: DrinkCategory = .beer, icon: String) -> EditDrinkServing {
        EditDrinkServing(event: ConsumptionEvent(volumeMl: 500, abv: 0.05, category: category, icon: icon))
    }

    // MARK: - Template form

    @Test func start_usesTheValuesOnTheScreen_notTheStoredOnes() {
        let event = ConsumptionEvent(
            volumeMl: 500, abv: 0.05, category: .beer, icon: "🍻", customName: "House Lager")
        var serving = EditDrinkServing(event: event)
        serving.changeType(to: .wine)
        serving.volumeMl = 187
        serving.abv = 0.1234
        let onScreen = values(
            category: serving.category, volumeMl: serving.volumeMl, abv: serving.abv, name: " Porch Wine ")

        let start = start(onScreen, icon: serving.icon)

        #expect(start.origin == .drink)
        #expect(start.content.category == .wine)
        #expect(start.content.icon == DrinkTypePreset.wine.icon)
        #expect(start.content.volumeMl == 187)
        #expect(start.content.abv == 0.1234)
        #expect(start.content.name == "Porch Wine")
        #expect(event.customName == "House Lager")
        #expect(event.category == .beer)
    }

    @Test func start_keepsAnIconOfItsOwn() {
        #expect(start(values(), icon: "🍻").content.icon == "🍻")
    }

    @Test func start_hasNoPriceAndNotes() {
        let content = start(values(name: "Porch Beer")).content
        #expect(content.name == "Porch Beer")
        #expect(content.price == nil)
        #expect(content.priceCurrency == nil)
        #expect(content.notes == nil)
    }

    @Test(arguments: [(Double.nan, Double.nan), (0, -0.1), (-5, 1.5)])
    func start_damagedDrink_usesDefaults(volumeMl: Double, abv: Double) {
        let content = start(values(category: .wine, volumeMl: volumeMl, abv: abv), icon: " ").content
        #expect(content.category == .wine)
        #expect(content.volumeMl == DrinkTypePreset.wine.defaultVolumeMl(for: .metric))
        #expect(content.abv == DrinkServingOptions.strength(
            DrinkTypePreset.wine.defaultABV, for: .wine, stepPermille: 5))
        #expect(content.icon == DrinkTypePreset.wine.icon)
    }

    // MARK: - Type row

    @Test func typeRowIcon_isTheStoredOne_andFollowsATypeChange() {
        var serving = serving(icon: "🍻")
        #expect(serving.shownIcon == "🍻")
        serving.changeType(to: .wine)
        #expect(serving.shownIcon == DrinkTypePreset.wine.icon)
        serving.changeType(to: .beer)
        #expect(serving.shownIcon == "🍻")
    }

    /// Only an import can bring a blank icon. It is shown as the type's and stays stored as it is.
    @Test(arguments: ["", " \n"])
    func typeRowIcon_isTheTypes_whenTheStoredOneIsBlank(icon: String) {
        let serving = serving(category: .wine, icon: icon)
        #expect(serving.shownIcon == DrinkTypePreset.wine.icon)
        #expect(serving.icon == icon)
    }

    // MARK: - Look

    /// Swipe actions draw the filled variant.
    @Test func symbol_existsAsOutlineAndFilled() {
        #expect(UIImage(systemName: SaveAsTemplateLook.symbol) != nil)
        #expect(UIImage(systemName: SaveAsTemplateLook.symbol + ".fill") != nil)
    }

    @Test(arguments: Look.all)
    func swipeTint_meetsTextContrast_underWhite(_ look: Look) {
        let ratio = contrastRatio(drawn(.white, look), drawn(SaveAsTemplateLook.swipeTint, look))
        #expect(ratio >= 4.5, "\(look): \(ratio)")
    }
}
