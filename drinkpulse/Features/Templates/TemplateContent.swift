import Foundation

/// What a new or changed template stores.
struct TemplateContent: Equatable {
    var name: String
    var category: DrinkCategory
    var icon: String
    var volumeMl: Double
    var abv: Double
    var price: Double?
    var priceCurrency: String?
    var notes: String?
    var isHidden = false
}

extension TemplateContent {
    init(_ values: TemplateValues) {
        self.init(
            name: values.name, category: values.category, icon: values.icon,
            volumeMl: values.volumeMl, abv: values.abv,
            price: values.price, priceCurrency: values.priceCurrency, notes: values.notes,
            isHidden: values.isHidden
        )
    }

    /// What a form opens a saved template with: the template form and step 2 of Add Drink.
    static func usable(_ values: TemplateValues) -> TemplateContent {
        let preset = DrinkTypePreset.preset(for: values.category)
        return TemplateContent(values).usable(
            defaultVolumeMl: preset.defaultVolumeMl, defaultABV: preset.defaultABV)
    }

    /// A damaged volume or strength becomes the default of the type, so that a damaged drink cannot
    /// become a damaged template. A blank icon, which only an import can bring, becomes the type's.
    func usable(defaultVolumeMl: Double, defaultABV: Double) -> TemplateContent {
        var content = self
        if !ImportValidation.isValidVolume(volumeMl) { content.volumeMl = defaultVolumeMl }
        if !ImportValidation.isValidStrength(abv) { content.abv = defaultABV }
        if DrinkIdentity.trimmedName(icon) == nil { content.icon = DrinkTypePreset.preset(for: category).icon }
        return content
    }

    var identity: DrinkIdentity {
        DrinkIdentity(category: category, volumeMl: volumeMl, abv: abv, name: name)
    }

    /// As it is stored: the name trimmed, no blank notes, and a currency only with a price.
    var normalized: TemplateContent {
        var content = self
        content.name = DrinkIdentity.trimmedName(name) ?? ""
        content.notes = DrinkIdentity.trimmedName(notes) == nil ? nil : notes
        content.priceCurrency = price == nil ? nil : priceCurrency
        return content
    }
}
