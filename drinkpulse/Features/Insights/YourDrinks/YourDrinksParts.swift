import SwiftUI

// The building blocks of the Your Drinks screen.

/// One of the four groups: a heading on the page, then its cards.
struct StatSection<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 4)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatCard<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        GroupBox {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, 8)
        } label: {
            CardTitle(title)
        }
    }
}

/// Secondary line under a figure or a headline.
struct StatCaption: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Color.dpSecondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A large rounded figure with a smaller unit.
struct StatFigure: View {
    let value: String
    var unit = ""

    var body: some View {
        let figure = Text(value).font(.system(.largeTitle, design: .rounded, weight: .bold))
        // A unit of several words ("Fri – Sun") that does not fit moves to the next line as a whole:
        // a word joiner and a non-breaking space, also after the dash.
        let small = Text(unit.replacing(" ", with: "\u{2060}\u{00A0}")).font(.system(.headline, design: .rounded))
        Text("\(figure) \(small)")
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// One horizontal bar split into parts, 2 pt apart. Decorative: the figures are next to it.
struct ShareBar: View {
    let parts: [(value: Double, color: Color)]
    var height: CGFloat = 24

    var body: some View {
        GeometryReader { proxy in
            let total = max(parts.reduce(0) { $0 + $1.value }, .ulpOfOne)
            let width = proxy.size.width - CGFloat(max(parts.count - 1, 0)) * 2
            HStack(spacing: 2) {
                ForEach(parts.indices, id: \.self) { index in
                    Rectangle()
                        .fill(parts[index].color)
                        .frame(width: max(width * parts[index].value / total, 0))
                }
            }
        }
        .frame(height: height)
        .clipShape(.rect(cornerRadius: height / 3))
        .accessibilityHidden(true)
    }
}

#Preview {
    StatSection(title: "insights.yourDrinks.section.facts") {
        StatCard(title: "insights.yourDrinks.day.title") {
            StatFigure(value: "1.8", unit: "drinks")
            StatCaption("about 30.7 g, on days with alcohol")
            ShareBar(parts: [(64, Brand.accent), (36, .gray)])
        }
    }
    .padding()
    .brandBackground()
}
