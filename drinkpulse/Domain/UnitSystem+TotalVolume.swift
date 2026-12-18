import Foundation

/// A total volume split into number and unit, so a figure can size them differently.
nonisolated struct TotalVolume: Equatable, Sendable {
    let value: String
    let unit: String
}

extension UnitSystem {
    /// Metric: whole millilitres while the rounded value is below 1000, then liters. Other systems:
    /// fluid ounces. Liters and ounces have one decimal below 100 and none from 100.
    nonisolated func totalVolume(ml: Double) -> TotalVolume {
        switch self {
        case .metric where ml.rounded() < 1000:
            TotalVolume(value: String(format: "%.0f", ml.rounded()), unit: volumeUnitLabel)
        case .metric:
            TotalVolume(value: Self.shortNumber(ml / 1000), unit: String(localized: "unit.liters"))
        case .usCustomary, .imperial:
            TotalVolume(value: Self.shortNumber(fluidOunces(fromMl: ml)), unit: volumeUnitLabel)
        }
    }

    private nonisolated static func shortNumber(_ value: Double) -> String {
        String(format: value < 99.95 ? "%.1f" : "%.0f", value)
    }
}
