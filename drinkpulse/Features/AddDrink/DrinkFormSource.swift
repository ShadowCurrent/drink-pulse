/// What step 2 starts from.
enum DrinkFormSource: Equatable {
    /// A type from the list, with its default volume and strength.
    case type
    /// A type picked for a searched name, the trimmed phrase. Volume and strength are the type's
    /// defaults.
    case searchedName(String)
    /// A Recent or history row, with its volume, strength and name.
    case pastDrink(DrinkPrefill)
    /// A template of the user, with its volume, strength and name.
    case template(TemplateValues)

    var prefill: DrinkPrefill? {
        switch self {
        case .type, .searchedName: nil
        case .pastDrink(let prefill): prefill
        case .template(let template): DrinkPrefill(template)
        }
    }

    /// The name the form starts with.
    var startingName: String {
        switch self {
        case .type: ""
        case .searchedName(let phrase): phrase
        case .pastDrink, .template: prefill?.customName ?? ""
        }
    }
}
