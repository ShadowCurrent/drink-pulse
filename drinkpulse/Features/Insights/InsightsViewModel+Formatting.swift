import Foundation

extension InsightsViewModel {

    // MARK: - Formatting

    func formattedValue(_ grams: Double) -> String {
        display.formattedValue(grams) + " " + display.unitLabel
    }

    var displayUnitDivisor: Double { display.unit.gramsPerUnit(for: display.guideline) }

    var displayUnitLabel: String { display.unitLabel }

    /// Y-axis title of the Insights charts: names the display unit the plotted values are in (B3,
    /// quick-261206-k7q). The UK split mirrors `AlcoholUnit.unitLabel(for:)`.
    var chartValueAxisTitle: String {
        guard display.unit == .standardDrinks else {
            return String(localized: "insights.chart.axis.grams")
        }
        return display.guideline == .uk
            ? String(localized: "insights.chart.axis.units")
            : String(localized: "insights.chart.axis.standardDrinks")
    }

    /// A number in the user's unit without its label (the comparison gauges add the label).
    func formattedNumber(_ grams: Double) -> String {
        display.formattedValue(grams)
    }

    func formattedSpend(_ amount: Double) -> String {
        let code = profile?.currency ?? CurrencyCatalog.defaultCode
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.currencyCode = code
        return fmt.string(from: NSNumber(value: amount)) ?? "\(code) \(String(format: "%.2f", amount))"
    }

    func guidelineShortName(_ g: GuidelineChoice) -> String {
        switch g {
        case .who: return String(localized: "insights.guideline.who")
        case .uk:  return String(localized: "insights.guideline.nhs")
        case .de:  return String(localized: "insights.guideline.dhs")
        default:   return g.rawValue.uppercased()
        }
    }

    /// Visible row title in Guideline Comparison: the user's own guideline carries a check mark.
    func comparisonRowTitle(for item: GuidelineComparison) -> String {
        item.guideline == guidelineChoice ? "\(item.name) ✓" : item.name
    }

    /// Spoken row label: VoiceOver hears "<name>, your guideline" instead of "check mark".
    func comparisonRowSpokenTitle(for item: GuidelineComparison) -> String {
        guard item.guideline == guidelineChoice else { return item.name }
        return String(format: String(localized: "insights.guideline.yours.accessibilityLabel"), item.name)
    }
}
