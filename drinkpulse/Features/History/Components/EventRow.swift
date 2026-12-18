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
                HStack(spacing: 4) {
                    Text(AttributedString(strings.name, emphasizing: searchQuery))
                        .font(.body)
                    if event.notes?.isEmpty == false {
                        Image(systemName: "note.text")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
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
