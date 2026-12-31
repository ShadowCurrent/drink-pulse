import Foundation

/// What the template form opens with. A value, so the form never holds a model that could be deleted.
struct TemplateFormStart: Identifiable, Equatable {
    enum Origin: Equatable { case empty, drink, template(UUID) }

    let id: UUID
    let origin: Origin
    let content: TemplateContent

    /// Beer with its defaults for the user's settings.
    static func empty(unitSystem: UnitSystem, abvStepPermille: Int) -> TemplateFormStart {
        let beer = DrinkTypePreset.beer
        return TemplateFormStart(id: UUID(), origin: .empty, content: TemplateContent(
            name: "", category: beer.category, icon: beer.icon,
            volumeMl: beer.defaultVolumeMl(for: unitSystem),
            abv: DrinkServingOptions.strength(beer.defaultABV, for: beer, stepPermille: abvStepPermille)
        ))
    }

    /// A drink from the history or from a form. Price and notes belong to that one drink, so they are
    /// not taken over.
    static func drink(
        category: DrinkCategory, icon: String, volumeMl: Double, abv: Double, name: String?,
        unitSystem: UnitSystem, abvStepPermille: Int
    ) -> TemplateFormStart {
        let preset = DrinkTypePreset.preset(for: category)
        let content = TemplateContent(
            name: DrinkIdentity.trimmedName(name) ?? "", category: category, icon: icon, volumeMl: volumeMl, abv: abv)
        return TemplateFormStart(id: UUID(), origin: .drink, content: content.usable(
            defaultVolumeMl: preset.defaultVolumeMl(for: unitSystem),
            defaultABV: DrinkServingOptions.strength(preset.defaultABV, for: preset, stepPermille: abvStepPermille)
        ))
    }

    static func template(_ values: TemplateValues) -> TemplateFormStart {
        TemplateFormStart(id: values.uuid, origin: .template(values.uuid), content: .usable(values))
    }
}
