import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// UIKit raises an exception for a visible or selected day outside of the range, whose end is exclusive.
@MainActor
struct DecoratedCalendarRangeTests {
    private func day(_ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: month, day: day))!
    }

    private func calendar(from start: Date, to end: Date) -> DecoratedCalendar {
        DecoratedCalendar(selection: .constant(start), visibleMonth: .constant(start), marks: [:],
                          availableRange: DateInterval(start: start, end: end))
    }

    private func canSelect(_ date: Date, in calendar: DecoratedCalendar) -> Bool {
        let coordinator = calendar.makeCoordinator()
        return coordinator.dateSelection(UICalendarSelectionSingleDate(delegate: coordinator),
                                         canSelectDate: DecoratedCalendar.components(date))
    }

    /// The range lies far ahead or far back, so a rule by the clock fails in one of the two.
    @Test(arguments: [2020, 2090])
    func theDayBeforeTheEnd_canBeSelected_theEndCannot(year: Int) throws {
        let days = try (22...24).map {
            try #require(Calendar.current.date(from: DateComponents(year: year, month: 12, day: $0)))
        }
        let shown = calendar(from: days[0], to: days[2])
        #expect(canSelect(days[1], in: shown))
        #expect(!canSelect(days[2], in: shown))
    }

    @Test func aDateAtTheEnd_isClampedIntoTheRange() {
        let shown = calendar(from: day(12, 1), to: day(12, 24))
        #expect(shown.clamped(day(12, 24)) == day(12, 23))
        #expect(shown.clamped(day(12, 30)) == day(12, 23))
        #expect(shown.clamped(day(12, 23)) == day(12, 23))
        #expect(shown.clamped(day(11, 30)) == day(12, 1))
    }

    /// On the last day of a month the exclusive end already lies in the next month.
    @Test func onTheLastDayOfAMonth_theClampStaysInThatMonth() {
        let shown = calendar(from: day(10, 1), to: day(12, 1))
        #expect(shown.clamped(day(12, 1)) == day(11, 30))
        #expect(shown.clamped(day(12, 15)) == day(11, 30))
    }

    // MARK: - The live view

    @Observable final class Model {
        var selection: Date
        var month: Date
        var end: Date
        var marks: [Date: RiskLevel]

        init(day: Date, end: Date) {
            selection = day
            month = day
            self.end = end
            marks = [day: .safe]
        }
    }

    private struct Page: View {
        @Bindable var model: Model
        let start: Date

        var body: some View {
            DecoratedCalendar(selection: $model.selection, visibleMonth: $model.month, marks: model.marks,
                              availableRange: DateInterval(start: start, end: model.end))
        }
    }

    /// Today is 30 November. The last drink dated 1 December is deleted while its month is on screen.
    @Test func whenTheRangeLosesTheShownMonth_theViewGoesBackToTheLastDay() async throws {
        let model = Model(day: day(12, 1), end: day(12, 2))
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Page(model: model, start: day(10, 1)))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        await waitUntil { calendarView(in: window)?.visibleDateComponents.month == 12 }
        let view = try #require(calendarView(in: window))
        let selection = try #require(view.selectionBehavior as? UICalendarSelectionSingleDate)
        #expect(view.visibleDateComponents.month == 12)
        #expect(selection.selectedDate?.month == 12)

        model.end = day(12, 1)
        model.marks = [:]
        await waitUntil { view.visibleDateComponents.month == 11 && selection.selectedDate?.month == 11 }
        #expect(view.visibleDateComponents.month == 11)
        #expect(selection.selectedDate?.month == 11)
        #expect(selection.selectedDate?.day == 30)
    }

    /// The checks after it report the failure when the time is over.
    private func waitUntil(_ condition: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(10)
        while !condition(), ContinuousClock.now < deadline {
            // A cancelled sleep only ends the wait earlier.
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    private func calendarView(in view: UIView) -> UICalendarView? {
        if let found = view as? UICalendarView { return found }
        return view.subviews.lazy.compactMap { calendarView(in: $0) }.first
    }
}
