import SwiftUI
import SwiftData

/// Insights (plan 0046): card screen on the Frost tint. Period switch + navigator, hero chart,
/// Health Impact grid, weekday averages, guideline comparison (without a profile the profile prompt,
/// 15 D-16). "Today" (jump to the current
/// period) is a toolbar button, as in Calendar. No events at all → one empty state.
struct InsightsView: View {
    @State private var vm = InsightsViewModel()
    @State private var countsDown = false
    @State private var lastPeriodChange: Date?
    @Environment(\.dateSource) private var dateSource
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \ConsumptionEvent.consumptionDate, order: .reverse)
    private var allEvents: [ConsumptionEvent]
    @Query private var profiles: [UserProfile]

    var body: some View {
        Group {
            if allEvents.isEmpty {
                NoDrinksYetView(title: String(localized: "insights.empty.title"),
                                message: String(localized: "insights.empty.description"),
                                systemImage: "chart.bar")
            } else {
                content
            }
        }
        .brandBackground()
        .brandNavigationTitle("tab.insights")
        .toolbar {
            if !vm.isAllTime, !vm.isCurrentPeriod {
                TodayToolbarItem(title: String(localized: "insights.nav.today"),
                                 identifier: "insights.nav.todayButton") {
                    step(-vm.activeOffset)
                }
            }
            AddDrinkToolbarItem()
        }
        .onChange(of: allEvents, initial: true) {
            // A new drink is later than the old `now`, where All Time would end.
            vm.calendar = dateSource.calendar()
            vm.now = dateSource.now()
            vm.events = allEvents
        }
        .onChange(of: profiles, initial: true) { old, new in
            // As on Today: only a profile that appears or goes away animates.
            if old.isEmpty == new.isEmpty {
                vm.profile = new.first
            } else {
                withMotion(reduceMotion: reduceMotion) { vm.profile = new.first }
            }
        }
        .onCurrentDateChange { now, calendar in
            vm.calendar = calendar
            vm.now = now
        }
        .dp_logViewLoad("Insights")
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 16) {
                InsightsPeriodPicker(period: periodBinding)
                if !vm.isAllTime {
                    InsightsPeriodNavigator(vm: vm, step: step)
                }
                InsightsHeroCard(vm: vm)
                if vm.yourDrinks.showsCard { YourDrinksCard(vm: vm) }
                HealthMetricsCard(vm: vm)
                WeekdayBarChart(bars: vm.weekdayAverages,
                                unitDivisor: vm.displayUnitDivisor,
                                formattedValue: vm.formattedValue,
                                valueAxisTitle: vm.chartValueAxisTitle)
                // From the query, as on Today: `vm.profile` is filled later, in `onChange`.
                if profiles.isEmpty {
                    ProfilePromptCard()
                } else {
                    GuidelineComparisonCard(vm: vm)
                }
            }
            .padding()
            .environment(\.numbersCountDown, countsDown)
        }
        // HIG Charts: "Help people notice important changes in a chart … highlight the changes
        // in other ways, too" — the morph is visual only, so VoiceOver hears the new period and
        // total (D0046-14). Posting while VoiceOver is off does nothing.
        .onChange(of: PeriodKey(period: vm.period, offset: vm.activeOffset)) {
            AccessibilityNotification.Announcement(vm.periodAnnouncement).post()
        }
    }

    /// A Week / Month / Year / All Time switch is applied without animation: the charts change
    /// their number of points, so a Swift Charts morph has nothing meaningful to show and is the
    /// most expensive one (it visibly delayed Month). The segmented picker animates its own thumb.
    private var periodBinding: Binding<InsightsPeriod> {
        Binding(get: { vm.period }, set: { newValue in
            countsDown = false
            vm.period = newValue
        })
    }

    /// Prev / next / Today: animated unless it follows the previous change quickly
    /// (`InsightsPeriodChangeMotion`).
    private func animatePeriodChange(_ change: () -> Void) {
        let now = Date.now
        let animation = InsightsPeriodChangeMotion.animation(
            now: now, last: lastPeriodChange, reduceMotion: reduceMotion)
        lastPeriodChange = now
        if let animation {
            withAnimation(animation, change)
        } else {
            change()
        }
    }

    /// Moves `delta` periods; digits roll down when going back in time, up when going forward.
    private func step(_ delta: Int) {
        guard delta != 0 else { return }
        countsDown = delta < 0
        animatePeriodChange {
            if delta == 1 {
                vm.navigateNext()
            } else if delta == -1 {
                vm.navigatePrev()
            } else {
                vm.jumpToNow()
            }
        }
    }
}

private struct PeriodKey: Equatable {
    let period: InsightsPeriod
    let offset: Int
}
