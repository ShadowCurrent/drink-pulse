import SwiftUI
import SwiftData

/// Today (plan 0046): card screen on the Frost tint built from system components. The type
/// keeps its internal name; only the user-facing name is "Today" (D0046-1).
struct DashboardView: View {
    @State private var vm = DashboardViewModel()
    @Environment(\.dateSource) private var dateSource
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \ConsumptionEvent.consumptionDate, order: .reverse)
    private var allEvents: [ConsumptionEvent]
    @Query private var profiles: [UserProfile]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // First-run entrance orders (plan 0048, D0048-12); no effect after the first run.
                RecoveredDataCard()
                    .firstRunReveal(0)
                TodayHeroCard(vm: vm)
                    .firstRunReveal(0)
                TilePair {
                    MetricTile(title: String(localized: "dashboard.chip.calories"),
                               systemImage: "flame.fill", tint: MetricColor.calories,
                               value: "\(vm.todayCaloriesKcal) kcal",
                               identifier: "today.tile.calories")
                } second: {
                    MetricTile(title: String(localized: "dashboard.chip.drinks"),
                               systemImage: "wineglass.fill", tint: MetricColor.drinks,
                               value: "\(vm.todayDrinkCount)",
                               identifier: "today.tile.drinks")
                }
                .firstRunReveal(1)
                // From the query, not `vm.profile`: the view model is filled in `onChange`, so the
                // prompt could flash at launch for a user with a profile.
                Group {
                    if profiles.isEmpty {
                        ProfilePromptCard()
                    } else {
                        GuidelineLimitsCard(vm: vm)
                    }
                }
                .firstRunReveal(2)
                ThisWeekCard(vm: vm)
                    .firstRunReveal(3)
                streakTiles
                    .firstRunReveal(4)
                if vm.riskLevel == .exceeded, let weeklyPct = vm.weeklyPct,
                   let guidelineName = vm.guidelineDisplayName {
                    GuidelineAlertCard(weeklyPct: weeklyPct, guidelineName: guidelineName)
                        .firstRunReveal(5)
                }
            }
            .padding()
        }
        .brandBackground()
        // Outside of the card: the pushed screen stays when handling the copy removes the card.
        .navigationDestination(for: RecoveredDataRoute.self) { $0.destination }
        .brandNavigationTitle("tab.home", subtitle: vm.subtitle)
        .toolbar { AddDrinkToolbarItem() }
        .onChange(of: allEvents, initial: true) {
            vm.calendar = dateSource.calendar()
            vm.now = dateSource.now()
            vm.events = allEvents
        }
        .onChange(of: profiles, initial: true) { old, new in
            // A profile that appears or goes away changes the cards. At launch old and new are equal,
            // so the first fill has no animation.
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
        .dp_logViewLoad("Dashboard")
    }

    private var streakTiles: some View {
        let streak = vm.currentStreakDays
        return TilePair {
            MetricTile(title: String(localized: "dashboard.streak.current"),
                       systemImage: "trophy.fill", tint: MetricColor.streak,
                       value: "^[\(streak) day](inflect: true)",
                       detail: streak == 0
                           ? String(localized: "dashboard.streak.zeroState") : nil,
                       celebrates: streak > 0,
                       identifier: "today.tile.streak")
        } second: {
            MetricTile(title: String(localized: "dashboard.streak.soberThisMonth"),
                       systemImage: "moon.fill", tint: MetricColor.alcoholFree,
                       value: "^[\(vm.soberDaysThisMonth) day](inflect: true)",
                       identifier: "today.tile.soberThisMonth")
        }
    }
}
