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
