import Foundation

/// What an Add Drink search offers besides its results.
enum AddDrinkSearchOffer: Equatable {
    case nothing
    /// Something matches, but nothing is exactly the phrase.
    case addRow(name: String)
    /// Nothing matches.
    case typeChoice(name: String)

    /// `matchingNames`: every type name, every template's display name and every past drink's name that
    /// matches `query`, not only the listed rows. The offered name is the trimmed query in the user's spelling.
    static func make(query: String, matchingNames: [String]) -> AddDrinkSearchOffer {
        let name = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return .nothing }
        guard !matchingNames.isEmpty else { return .typeChoice(name: name) }
        // A set, so a name with many events is compared once.
        let isKnown = Set(matchingNames).contains {
            SearchTextMatcher.isWholeMatch($0.trimmingCharacters(in: .whitespacesAndNewlines), query: name)
        }
        return isKnown ? .nothing : .addRow(name: name)
    }
}
