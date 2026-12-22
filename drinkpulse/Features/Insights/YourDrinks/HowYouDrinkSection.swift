import SwiftUI

/// Typical day with alcohol, typical break, one or several, weekend share.
struct HowYouDrinkSection: View {
    let vm: InsightsViewModel
    let habits: DrinkingHabits
    let weekend: WeekendShare?

    var body: some View {
        StatSection(title: "insights.yourDrinks.section.how") {
            if let typicalBreak = habits.typicalBreak {
                TilePair { typicalDay } second: { breakTile(typicalBreak) }
            } else {
                typicalDay
            }
            StatCard(title: "insights.yourDrinks.several.title") {
                VStack(alignment: .leading, spacing: 12) {
                    StatCaption(vm.oneOrSeveralCaption(habits))
                    DrinksPerDayChart(buckets: habits.buckets)
                }
            }
            if let weekend { weekendCard(weekend) }
        }
    }

    private var typicalDay: some View {
        tile("insights.yourDrinks.day.title", vm.typicalDayFigure(habits)) {
            HStack(spacing: 6) {
                // At most four glasses fit in the tile; the figure says the rest.
                ForEach(0..<min(Int(saturating: habits.drinksPerDay.rounded(.up)), 4), id: \.self) { index in
                    GlassView(level: 0.88 * min(habits.drinksPerDay - Double(index), 1)).frame(width: 26, height: 34)
                }
            }
        }
    }

    private func breakTile(_ typicalBreak: DrinkingHabits.TypicalBreak) -> some View {
        tile("insights.yourDrinks.break.title", vm.typicalBreakFigure(typicalBreak)) {
            HStack(spacing: 4) {
                dot(filled: true)
                // Seven at most: the figure says how many there are.
                ForEach(0..<min(typicalBreak.days, 7), id: \.self) { _ in dot(filled: false) }
                dot(filled: true)
            }
        }
    }

    private func dot(filled: Bool) -> some View {
        Circle()
            .fill(filled ? Brand.accent : .clear)
            .strokeBorder(filled ? Brand.accent : Color.dpSecondaryText,
                          style: StrokeStyle(lineWidth: 1.5, dash: filled ? [] : [3, 3]))
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 22)
    }

    private func tile(_ title: LocalizedStringKey, _ figure: YourDrinksFigure,
                      @ViewBuilder picture: () -> some View) -> some View {
        StatCard(title: title) {
            VStack(alignment: .leading, spacing: 4) {
                picture().frame(height: 44).accessibilityHidden(true)
                StatFigure(value: figure.value, unit: figure.unit)
                StatCaption(figure.caption)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func weekendCard(_ share: WeekendShare) -> some View {
        let figure = vm.weekendFigure(share)
        return StatCard(title: "insights.yourDrinks.weekend.title") {
            VStack(alignment: .leading, spacing: 6) {
                DPAdaptiveStack(verticalAlignment: .firstTextBaseline) {
                    StatFigure(value: figure.value, unit: figure.unit)
                    Spacer(minLength: 0)
                    Text(vm.weekdaysText(share))
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(Color.dpSecondaryText)
                }
                ShareBar(parts: [(share.share, Brand.accent), (1 - share.share, Brand.accent.opacity(0.25))])
                    .overlay {
                        GeometryReader { proxy in
                            Rectangle()
                                .fill(.primary)
                                .frame(width: 2, height: proxy.size.height + 10)
                                .offset(x: proxy.size.width * share.reference - 1, y: -5)
                        }
                    }
                    .padding(.vertical, 5)
                StatCaption(figure.caption)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let vm = InsightsViewModel.preview
    vm.period = .year
    let report = vm.yourDrinks
    return ScrollView {
        if let habits = report.habits {
            HowYouDrinkSection(vm: vm, habits: habits, weekend: report.weekend).padding()
        }
    }
    .brandBackground()
}
