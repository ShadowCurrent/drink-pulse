import SwiftUI

/// Most logged drinks, split by type, and drink types by month.
struct WhatYouDrinkSection: View {
    let vm: InsightsViewModel
    let report: YourDrinksReport
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        StatSection(title: "insights.yourDrinks.section.what") {
            StatCard(title: "insights.yourDrinks.top.title") {
                VStack(spacing: 14) {
                    ForEach(report.top, id: \.self) { row($0) }
                }
            }
            StatCard(title: "insights.yourDrinks.type.title") {
                VStack(alignment: .leading, spacing: 12) {
                    ShareBar(parts: report.split.parts.map { (Double($0.count), $0.type.color(scheme)) })
                    legend
                    if let byMonth = report.byMonth {
                        Divider().padding(.vertical, 8)
                        TypesByMonthChart(vm: vm, byMonth: byMonth)
                    }
                }
            }
        }
    }

    private func row(_ drink: RankedDrink) -> some View {
        HStack(spacing: 12) {
            DecorativeEmoji(emoji: drink.icon, baseSize: 28, relativeTo: .title)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    DPAdaptiveStack(verticalAlignment: .firstTextBaseline) {
                        Text(vm.drinkName(drink))
                        Text(vm.drinkStrength(drink))
                            .font(.footnote)
                            .foregroundStyle(Color.dpSecondaryText)
                    }
                    Spacer()
                    Text(vm.countText(drink))
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                }
                GeometryReader { proxy in
                    Capsule()
                        .fill(drink.type.color(scheme))
                        .frame(width: proxy.size.width * Double(drink.count) / Double(report.top.first?.count ?? 1))
                }
                .frame(height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(vm.spokenName(drink, among: report.top)), \(vm.drinkStrength(drink))" as String)
        .accessibilityValue(vm.loggedText(drink))
    }

    private var legend: some View {
        DPAdaptiveStack(spacing: 12) {
            ForEach(report.split.parts, id: \.type) { part in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Circle().fill(part.type.color(scheme)).frame(width: 9, height: 9)
                        Text(part.type.shortTitle)
                            .font(.footnote)
                            .foregroundStyle(Color.dpSecondaryText)
                    }
                    Text(vm.sharePercentText(part))
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

#Preview {
    let vm = InsightsViewModel.preview
    vm.period = .year
    return ScrollView { WhatYouDrinkSection(vm: vm, report: vm.yourDrinks).padding() }.brandBackground()
}
