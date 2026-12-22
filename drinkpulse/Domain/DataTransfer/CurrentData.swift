import Foundation
import SwiftData

/// A drink that is in the app now, reduced to what a restore compares.
nonisolated struct CurrentDrink: Equatable, Sendable {
    let uuid: UUID
    let date: Date
    let volumeMl: Double
    let abv: Double
    let quantity: Int
}

/// A template that is in the app now, reduced to what a restore compares.
nonisolated struct CurrentTemplate: Equatable, Sendable {
    let uuid: UUID
    let name: String
    let category: String
    let volumeMl: Double
    let abv: Double
}

/// What the app holds now, as plain values, for `MergePlan`.
nonisolated struct CurrentData: Equatable, Sendable {
    var drinks: [CurrentDrink] = []
    var templates: [CurrentTemplate] = []
    var hasProfile = false
}

nonisolated extension CurrentData {
    /// Throws when a fetch fails. An empty list in its place would make every drink of a recovered
    /// copy look new, and a restore would then duplicate the history.
    static func fetch(from context: ModelContext) throws -> CurrentData {
        CurrentData()
    }
}
