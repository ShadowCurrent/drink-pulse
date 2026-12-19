import SwiftUI

/// The pushed Your Drinks screen (plan 0053). It follows the period chosen at the top of Insights.
/// Parts that the period hides are missing from the report.
struct YourDrinksView: View {
    let vm: InsightsViewModel

    var body: some View {
        let report = vm.yourDrinks
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                heading(report)
                if report.hasDrinks {
                    WhatYouDrinkSection(vm: vm, report: report)
                    if let habits = report.habits {
                        HowYouDrinkSection(vm: vm, habits: habits, weekend: report.weekend)
                    }
                }
                HowItsGoingSection(vm: vm, report: report)
                if report.hasDrinks {
                    FunFactsSection(vm: vm, report: report)
                }
            }
            .padding()
        }
        .brandBackground()
        // Inline, as on every pushed screen: the large rounded title jumped during the push.
        .navigationTitle("insights.yourDrinks.title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func heading(_ report: YourDrinksReport) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(vm.friendlyLabel)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
            StatCaption(vm.rangeLabel)
            Text(vm.yourDrinksHeading(report)).font(.headline).padding(.top, 6)
        }
        .padding(.leading, 4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("yourDrinks.heading")
    }
}

@MainActor
private func previewScreen(_ period: InsightsPeriod) -> some View {
    let vm = InsightsViewModel.preview
    vm.period = period
    return NavigationStack { YourDrinksView(vm: vm) }
}

#Preview("Week") { previewScreen(.week) }
#Preview("Month") { previewScreen(.month) }
#Preview("Year · Dark") { previewScreen(.year).preferredColorScheme(.dark) }
#Preview("All Time") { previewScreen(.allTime) }
#Preview("Only alcohol-free drinks") {
    NavigationStack { YourDrinksView(vm: .alcoholFreePreview(withOtherDrinks: false)) }
}
#Preview("Year · AX5") { previewScreen(.year).dynamicTypeSize(.accessibility5) }
