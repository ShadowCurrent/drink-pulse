import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct TemplateFormValuesTests {

    private func empty(_ unitSystem: UnitSystem = .metric, step: Int = 5) -> TemplateFormValues {
        TemplateFormValues(.empty(unitSystem: unitSystem, abvStepPermille: step), profileCurrency: "EUR")
    }

    private func drink(
        _ category: DrinkCategory = .beer, icon: String = "🍺", volumeMl: Double = 330, abv: Double = 0.052,
        name: String? = "Pils", unitSystem: UnitSystem = .metric, step: Int = 5
    ) -> TemplateFormValues {
        TemplateFormValues(
            .drink(category: category, icon: icon, volumeMl: volumeMl, abv: abv, name: name,
                   unitSystem: unitSystem, abvStepPermille: step),
            profileCurrency: "EUR")
    }

    private func template(
        _ category: DrinkCategory = .beer, icon: String = "🍺", volumeMl: Double = 330, abv: Double = 0.052,
        name: String = "Pils", price: Double? = nil, currency: String? = nil, notes: String? = nil,
        isHidden: Bool = false, profileCurrency: String = "EUR"
    ) -> TemplateFormValues {
        let template = DrinkTemplate(
            name: name, category: category, defaultVolumeMl: volumeMl, abv: abv, icon: icon,
            price: price, priceCurrency: currency, notes: notes, isArchived: isHidden)
        return TemplateFormValues(.template(TemplateValues(template)), profileCurrency: profileCurrency)
    }

    // MARK: - Empty form

    @Test(arguments: [UnitSystem.metric, .usCustomary, .imperial], [5, 1])
    func empty_startsAsBeer_withTheTypesDefaults_andCannotBeSaved(unitSystem: UnitSystem, step: Int) {
        let values = empty(unitSystem, step: step)
        #expect(values.category == .beer)
        #expect(values.icon == DrinkTypePreset.beer.icon)
        #expect(values.volumeMl == DrinkTypePreset.beer.defaultVolumeMl(for: unitSystem))
        #expect(values.abv == DrinkServingOptions.strength(
            DrinkTypePreset.beer.defaultABV, for: .beer, stepPermille: step))
        #expect(values.name.isEmpty)
        #expect(!values.canSave)
    }

    @Test func canSave_needsMoreThanSpaces() {
        var values = empty()
        values.name = "  \n"
        #expect(!values.canSave)
        values.name = " Ale "
        #expect(values.canSave)
        #expect(values.content.name == "Ale")
    }

    @Test func empty_changeType_takesVolumeStrengthAndIconOfTheNewType() {
        var values = empty()
        for type in [DrinkCategory.wine, .vodka, .custom, .beer] {
            values.changeType(to: type, unitSystem: .metric, abvStepPermille: 5)
            let preset = DrinkTypePreset.preset(for: type)
            #expect(values.category == type)
            #expect(values.icon == preset.icon)
            #expect(values.volumeMl == preset.defaultVolumeMl(for: .metric))
            #expect(values.abv == DrinkServingOptions.strength(preset.defaultABV, for: preset, stepPermille: 5))
        }
    }

    @Test func empty_changeType_keepsWhatTheUserChanged() {
        let wine = DrinkTypePreset.wine

        var volume = empty()
        volume.volumeMl = 330
        volume.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        #expect(volume.volumeMl == 330)
        #expect(volume.abv == wine.defaultABV)
        #expect(volume.icon == wine.icon)

        var strength = empty()
        strength.abv = 0.07
        strength.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        #expect(strength.volumeMl == wine.defaultVolumeMl(for: .metric))
        #expect(strength.abv == 0.07)
        #expect(strength.icon == wine.icon)

        var icon = empty()
        icon.pickIcon("🌵")
        icon.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        #expect(icon.volumeMl == wine.defaultVolumeMl(for: .metric))
        #expect(icon.abv == wine.defaultABV)
        #expect(icon.icon == "🌵")
    }

    /// The kept volume equals the default of a type on the way, and still is the user's.
    @Test func empty_changedVolume_staysThroughSeveralTypes() {
        var values = empty()
        values.volumeMl = DrinkTypePreset.wine.defaultVolumeMl(for: .metric)
        for type in [DrinkCategory.wine, .cider, .vodka] {
            values.changeType(to: type, unitSystem: .metric, abvStepPermille: 5)
        }
        #expect(values.volumeMl == DrinkTypePreset.wine.defaultVolumeMl(for: .metric))
    }

    // MARK: - Type change of a drink or template

    @Test func drink_changeType_keepsVolumeAndStrength() {
        var values = drink()
        values.changeType(to: .cider, unitSystem: .metric, abvStepPermille: 5)
        #expect(values.category == .cider)
        #expect(values.volumeMl == 330)
        #expect(values.abv == 0.052)
        #expect(values.icon == DrinkTypePreset.cider.icon)
    }

    @Test func template_changeType_keepsThem() {
        var values = template()
        values.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        #expect(values.content.category == .wine)
        #expect(values.content.volumeMl == 330)
        #expect(values.content.abv == 0.052)
        #expect(values.volumeOptions(in: .metric).contains { $0.volumeMl == 330 }, "The wheel must offer its value")
        #expect(values.abvValues(stepPermille: 5).contains(0.052))
    }

    @Test func changeType_keepsAnOwnIcon() {
        var foreign = template(icon: "🍻")
        foreign.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        #expect(foreign.icon == "🍻")

        var picked = template()
        picked.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        picked.pickIcon(DrinkTypePreset.wine.icon)
        picked.changeType(to: .beer, unitSystem: .metric, abvStepPermille: 5)
        #expect(picked.icon == DrinkTypePreset.wine.icon, "A picked icon stays, even the one of the type")
    }

    @Test func changeType_backAndForth_restoresTheIcon() {
        var values = template()
        values.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        values.changeType(to: .beer, unitSystem: .metric, abvStepPermille: 5)
        #expect(values.icon == "🍺")

        var own = template(.wine, icon: DrinkTypePreset.beer.icon)
        for type in [DrinkCategory.beer, .cider, .wine] {
            own.changeType(to: type, unitSystem: .metric, abvStepPermille: 5)
        }
        #expect(own.icon == DrinkTypePreset.beer.icon, "Also an own icon that is the one of a type on the way")
    }

    /// The list has one row for Brandy and Cognac, which picks `.brandy`.
    @Test func cognac_staysCognac_onItsOwnRow() {
        var values = template(.cognac, icon: DrinkTypePreset.cognac.icon)
        values.changeType(to: .brandy, unitSystem: .metric, abvStepPermille: 5)
        #expect(values.category == .cognac)
        values.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        values.changeType(to: .brandy, unitSystem: .metric, abvStepPermille: 5)
        #expect(values.category == .cognac)
        #expect(values.icon == DrinkTypePreset.cognac.icon)
    }

    // MARK: - Start values

    @Test(arguments: [Double.infinity, .nan, 0, -5, ImportValidation.maxVolumeMl + 1])
    func drink_infiniteVolume_startsWithTheDefault(volumeMl: Double) {
        #expect(drink(volumeMl: volumeMl, unitSystem: .imperial).volumeMl
            == DrinkTypePreset.beer.defaultVolumeMl(for: .imperial))
        #expect(template(volumeMl: volumeMl).volumeMl == DrinkTypePreset.beer.defaultVolumeMl)
    }

    @Test(arguments: [1.01, -0.01, Double.nan, .infinity])
    func drink_strengthAboveOne_startsWithTheDefault(abv: Double) {
        #expect(drink(abv: abv).abv == DrinkTypePreset.beer.defaultABV)
        #expect(template(abv: abv).abv == DrinkTypePreset.beer.defaultABV)
    }

    @Test func alcoholFreeDrink_keepsZero() {
        #expect(drink(abv: 0).abv == 0)
    }

    @Test func blankIcon_startsWithTheTypesIcon() {
        #expect(drink(.wine, icon: " ").icon == DrinkTypePreset.wine.icon)
        #expect(template(.wine, icon: "").icon == DrinkTypePreset.wine.icon)
    }

    @Test func drink_hasNoPriceAndNotes() {
        let values = drink(name: nil)
        #expect(values.name.isEmpty)
        #expect(values.priceText.isEmpty)
        #expect(values.notes.isEmpty)
        #expect(values.content.price == nil)
        #expect(values.content.priceCurrency == nil)
        #expect(values.content.notes == nil)
        #expect(!values.content.isHidden)
    }

    @Test func template_startsWithEveryValue() {
        let values = template(price: 7.5, currency: "PLN", notes: "Cellar", isHidden: true)
        #expect(values.priceText == "7.5")
        #expect(values.currency == "PLN")
        #expect(values.notes == "Cellar")
        #expect(values.isHidden)
        #expect(values.content == TemplateContent(
            name: "Pils", category: .beer, icon: "🍺", volumeMl: 330, abv: 0.052,
            price: 7.5, priceCurrency: "PLN", notes: "Cellar", isHidden: true))
    }

    // MARK: - Exact values

    @Test func oddServing_isKeptExactly() {
        for values in [template(volumeMl: 345, abv: 0.0537),
                       drink(volumeMl: 345, abv: 0.0537, unitSystem: .imperial, step: 5)] {
            #expect(values.content.volumeMl == 345)
            #expect(values.content.abv == 0.0537)
            #expect(values.volumeOptions(in: .imperial).contains { $0.volumeMl == 345 })
            #expect(values.abvValues(stepPermille: 5).contains(0.0537))
        }
    }

    @Test func oddServing_isOfferedAgain_afterAnotherPick() {
        var values = template(volumeMl: 345, abv: 0.0537)
        values.volumeMl = 500
        values.abv = 0.05
        #expect(values.volumeOptions(in: .metric).contains { $0.volumeMl == 345 })
        #expect(values.abvValues(stepPermille: 5).contains(0.0537))
    }

    /// The field shows six digits at most.
    @Test func untouchedPrice_isKeptExactly() {
        var values = template(price: 1234.5678, currency: "EUR")
        #expect(values.priceText == "1234.57")
        #expect(values.content.price == 1234.5678)
        values.priceText = "12,5"
        #expect(values.content.price == 12.5)
        values.priceText = ""
        #expect(values.content.price == nil)
    }

    @Test func unusableStoredPrice_isRemoved() {
        #expect(template(price: -.infinity, currency: "EUR").content.price == nil)
    }

    /// An import can bring spaces around the notes. They stay until the user changes the text.
    @Test func untouchedNotes_areKeptExactly() {
        var values = template(notes: " Cellar ")
        #expect(values.content.notes == " Cellar ")
        values.notes = "  Attic "
        #expect(values.content.notes == "Attic")
        values.notes = "  "
        #expect(values.content.notes == nil)
    }

    // MARK: - Currency and changes

    @Test func currencyWithoutPrice_isNotStored() {
        var values = empty()
        values.currency = "PLN"
        #expect(values.content.priceCurrency == nil)
        values.priceText = "5"
        #expect(values.content.priceCurrency == "PLN")
        values.currency = nil
        #expect(values.content.priceCurrency == "EUR", "The profile's currency when none was picked")
    }

    @Test func isUnchanged_ignoresSpacesAndProfileCurrency() {
        let start = template(price: 5, notes: "Cellar")
        var values = start
        values.name = "  Pils "
        values.notes = "Cellar\n"
        values.profileCurrency = "PLN"
        #expect(values.isUnchanged(from: start))
    }

    @Test func isUnchanged_noticesEveryField() {
        let start = template(price: 5, currency: "EUR", notes: "Cellar")
        let changes: [(String, (inout TemplateFormValues) -> Void)] = [
            ("name", { $0.name = "Ale" }),
            ("type", { $0.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5) }),
            ("icon", { $0.pickIcon("🌵") }),
            ("volume", { $0.volumeMl = 500 }),
            ("strength", { $0.abv = 0.05 }),
            ("price", { $0.priceText = "6" }),
            ("currency", { $0.currency = "PLN" }),
            ("notes", { $0.notes = "" }),
            ("hidden", { $0.isHidden = true }),
        ]
        for (field, change) in changes {
            var values = start
            change(&values)
            #expect(!values.isUnchanged(from: start), "\(field)")
        }
    }

    @Test func isUnchanged_afterPuttingTheTypeBack() {
        let start = template()
        var values = start
        values.changeType(to: .wine, unitSystem: .metric, abvStepPermille: 5)
        values.changeType(to: .beer, unitSystem: .metric, abvStepPermille: 5)
        #expect(values.isUnchanged(from: start))
    }
}
