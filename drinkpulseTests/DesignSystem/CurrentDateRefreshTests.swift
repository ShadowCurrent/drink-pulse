import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// Screens that keep the current date read it again when the day changes while the app is open.
@MainActor
@Suite(.serialized) struct CurrentDateRefreshTests {
    @MainActor private final class Clock {
        var now = Date(timeIntervalSince1970: 1_000_000)
        private(set) var reads = 0
        private(set) var received: [Date] = []

        var source: DateSource {
            DateSource {
                self.reads += 1
                return self.now
            }
        }

        func receive(_ date: Date) { received.append(date) }
    }

    private struct Probe: View {
        let clock: Clock
        var body: some View {
            Text(verbatim: "Probe")
                .onCurrentDateChange { clock.receive($0) }
                .environment(\.dateSource, clock.source)
        }
    }

    private func show(_ controller: UIViewController) async throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        try await Task.sleep(for: .seconds(1))
        return window
    }

    private func postDayChange() async throws {
        NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)
        try await Task.sleep(for: .milliseconds(300))
    }

    @Test func dayChange_givesTheNewDate() async throws {
        let clock = Clock()
        let window = try await show(UIHostingController(rootView: Probe(clock: clock)))
        defer { window.isHidden = true }
        clock.now += 86_400
        try await postDayChange()
        #expect(clock.received.last == clock.now)
    }

    /// The system does not promise the main thread for this notification.
    @Test func dayChange_postedOffTheMainThread_givesTheNewDate() async throws {
        let clock = Clock()
        let window = try await show(UIHostingController(rootView: Probe(clock: clock)))
        defer { window.isHidden = true }
        clock.now += 86_400
        await Task.detached {
            NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)
        }.value
        try await Task.sleep(for: .milliseconds(300))
        #expect(clock.received.last == clock.now)
    }

    @Test func dayChange_whileAnotherTabIsShown_givesTheNewDate() async throws {
        let clock = Clock()
        let tabs = UITabBarController()
        tabs.viewControllers = [UIHostingController(rootView: Probe(clock: clock)), UIViewController()]
        let window = try await show(tabs)
        defer { window.isHidden = true }
        tabs.selectedIndex = 1
        try await Task.sleep(for: .milliseconds(500))
        clock.now += 86_400
        try await postDayChange()
        tabs.selectedIndex = 0
        try await Task.sleep(for: .milliseconds(500))
        #expect(clock.received.last == clock.now)
    }

    // MARK: - Screens

    private enum Screen: CaseIterable { case today, insights, historyCalendar }

    @ViewBuilder private func view(_ screen: Screen) -> some View {
        switch screen {
        case .today: DashboardView()
        case .insights: InsightsView()
        case .historyCalendar: HistoryView(state: HistoryHeaderState(segment: .calendar))
        }
    }

    private func host(_ screen: Screen, clock: Clock) throws -> UIViewController {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.insert(
            ConsumptionEvent(consumptionDate: .now.addingTimeInterval(-40 * 86_400), volumeMl: 500, abv: 0.05,
                             category: .beer, icon: "🍺"))
        try container.mainContext.save()
        return UIHostingController(rootView: NavigationStack { view(screen) }
            .environment(\.dateSource, clock.source)
            .modelContainer(container))
    }

    @Test(arguments: Screen.allCases)
    private func screen_readsTheDateAgain_whenTheDayChanges(_ screen: Screen) async throws {
        let clock = Clock()
        clock.now = .now
        let window = try await show(host(screen, clock: clock))
        defer { window.isHidden = true }
        let before = clock.reads
        try await postDayChange()
        #expect(clock.reads > before)
    }

    /// The system may report the new day late; the title of a chosen day must be right before that.
    @Test func historyCalendar_readsTheDateAgain_whenADayIsSelected() async throws {
        let clock = Clock()
        clock.now = .now
        let window = try await show(host(.historyCalendar, clock: clock))
        defer { window.isHidden = true }
        let calendar = try #require(firstCalendar(in: window))
        let selection = try #require(calendar.selectionBehavior as? UICalendarSelectionSingleDate)
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: .now))
        let before = clock.reads
        selection.delegate?.dateSelection(selection, didSelectDate: DecoratedCalendar.components(yesterday))
        try await Task.sleep(for: .milliseconds(300))
        #expect(clock.reads > before)
    }

    private func firstCalendar(in view: UIView) -> UICalendarView? {
        if let calendar = view as? UICalendarView { return calendar }
        return view.subviews.lazy.compactMap { self.firstCalendar(in: $0) }.first
    }
}
