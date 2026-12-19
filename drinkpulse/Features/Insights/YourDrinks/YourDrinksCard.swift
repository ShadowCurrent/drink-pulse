import SwiftUI

/// The entry card in Insights: the three most logged drinks of the period, then its alcohol-free
/// drinks in one sentence. The whole card opens `YourDrinksView`.
struct YourDrinksCard: View {
    let vm: InsightsViewModel

    var body: some View {
        let report = vm.yourDrinks
        NavigationLink {
            YourDrinksView(vm: vm)
        } label: {
            GroupBox {
                VStack(spacing: 12) {
                    let rows = Array(report.top.prefix(3))
                    ForEach(rows, id: \.self) { row($0, among: rows) }
                    if let drinks = report.alcoholFreeDrinks {
                        if report.hasDrinks { Divider() }
                        Text(vm.alcoholFreeDrinksTotals(drinks))
                            .foregroundStyle(report.hasDrinks ? Color.dpSecondaryText : .primary)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.top, 4)
            } label: {
                HStack {
                    CardTitle("insights.yourDrinks.title")
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.dpSecondaryText)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("insights.yourDrinks")
    }

    private func row(_ drink: RankedDrink, among rows: [RankedDrink]) -> some View {
        HStack(spacing: 12) {
            DecorativeEmoji(emoji: drink.icon, baseSize: 22, relativeTo: .title2)
            Text(vm.cardName(drink, among: rows))
                .multilineTextAlignment(.leading)
            Spacer()
            Text(vm.countText(drink))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(Color.dpSecondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(vm.cardName(drink, among: rows, spoken: true)), \(vm.loggedText(drink))"))
    }
}

#Preview("With alcohol-free drinks") {
    NavigationStack {
        ScrollView { YourDrinksCard(vm: .alcoholFreePreview(withOtherDrinks: true)).padding() }.brandBackground()
    }
}

#Preview("Only alcohol-free drinks") {
    NavigationStack {
        ScrollView { YourDrinksCard(vm: .alcoholFreePreview(withOtherDrinks: false)).padding() }.brandBackground()
    }
}

#Preview {
    NavigationStack {
        ScrollView { YourDrinksCard(vm: .preview).padding() }.brandBackground()
    }
}
