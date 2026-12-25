import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct HistoryCalendarPositionTests {
    private let now = TestZone.date("Europe/Warsaw", 2026, 12, 24)

    @Test(arguments: [("Europe/Warsaw", "Europe/Istanbul"), ("Europe/Istanbul", "Europe/Warsaw")])
    func aChosenDay_keepsYearMonthAndDay(zones: (String, String)) {
        let start = HistoryCalendarPosition(selectedDay: TestZone.date(zones.0, 2026, 12, 1, 0),
                                            visibleMonth: TestZone.date(zones.0, 2026, 12, 1, 0))
        let moved = start.moved(from: TestZone.calendar(zones.0), oldNow: now,
                                to: TestZone.calendar(zones.1), now: now)
        #expect(moved.selectedDay == TestZone.date(zones.1, 2026, 12, 1, 0))
        #expect(TestZone.calendar(zones.1).component(.month, from: moved.visibleMonth) == 12)
    }

    @Test(arguments: [("Europe/Warsaw", "Europe/Istanbul"), ("Europe/Istanbul", "Europe/Warsaw")])
    func today_staysToday(zones: (String, String)) {
        let start = HistoryCalendarPosition(selectedDay: TestZone.date(zones.0, 2026, 12, 24, 0), visibleMonth: now)
        let moved = start.moved(from: TestZone.calendar(zones.0), oldNow: now,
                                to: TestZone.calendar(zones.1), now: now)
        #expect(moved == HistoryCalendarPosition(selectedDay: TestZone.date(zones.1, 2026, 12, 24, 0),
                                                 visibleMonth: now))
    }

    /// Warsaw 23:30 on 31 December, then Istanbul 02:00 on 1 January: zone, day, month and year change together.
    @Test func today_staysToday_whenMidnightPassedToo() {
        let oldNow = TestZone.date("Europe/Warsaw", 2026, 12, 31, 23, 30)
        let now = TestZone.date("Europe/Istanbul", 2027, 1, 1, 2)
        let start = HistoryCalendarPosition(selectedDay: TestZone.date("Europe/Warsaw", 2026, 12, 31, 0),
                                            visibleMonth: oldNow)
        let moved = start.moved(from: TestZone.calendar("Europe/Warsaw"), oldNow: oldNow,
                                to: TestZone.calendar("Europe/Istanbul"), now: now)
        #expect(moved.selectedDay == TestZone.date("Europe/Istanbul", 2027, 1, 1, 0))
        #expect(TestZone.calendar("Europe/Istanbul").component(.year, from: moved.visibleMonth) == 2027)
    }

    /// Today is selected, but the user paged back to October.
    @Test func anEarlierMonth_staysVisible_whenTodayIsSelected() {
        let start = HistoryCalendarPosition(selectedDay: TestZone.date("Europe/Istanbul", 2026, 12, 24, 0),
                                            visibleMonth: TestZone.date("Europe/Istanbul", 2026, 10, 1, 0))
        let moved = start.moved(from: TestZone.calendar("Europe/Istanbul"), oldNow: now,
                                to: TestZone.calendar("Europe/Warsaw"), now: now)
        #expect(moved.selectedDay == TestZone.date("Europe/Warsaw", 2026, 12, 24, 0))
        #expect(moved.visibleMonth == TestZone.date("Europe/Warsaw", 2026, 10, 1, 0))
    }

    /// Midnight alone keeps the selected day and the visible month.
    @Test func sameZone_changesNothing() {
        let warsaw = TestZone.calendar("Europe/Warsaw")
        let start = HistoryCalendarPosition(selectedDay: TestZone.date("Europe/Warsaw", 2026, 12, 24, 0),
                                            visibleMonth: now)
        #expect(start.moved(from: warsaw, oldNow: now, to: warsaw, now: now + 86_400) == start)
    }
}
