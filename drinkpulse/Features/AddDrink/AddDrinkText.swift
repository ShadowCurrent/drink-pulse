import Foundation

/// The texts for logging a drink under the searched name.
enum AddDrinkText {
    static func logAs(_ name: String) -> String { String(localized: "addDrink.logAs \(name)") }
    static func addNamed(_ name: String) -> String { String(localized: "addDrink.addNamed \(name)") }
    static var typeChoiceTitle: String { String(localized: "addDrink.typeChoice.title") }
}
