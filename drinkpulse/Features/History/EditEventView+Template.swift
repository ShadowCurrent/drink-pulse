import SwiftUI

/// Save as Template in Edit Drink (plan 0057). It neither saves nor changes the drink.
extension EditEventView {
    /// The form's values, saved or not. Price and notes stay with the drink.
    static func templateStart(
        from values: DrinkFormValues, icon: String, unitSystem: UnitSystem, abvStepPermille: Int
    ) -> TemplateFormStart {
        .drink(
            category: values.category, icon: icon, volumeMl: values.volumeMl, abv: values.abv,
            name: values.customName, unitSystem: unitSystem, abvStepPermille: abvStepPermille
        )
    }

    var templateButton: some View {
        Button(TemplateText.saveAction, systemImage: SaveAsTemplateLook.symbol) {
            // So that the keyboard neither covers the form nor comes back after it.
            isTyping = false
            newTemplate = Self.templateStart(
                from: formValues, icon: serving.icon, unitSystem: unitSystem, abvStepPermille: abvStepPermille)
        }
        .tint(.primary)
        .accessibilityIdentifier("editDrink.template")
    }
}
