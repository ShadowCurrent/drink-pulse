import Charts
import SwiftUI

/// Where the difference came from, alcohol-free time and drinks, lightest and heaviest month.
struct HowItsGoingSection: View {
    let vm: InsightsViewModel
    let report: YourDrinksReport

    var body: some View {
        StatSection(title: "insights.yourDrinks.section.going") {
            if let change = report.change { whatChanged(change) }
            if let time = report.alcoholFree { alcoholFree(time) }
            if let drinks = report.alcoholFreeDrinks { AlcoholFreeDrinksCard(vm: vm, drinks: drinks) }
            if let extremes = report.extremes { lightestAndHeaviest(extremes) }
        }
    }

    private func whatChanged(_ change: ConsumptionChange) -> some View {
        let figure = vm.changeFigure(change)
        return StatCard(title: "insights.yourDrinks.change.title") {
            VStack(alignment: .leading, spacing: 4) {
                // Without a previous period there is no figure, only the sentence.
                if !figure.value.isEmpty { StatFigure(value: figure.value, unit: figure.unit) }
                StatCaption(figure.caption)
                if change.kind != .noPrevious {
                    ChangeByTypeChart(vm: vm, changes: change.byType).padding(.top, 8)
                }
            }
        }
    }

    private func alcoholFree(_ time: AlcoholFreeTime) -> some View {
        let figure = vm.alcoholFreeFigure(time)
        let moons = vm.alcoholFreeMoons(time)
        return StatCard(title: "insights.yourDrinks.free.title") {
            VStack(alignment: .leading, spacing: 8) {
                StatFigure(value: figure.value, unit: figure.unit)
                // Decorative, so it stays small: up to 31 days, or one moon per month for years.
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 26), spacing: 8, alignment: .leading)],
                          alignment: .leading, spacing: 8) {
                    ForEach(0..<(moons.filled + moons.outlined), id: \.self) { index in
                        let isFilled = index < moons.filled
                        Image(systemName: isFilled ? "moon.fill" : "moon")
                            .foregroundStyle(isFilled ? MetricColor.alcoholFree : Color.dpSecondaryText.opacity(0.5))
                    }
                }
                .font(.title3)
                .dynamicTypeSize(...DynamicTypeSize.large)
                .accessibilityHidden(true)
                StatCaption(figure.caption)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func lightestAndHeaviest(_ extremes: MonthExtremes) -> some View {
        StatCard(title: "insights.yourDrinks.extremes.title") {
            VStack(alignment: .leading, spacing: 14) {
                monthRow("insights.yourDrinks.extremes.lightest", extremes.lightest, in: extremes)
                Divider()
                monthRow("insights.yourDrinks.extremes.heaviest", extremes.heaviest, in: extremes)
            }
        }
    }

    /// One month with its own small chart, where only that month is highlighted.
    private func monthRow(_ title: LocalizedStringKey, _ month: MonthExtremes.Month,
                          in extremes: MonthExtremes) -> some View {
        DPAdaptiveStack(verticalAlignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline).foregroundStyle(Color.dpSecondaryText)
                Text(vm.monthName(month)).font(.system(.title, design: .rounded, weight: .bold))
                StatCaption(vm.monthDetail(month))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Chart(extremes.months, id: \.start) { item in
                BarMark(x: .value(String(localized: "insights.yourDrinks.axis.month"), item.start, unit: .month),
                        y: .value(String(localized: "insights.yourDrinks.axis.drinks"), item.grams),
                        width: .ratio(0.6))
                .foregroundStyle(item == month ? Brand.accent : Color.dpSecondaryText.opacity(0.3))
                .cornerRadius(3)
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 60)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let vm = InsightsViewModel.preview
    vm.period = .year
    return ScrollView { HowItsGoingSection(vm: vm, report: vm.yourDrinks).padding() }.brandBackground()
}
