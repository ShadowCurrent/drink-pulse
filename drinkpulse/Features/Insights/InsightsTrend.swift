import Foundation

/// What the Insights hero trend line says about the compared previous total (audit M7).
/// The trend stays neutral (no red / green, VOICE.md): the symbol and the number state the
/// direction, they do not judge it.
nonisolated enum InsightsTrend: Equatable {
    /// The compared previous total is 0 g: nothing to compare, so no percent and no symbol.
    case noPreviousDrinks
    /// `fraction` is (current - previous) / previous, `previousGrams` the compared previous total.
    case change(fraction: Double, previousGrams: Double)

    /// |change| <= 1% (inclusive) reads as unchanged: "0%" next to the `equal` symbol, so the
    /// icon and the number cannot disagree (D-01). Outside it the symbol is an arrow and the
    /// text is the nearest whole percent with its sign.
    static let unchangedBand = 0.01

    private enum Direction { case unchanged, up, down }

    private var direction: Direction? {
        switch self {
        case .noPreviousDrinks:
            return nil
        case .change(let fraction, _):
            if abs(fraction) <= Self.unchangedBand { return .unchanged }
            return fraction > 0 ? .up : .down
        }
    }

    var symbolName: String? {
        switch direction {
        case nil:        return nil
        case .unchanged: return "equal"
        case .up:        return "arrow.up.right"
        case .down:      return "arrow.down.right"
        }
    }

    var percentText: String? {
        guard case .change(let fraction, _) = self, let direction else { return nil }
        if direction == .unchanged { return "0%" }
        let rounded = (fraction * 100).rounded()
        return "\(Int(exactly: rounded) ?? Int.max)%"
    }
}

/// The hero trend line as text plus an optional SF Symbol name (none: plain text).
nonisolated struct InsightsTrendDisplay: Equatable {
    let text: String
    let symbolName: String?
}

extension InsightsViewModel {
    /// `nil` for All Time, which shows no trend line.
    var trend: InsightsTrend? {
        guard !isAllTime else { return nil }
        let previous = prevPeriodTotalGrams
        guard previous > 0 else { return .noPreviousDrinks }
        return .change(fraction: trendFraction, previousGrams: previous)
    }

    var trendDisplay: InsightsTrendDisplay? {
        guard let trend else { return nil }
        let periodLabel = period.localizedLabel.lowercased()
        switch trend {
        case .noPreviousDrinks:
            let text = String(format: String(localized: "insights.hero.noPrevDrinks"), periodLabel)
            return InsightsTrendDisplay(text: text, symbolName: nil)
        case .change(_, let previousGrams):
            let percent = trend.percentText ?? ""
            let text = String(format: String(localized: "insights.hero.vsPrev"),
                              percent, periodLabel, formattedValue(previousGrams))
            return InsightsTrendDisplay(text: text, symbolName: trend.symbolName)
        }
    }
}
