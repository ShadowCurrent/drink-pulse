import SwiftUI
import SwiftData

/// Calendar mode data: events of the visible month (for the marks) and of the selected day
/// (which may lie in another month after paging), in one query.
struct HistoryCalendarQueryView: View {
    @Query private var events: [ConsumptionEvent]

    private let vm: HistoryViewModel
    private let profile: UserProfile?
    @Binding private var selectedDay: Date
    @Binding private var visibleMonth: Date
    private let availableRange: DateInterval
    private let now: Date
    private let calendar: Calendar

    init(
        vm: HistoryViewModel,
        profile: UserProfile?,
        selectedDay: Binding<Date>,
        visibleMonth: Binding<Date>,
        availableRange: DateInterval,
        now: Date,
        calendar: Calendar
    ) {
        let month = calendar.dateInterval(of: .month, for: visibleMonth.wrappedValue)
            ?? DateInterval(start: visibleMonth.wrappedValue, duration: 0)
        let day = calendar.dateInterval(of: .day, for: selectedDay.wrappedValue)
            ?? DateInterval(start: selectedDay.wrappedValue, duration: 0)
        let monthStart = month.start, monthEnd = month.end, dayStart = day.start, dayEnd = day.end
        _events = Query(
            filter: #Predicate<ConsumptionEvent> {
                ($0.consumptionDate >= monthStart && $0.consumptionDate < monthEnd)
                    || ($0.consumptionDate >= dayStart && $0.consumptionDate < dayEnd)
            },
            sort: \ConsumptionEvent.consumptionDate,
            order: .reverse
        )
        self.vm = vm
        self.profile = profile
        _selectedDay = selectedDay
        _visibleMonth = visibleMonth
        self.availableRange = availableRange
        self.now = now
        self.calendar = calendar
    }

    private var unitContext: RowUnitContext { RowUnitContext(profile) }

    /// Physical-gram daily limit. 0 without a profile, for which `HistoryCalendarMarks` gives no
    /// marks (15 D-16).
    private var dailyLimit: Double {
        guard let p = profile.ifNotRemoved else { return 0 }
        return p.guidelineChoice
            .effectiveLimits(weeklyGoalGrams: p.weeklyGoalGrams, for: p.biologicalSex)
            .effectiveDailyGrams
    }

    var body: some View {
        HistoryCalendarList(
            selectedDay: $selectedDay,
            visibleMonth: $visibleMonth,
            marks: HistoryCalendarMarks.levels(events: events, dailyLimitGrams: dailyLimit,
                                               density: unitContext.density, calendar: calendar),
            availableRange: availableRange,
            dayEvents: events.filter { calendar.isDate($0.consumptionDate, inSameDayAs: selectedDay) },
            dayTitle: vm.sectionTitle(
                for: calendar.startOfDay(for: selectedDay),
                todayStart: calendar.startOfDay(for: now),
                yesterdayStart: calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)),
                calendar: calendar
            ),
            unitContext: unitContext,
            calendar: calendar
        )
    }
}
