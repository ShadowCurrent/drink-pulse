import Foundation

/// What the Add Drink sheet pushes.
enum AddDrinkRoute: Hashable {
    /// Step 2 for a type with its defaults.
    case preset(DrinkCategory)
    /// Step 2 for a past drink from Recent (D0047-4) or from the history search.
    case recent(RecentDrink)
    /// Step 2 for a template of the user.
    case template(TemplateValues)
    /// Step 2 for a type, with the searched phrase as the name.
    case searchedName(DrinkCategory, name: String)
    /// The types to log the searched phrase as.
    case typeChoice(name: String)
}

/// The serving, strength, name and icon that a past drink or a template brings to step 2. Count, date,
/// notes and price are not part of it: a past drink is repeated, not its occasion. The price and notes of
/// a template come from the template itself (`DrinkFormSource`).
struct DrinkPrefill: Equatable {
    let volumeMl: Double
    let abv: Double
    let customName: String?
    /// Blank only for an imported past drink; the logged drink then gets the icon of its type.
    let icon: String

    init(volumeMl: Double, abv: Double, customName: String?, icon: String) {
        self.volumeMl = volumeMl
        self.abv = abv
        self.customName = customName
        self.icon = icon
    }

    init(_ drink: RecentDrink) {
        self.init(volumeMl: drink.volumeMl, abv: drink.abv, customName: drink.customName, icon: drink.icon)
    }

    /// Only usable values: a damaged template opens with the defaults of its type.
    init(_ template: TemplateValues) {
        let content = TemplateContent.usable(template)
        self.init(
            volumeMl: content.volumeMl, abv: content.abv,
            customName: DrinkIdentity.trimmedName(content.name), icon: content.icon)
    }
}
