import SwiftUI

/// The 0 % drinks of the period, under Alcohol-Free Time (plan 0054).
struct AlcoholFreeDrinksCard: View {
    let vm: InsightsViewModel
    let drinks: AlcoholFreeDrinks

    var body: some View {
        let figure = vm.alcoholFreeDrinksFigure(drinks)
        StatCard(title: "insights.yourDrinks.alcoholFreeDrinks.title") {
            VStack(alignment: .leading, spacing: 4) {
                StatFigure(value: figure.value, unit: figure.unit)
                StatCaption(figure.caption)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

extension InsightsViewModel {
    /// 3 alcohol-free drinks on 2 days, next to the usual preview drinks or alone.
    static func alcoholFreePreview(withOtherDrinks: Bool) -> InsightsViewModel {
        let vm = InsightsViewModel.preview
        let calendar = Calendar.current
        let zeros = [(1, 2), (2, 1)].compactMap { daysAgo, quantity in
            calendar.date(byAdding: .day, value: -daysAgo, to: .now).map {
                ConsumptionEvent(consumptionDate: $0, volumeMl: 500, abv: 0, quantity: quantity, category: .beer,
                                 icon: "🍺", customName: "Lager Zero")
            }
        }
        vm.events = (withOtherDrinks ? vm.events : []) + zeros
        vm.period = .allTime
        return vm
    }
}

#Preview {
    let vm = InsightsViewModel.alcoholFreePreview(withOtherDrinks: false)
    return ScrollView {
        if let drinks = vm.yourDrinks.alcoholFreeDrinks { AlcoholFreeDrinksCard(vm: vm, drinks: drinks).padding() }
    }
    .brandBackground()
}
