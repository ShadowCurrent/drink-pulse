import SwiftUI

/// The entry card in Insights: the three most logged drinks of the period. The whole card opens
/// `YourDrinksView`.
struct YourDrinksCard: View {
    let vm: InsightsViewModel

    var body: some View {
        NavigationLink {
            YourDrinksView(vm: vm)
        } label: {
            GroupBox {
                VStack(spacing: 12) {
                    ForEach(vm.yourDrinks.top.prefix(3), id: \.self) { row($0) }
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

    private func row(_ drink: RankedDrink) -> some View {
        HStack(spacing: 12) {
            DecorativeEmoji(emoji: drink.icon, baseSize: 22, relativeTo: .title2)
            Text(vm.drinkName(drink))
                .multilineTextAlignment(.leading)
            Spacer()
            Text(vm.countText(drink))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(Color.dpSecondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(vm.drinkName(drink)), \(vm.loggedText(drink))"))
    }
}

#Preview {
    NavigationStack {
        ScrollView { YourDrinksCard(vm: .preview).padding() }.brandBackground()
    }
}
