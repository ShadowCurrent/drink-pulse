import Foundation

/// The one rule for "the same drink": type, volume, strength without floating-point noise, and the
/// trimmed name ignoring case. Recent, the search, templates and the switch in Add Drink use it.
nonisolated struct DrinkIdentity: Hashable, Sendable {
    private let category: DrinkCategory
    private let volume: Double?
    private let strength: Double?
    private let name: String?

    init(category: DrinkCategory, volumeMl: Double, abv: Double, name: String?) {
        self.category = category
        volume = Self.key(volumeMl)
        strength = Self.key(AlcoholStrength.comparisonKey(abv))
        self.name = Self.trimmedName(name)?.lowercased()
    }

    /// The name without surrounding whitespace, `nil` when nothing is left.
    static func trimmedName(_ name: String?) -> String? {
        guard let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return nil }
        return trimmed
    }

    /// NaN (stored by an import before `ImportValidation`) does not equal itself, so the drink would
    /// be new each time and its row would have no stable id.
    private static func key(_ amount: Double) -> Double? { amount.isNaN ? nil : amount }
}
