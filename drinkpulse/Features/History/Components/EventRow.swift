import SwiftUI

struct EventRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ScaledMetric(relativeTo: .title2) private var iconWidth: Double = 36

    let event: ConsumptionEvent
    let unitContext: RowUnitContext
    /// The active search; its match in the name is drawn in bold.
    let searchQuery: String

    private let strings: EventRowStrings

    init(event: ConsumptionEvent, unitContext: RowUnitContext, searchQuery: String = "") {
        self.event = event
        self.unitContext = unitContext
        self.searchQuery = searchQuery
        self.strings = EventRowStrings(event: event, unitContext: unitContext)
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    var body: some View {
        layout {
            // A decorative image, not a Text: the audit's text checks cannot pass for a multicolour
            // emoji glyph (plan 11-21, group A11Y-AUDIT-G09; same technique as plan 11-18).
            DecorativeEmoji(emoji: event.icon, baseSize: 22, relativeTo: .title2)
                .frame(width: iconWidth)

            VStack(alignment: .leading, spacing: 2) {
                // A long name wraps; the capsule keeps its size. At AX sizes it goes under the name.
                HStack(spacing: 4) {
                    Text(AttributedString(strings.name, emphasizing: searchQuery))
                        .font(.body)
                    if let marker = strings.marker, !dynamicTypeSize.isAccessibilitySize {
                        LowAlcoholMarker(choice: marker).padding(.leading, 2)
                    }
                    if event.notes?.isEmpty == false {
                        Image(systemName: "note.text")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
                if let marker = strings.marker, dynamicTypeSize.isAccessibilitySize {
                    LowAlcoholMarker(choice: marker)
                }
                Text(strings.subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.dpSecondaryText)
            }

            if !dynamicTypeSize.isAccessibilitySize {
                Spacer()
            }

            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing,
                   spacing: 2) {
                Text(strings.amount)
                    .monospacedDigit()
                    .font(.body.weight(.medium))
                // Not `.caption2`: the audit reports `dynamicType` on it (13-13, V3).
                Text(strings.unitLabel)
                    .font(.caption)
                    .foregroundStyle(Color.dpSecondaryText)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(strings.accessibilityLabel)
    }
}

#Preview {
    List {
        EventRow(event: .previewBeer,
                 unitContext: RowUnitContext(alcoholUnit: .standardDrinks,
                                             guideline: .who,
                                             unitSystem: .metric))
        EventRow(event: .previewWine,
                 unitContext: RowUnitContext(alcoholUnit: .grams,
                                             guideline: .uk,
                                             unitSystem: .imperial))
        EventRow(event: .previewSpirits, unitContext: RowUnitContext(nil))
    }
}

private struct LowAlcoholRowsPreview: View {
    private let rows: [(String, Double)] = [
        ("Lager Zero", 0), ("Light Beer", 0.005), ("Kombucha", 0.003),
        ("A Very Long Name of an Alcohol-Free Beer", 0), ("Lager", 0.05),
    ]

    var body: some View {
        List(rows, id: \.0) { name, abv in
            EventRow(event: ConsumptionEvent(volumeMl: 500, abv: abv, category: .beer, icon: "🍺", customName: name),
                     unitContext: RowUnitContext(alcoholUnit: .standardDrinks, guideline: .who, unitSystem: .metric))
                .brandRowBackground()
        }
        .brandListBackground()
    }
}

#Preview("Low alcohol") { LowAlcoholRowsPreview() }
#Preview("Low alcohol · Dark") { LowAlcoholRowsPreview().preferredColorScheme(.dark) }
#Preview("Low alcohol · AX5") { LowAlcoholRowsPreview().dynamicTypeSize(.accessibility5) }
