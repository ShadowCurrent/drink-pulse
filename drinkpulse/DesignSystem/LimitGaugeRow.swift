import SwiftUI

/// A labelled linear capacity gauge (plan 0046, D0046-5; prototype `CardComponents`): replaces
/// the hand-drawn capsule + `GeometryReader` bars. The tint is the risk tone of the fraction;
/// risk is never colour alone (percent and "over the limit" text carry it too). The VoiceOver
/// value comes from the String Catalog (`dashboard.overview.gauge.accessibilityValue`).
/// The "over the limit" line appears when `RiskLevel.isOverLimit(pct:)` says so, the same rule as
/// the tone and the hero status.
struct LimitGaugeRow: View {
    @Environment(\.numbersCountDown) private var countsDown
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: String
    let consumedGrams: Double
    let limitGrams: Double
    /// Formats grams in the user's unit, without the unit label.
    let format: (Double) -> String
    let unitLabel: String
    /// Reduce Motion probe site for UI tests (Today's rows keep `overviewBar`).
    var motionProbeSite: String? = nil
    /// Spoken name of the row; defaults to `title`. Set it when the visible title carries a glyph
    /// that VoiceOver would read literally.
    var accessibilityTitle: String? = nil

    /// 0 when there is no limit (a profile without a daily limit must not divide by zero).
    nonisolated static func fraction(consumed: Double, limit: Double) -> Double {
        limit > 0 ? consumed / limit : 0
    }

    /// True when the row's consumption is over its limit by `RiskLevel.isOverLimit(pct:)`.
    nonisolated static func isOverLimit(consumed: Double, limit: Double) -> Bool {
        RiskLevel.isOverLimit(pct: fraction(consumed: consumed, limit: limit))
    }

    /// The spoken value of the row, built from the catalog format. The percent comes from
    /// `DPPercent`, the same helper as the Today hero arc, so the visible and the spoken number
    /// agree.
    nonisolated static func spokenValue(consumed: String, limit: String,
                                        unitLabel: String, fraction: Double) -> String {
        String(format: String(localized: "dashboard.overview.gauge.accessibilityValue"),
               consumed, limit, unitLabel, DPPercent.limitPercent(fraction))
    }

    private var fraction: Double { Self.fraction(consumed: consumedGrams, limit: limitGrams) }
    private var tone: Color { RiskLevel.from(pct: fraction).tone }
    private var percentText: String { DPPercent.limitText(fraction) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Side by side; at accessibility sizes the value goes under the title and wraps.
            // Outside the gauge: the gauge style limits its label to one line, which truncated
            // the value at AX5. A Dynamic Type branch, not `ViewThatFits`, and no line limit: the
            // audit flagged both (`dynamicType`, `textClipped`; plan 0046 Task 7).
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                        valueText
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    LabeledContent {
                        valueText
                    } label: {
                        Text(title)
                    }
                }
            }
            .font(.subheadline)
            // The visible title above names the gauge; the row's accessibility element carries
            // label and value (children ignored), so the gauge needs no label of its own.
            Gauge(value: min(fraction, 1)) {
                EmptyView()
            }
            .gaugeStyle(.linearCapacity)
            .tint(tone)

            if Self.isOverLimit(consumed: consumedGrams, limit: limitGrams) {
                Text(String(
                    format: String(localized: "dashboard.overview.overLimit"),
                    format(consumedGrams - limitGrams) + " " + unitLabel
                ))
                .font(.footnote)
                .foregroundStyle(tone)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: accessibilityTitle ?? title))
        .accessibilityValue(Text(verbatim: accessibilityValueText))
        .overlay {
            if let motionProbeSite {
                DPMotionProbe(site: motionProbeSite, reduceMotion: reduceMotion)
            }
        }
    }

    private var valueText: some View {
        Text(verbatim: "\(format(consumedGrams)) / \(format(limitGrams)) \(unitLabel) · \(percentText)")
            .contentTransition(.numericText(countsDown: countsDown))
            .monospacedDigit()
            .foregroundStyle(Color.dpSecondaryText)
    }

    private var accessibilityValueText: String {
        Self.spokenValue(consumed: format(consumedGrams), limit: format(limitGrams),
                         unitLabel: unitLabel, fraction: fraction)
    }
}

#Preview("Rows") {
    GroupBox {
        VStack(spacing: 14) {
            LimitGaugeRow(title: "Today", consumedGrams: 17, limitGrams: 20,
                          format: { String(format: "%.1f", $0 / 10) }, unitLabel: "std")
            LimitGaugeRow(title: "7 Days", consumedGrams: 140, limitGrams: 100,
                          format: { String(format: "%.1f", $0 / 10) }, unitLabel: "std")
            LimitGaugeRow(title: "No limit", consumedGrams: 20, limitGrams: 0,
                          format: { String(format: "%.1f", $0 / 10) }, unitLabel: "std")
        }
    } label: {
        CardTitle("Guideline Limits")
    }
    .groupBoxStyle(BrandCardStyle())
    .padding()
    .brandBackground()
}

#Preview("Rows · Dark") {
    GroupBox {
        LimitGaugeRow(title: "7 Days", consumedGrams: 140, limitGrams: 100,
                      format: { String(format: "%.1f", $0 / 10) }, unitLabel: "std")
    }
    .groupBoxStyle(BrandCardStyle())
    .padding()
    .brandBackground()
    .preferredColorScheme(.dark)
}

#Preview("Rows · AX5") {
    GroupBox {
        LimitGaugeRow(title: "30 Days", consumedGrams: 300, limitGrams: 430,
                      format: { String(format: "%.1f", $0 / 10) }, unitLabel: "std")
    }
    .groupBoxStyle(BrandCardStyle())
    .padding()
    .dynamicTypeSize(.accessibility5)
}
