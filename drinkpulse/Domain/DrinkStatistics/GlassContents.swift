import Foundation

/// Everything that was in the glass, and the pure alcohol in it.
nonisolated struct GlassContents: Equatable, Sendable {
    let totalMl: Double
    let pureMl: Double

    /// Share of pure alcohol, 0 when there is nothing in the glass.
    var pureFraction: Double { totalMl > 0 ? pureMl / totalMl : 0 }

    init(drinks: [LoggedDrink]) {
        totalMl = drinks.reduce(0) { $0 + $1.totalMl }
        pureMl = drinks.reduce(0) { $0 + $1.pureMl }
    }
}
