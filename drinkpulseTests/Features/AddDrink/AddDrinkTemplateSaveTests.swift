import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// What the confirm button of step 2 stores: the drink, and the template that the switch asks for.
@MainActor
struct AddDrinkTemplateSaveTests {

    private struct SaveError: Error {}

    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.autosaveEnabled = false
    }

    private func seedRed(price: Double? = 7.5, isHidden: Bool = false) throws -> DrinkTemplate {
        let template = DrinkTemplate(
            name: "Cellar Red", category: .wine, defaultVolumeMl: 345, abv: 0.0537, icon: "🍒",
            price: price, priceCurrency: "PLN", notes: "Cellar", isArchived: isHidden)
        context.insert(template)
        try context.save()
        return template
    }

    private func recent(_ name: String? = "House Lager", icon: String = "🍻") -> DrinkFormSource {
        .pastDrink(DrinkPrefill(volumeMl: 345, abv: 0.0537, customName: name, icon: icon))
    }

    /// Opens the form for `source`, changes it and confirms.
    @discardableResult
    private func log(
        _ source: DrinkFormSource, _ category: DrinkCategory = .beer, savesTemplate: Bool = false,
        change: (inout DrinkFormValues) -> Void = { _ in }, save: TemplateActions.Save = { try $0.save() }
    ) -> ConsumptionEvent {
        confirm(source, category, savesTemplate: savesTemplate, change: change, save: save).event
    }

    private func confirm(
        _ source: DrinkFormSource, _ category: DrinkCategory = .beer, savesTemplate: Bool = false,
        change: (inout DrinkFormValues) -> Void = { _ in },
        addTemplate: DrinkFormSave.AddTemplate = TemplateActions.addOrShow,
        save: TemplateActions.Save = { try $0.save() }
    ) -> (event: ConsumptionEvent, isComplete: Bool) {
        var values = DrinkFormValues.start(
            preset: .preset(for: category), source: source, unitSystem: .metric, abvStepPermille: 5,
            profileCurrency: "EUR", now: DraftVisit.noon)
        change(&values)
        let form = DrinkFormSave(
            values: values, source: source, savesTemplate: savesTemplate, unitSystem: .metric, abvStepPermille: 5)
        let event = form.makeEvent()
        let isComplete = form.insert(event, in: context, addTemplate: addTemplate, save: save)
        return (event, isComplete)
    }

    private func templates(in context: ModelContext? = nil) throws -> [DrinkTemplate] {
        try (context ?? self.context).fetch(FetchDescriptor<DrinkTemplate>())
    }

    private func events(in context: ModelContext? = nil) throws -> [ConsumptionEvent] {
        try (context ?? self.context).fetch(FetchDescriptor<ConsumptionEvent>())
    }

    // MARK: - From a template

    @Test func event_fromATemplate_hasNameIconAndLink() throws {
        let template = try seedRed()
        let event = log(.template(TemplateValues(template)), .wine)
        #expect(event.customName == "Cellar Red")
        #expect(event.icon == "🍒")
        #expect(event.category == .wine)
        #expect(event.template === template)
        #expect(event.price == 7.5)
        #expect(event.priceCurrency == "PLN")
        #expect(event.notes == "Cellar")
        #expect(event.quantity == 1)
        #expect(event.consumptionDate == DraftVisit.noon)
        #expect(event.enteredUnit == .metric)
        #expect(try events().count == 1)
    }

    @Test func event_fromADeletedTemplate_hasNoLink() throws {
        let template = try seedRed()
        let values = TemplateValues(template)
        context.delete(template)
        try context.save()
        let event = log(.template(values), .wine)
        #expect(event.template == nil)
        #expect(event.customName == "Cellar Red")
        #expect(event.icon == "🍒")
        #expect(event.price == 7.5)
        #expect(try events().count == 1)
        #expect(try templates().isEmpty, "Logging does not bring it back")
    }

    @Test func changesOnTheForm_areForThisDrinkOnly() throws {
        let template = try seedRed()
        let before = TemplateValues(template)
        let modified = template.modifiedDate
        let event = log(.template(before), .wine, savesTemplate: true) {
            $0.volumeMl = 750
            $0.abv = 0.12
            $0.customName = "Red"
            $0.priceText = ""
            $0.notes = " "
        }
        try context.save()
        #expect(event.volumeMl == 750)
        #expect(event.customName == "Red")
        #expect(event.price == nil)
        #expect(event.priceCurrency == nil)
        #expect(event.notes == nil)
        #expect(event.template === template)
        #expect(TemplateValues(template) == before)
        #expect(template.modifiedDate == modified)
        #expect(try templates().count == 1, "A template form has no switch")
    }

    /// The price field shows six digits.
    @Test func anUntouchedPrice_isLoggedExactly() throws {
        let values = TemplateValues(try seedRed(price: 12_345.67))
        #expect(log(.template(values), .wine).price == 12_345.67)
        #expect(log(.template(values), .wine) { $0.priceText = "12345" }.price == 12_345)
    }

    @Test func anUnusablePrice_isNotLogged() throws {
        let event = log(.template(TemplateValues(try seedRed(price: -1))), .wine)
        #expect(event.price == nil)
        #expect(event.priceCurrency == nil)
        #expect(event.notes == "Cellar")
    }

    // MARK: - Icon

    @Test func event_fromRecent_keepsTheIcon() {
        #expect(log(recent(icon: "🍻")).icon == "🍻")
        #expect(log(.type).icon == DrinkTypePreset.beer.icon)
        #expect(log(.searchedName("Żywiec"), .wine).icon == DrinkTypePreset.wine.icon)
    }

    @Test(arguments: ["", " \n"])
    func event_blankIcon_getsTheTypesIcon(icon: String) {
        #expect(log(recent(icon: icon)).icon == DrinkTypePreset.beer.icon)
        let template = TemplateValues(
            DrinkTemplate(name: "Red", category: .wine, defaultVolumeMl: 175, abv: 0.13, icon: icon))
        #expect(log(.template(template), .wine).icon == DrinkTypePreset.wine.icon)
    }

    // MARK: - The switch

    @Test func switch_createsOneTemplate_withoutPriceAndNotes_andNoLink() throws {
        let event = log(recent(), savesTemplate: true) {
            $0.customName = " House Lager "
            $0.priceText = "5"
            $0.notes = "With dinner"
            $0.count = 3
        }
        #expect(!context.hasChanges, "The drink and the template are saved")
        let saved = ModelContext(container)
        let template = try #require(try templates(in: saved).first)
        #expect(try templates(in: saved).count == 1)
        #expect(try events(in: saved).count == 1)
        #expect(TemplateContent(TemplateValues(template)) == TemplateContent(
            name: "House Lager", category: .beer, icon: "🍻", volumeMl: 345, abv: 0.0537))
        #expect(event.template == nil)
        #expect(event.price == 5)
        #expect(event.notes == "With dinner")
        #expect(event.quantity == 3)

        log(recent(), savesTemplate: true)
        #expect(try templates().count == 1, "No second equal template")
        #expect(try events().count == 2)
    }

    @Test func switch_equalHidden_isShownAgain() throws {
        let template = try seedRed(isHidden: true)
        let event = log(.searchedName("cellar red"), .wine, savesTemplate: true) {
            $0.volumeMl = 345
            $0.abv = 0.0537
        }
        #expect(try templates().count == 1)
        #expect(!template.isArchived)
        #expect(template.price == 7.5, "Showing it changes nothing else")
        #expect(template.notes == "Cellar")
        #expect(event.template == nil)
        #expect(event.price == nil)
        #expect(!context.hasChanges)
    }

    @Test(arguments: ["", "  "])
    func switch_withoutAName_createsNoTemplate(name: String) throws {
        log(.type, savesTemplate: true) { $0.customName = name }
        #expect(try templates().isEmpty)
        #expect(try events().count == 1)
    }

    @Test func switchOff_createsNoTemplate() throws {
        log(recent())
        #expect(try templates().isEmpty)
        #expect(try events().count == 1)
    }

    /// The same rule as in the template form.
    @Test func switch_damagedDrink_createsAUsableTemplate() throws {
        log(.pastDrink(DrinkPrefill(volumeMl: .infinity, abv: 7, customName: "Odd", icon: " ")), savesTemplate: true)
        let template = try #require(try templates().first)
        #expect(template.defaultVolumeMl == DrinkTypePreset.beer.defaultVolumeMl(for: .metric))
        #expect(template.abv == DrinkTypePreset.beer.defaultABV)
        #expect(template.icon == DrinkTypePreset.beer.icon)
    }

    @Test func insert_isComplete_whenNothingFails() {
        #expect(confirm(recent()).isComplete, "Without the switch there is no template to miss")
        #expect(confirm(recent(), savesTemplate: true) { $0.customName = " " }.isComplete)
        #expect(confirm(recent(), savesTemplate: true).isComplete)
        #expect(confirm(recent(), savesTemplate: true).isComplete, "The equal template is there already")
    }

    @Test func switch_failedTemplate_isReported_andTheDrinkIsSaved() throws {
        let result = confirm(recent(), savesTemplate: true, addTemplate: { _, _ in throw SaveError() })
        #expect(!result.isComplete)
        #expect(!context.hasChanges, "The drink is saved all the same")
        #expect(try events(in: ModelContext(container)).count == 1)
        #expect(try templates(in: ModelContext(container)).isEmpty)
    }

    @Test func switch_failedSave_isReported_andKeepsTheDrinkAndTheTemplate() throws {
        let result = confirm(recent(), savesTemplate: true, save: { _ in throw SaveError() })
        #expect(!result.isComplete)
        #expect(context.hasChanges, "Nothing is rolled back")
        try context.save()
        #expect(try events(in: ModelContext(container)).count == 1)
        #expect(try templates(in: ModelContext(container)).count == 1)
    }

    // MARK: - Exact values

    /// Logging repairs nothing in the template itself.
    @Test func damagedTemplate_logsTheDefaultsOfItsType() throws {
        let template = DrinkTemplate(name: "Odd", category: .wine, defaultVolumeMl: -5, abv: 7, icon: "🍷")
        context.insert(template)
        let event = log(.template(TemplateValues(template)), .wine)
        #expect(event.volumeMl == DrinkTypePreset.wine.defaultVolumeMl)
        #expect(event.abv == DrinkTypePreset.wine.defaultABV)
        #expect(event.template === template)
        #expect(template.defaultVolumeMl == -5)
        #expect(template.abv == 7)
    }

    @Test func oddServing_isLoggedExactly() throws {
        let template = TemplateValues(try seedRed())
        for source in [recent(), .template(template)] {
            let event = log(source)
            #expect(event.volumeMl == 345)
            #expect(event.abv == 0.0537)
        }
    }
}
