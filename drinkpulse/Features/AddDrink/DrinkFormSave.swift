import Foundation
import OSLog
import SwiftData

/// What the confirm button of step 2 stores: the drink, and the template that the switch asks for.
@MainActor
struct DrinkFormSave {
    let values: DrinkFormValues
    let source: DrinkFormSource
    let savesTemplate: Bool
    let unitSystem: UnitSystem
    let abvStepPermille: Int

    typealias AddTemplate = @MainActor (TemplateContent, ModelContext) throws -> Void

    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "AddDrink")

    func makeEvent() -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: values.date,
            volumeMl: values.volumeMl,
            abv: values.abv,
            quantity: values.count,
            enteredUnit: unitSystem,
            category: values.category,
            icon: icon,
            customName: values.savedName,
            notes: values.savedNotes,
            price: price,
            priceCurrency: values.savedCurrency
        )
    }

    /// Links the drink to its template. Without the switch the context saves on its own, as for every
    /// other drink. With it, one save stores the drink and the template.
    ///
    /// Returns false when the template that the switch asks for may be missing. Nothing is rolled back,
    /// because that would drop the drink.
    func insert(
        _ event: ConsumptionEvent, in context: ModelContext,
        addTemplate: AddTemplate = TemplateActions.addOrShow, save: TemplateActions.Save = { try $0.save() }
    ) -> Bool {
        context.insert(event)
        RecordDeduplicator.ensureUniqueIdentity(event, in: context)
        event.template = template(in: context)
        guard let content = templateContent(icon: event.icon) else { return true }
        var isComplete = true
        do {
            try addTemplate(content, context)
        } catch {
            // Logged there. The drink is saved all the same.
            isComplete = false
        }
        do {
            try save(context)
        } catch {
            // The context tries again on its own, so the template can still appear.
            isComplete = false
            Self.logger.error("Drink with template save failed: \(String(describing: type(of: error)), privacy: .public)")
        }
        return isComplete
    }

    /// The icon of the drink or template the form was opened with. Only an import can bring a blank one.
    private var icon: String {
        guard let icon = source.prefill?.icon, DrinkIdentity.trimmedName(icon) != nil else {
            return DrinkTypePreset.preset(for: values.category).icon
        }
        return icon
    }

    /// The field shows six digits at most, so an untouched text stands for the template's exact price.
    private var price: Double? {
        guard let entered = values.savedPrice else { return nil }
        return values.priceText == source.startingPriceText ? source.template?.price : entered
    }

    private func template(in context: ModelContext) -> DrinkTemplate? {
        guard let uuid = source.template?.uuid else { return nil }
        // A failure is logged there. A drink without the link looks the same everywhere.
        return try? TemplateActions.template(uuid, in: context)
    }

    /// `nil` when no template is wanted. The rules for a damaged drink are those of the template form.
    private func templateContent(icon: String) -> TemplateContent? {
        guard savesTemplate, source.template == nil, let name = values.savedName else { return nil }
        return TemplateFormStart.drink(
            category: values.category, icon: icon, volumeMl: values.volumeMl, abv: values.abv, name: name,
            unitSystem: unitSystem, abvStepPermille: abvStepPermille
        ).content
    }
}
