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

    // MARK: - Inside the range of the calendar

    /// 02:00 on 1 January in Istanbul, then New York, where it is still 31 December. An earlier day is selected.
    @Test func aFlightBackOverTheStartOfTheMonth_leavesTheRange() {
        let newYork = TestZone.calendar("America/New_York")
        let now = TestZone.date("Europe/Istanbul", 2027, 1, 1, 2)
        let moved = HistoryCalendarPosition(selectedDay: TestZone.date("Europe/Istanbul", 2026, 12, 20, 0), visibleMonth: now)
            .moved(from: TestZone.calendar("Europe/Istanbul"), oldNow: now, to: newYork, now: now)
        let vm = HistoryViewModel()
        let withoutDrink = vm.calendarRange(drinkDays: [], now: now, calendar: newYork)
        #expect(!moved.isInside(withoutDrink, calendar: newYork))
        // A drink of 1 January keeps January in the range, so the user stays there.
        let withDrink = vm.calendarRange(drinkDays: [TestZone.date("America/New_York", 2027, 1, 1, 0)],
                                         now: now, calendar: newYork)
        #expect(moved.isInside(withDrink, calendar: newYork))
    }

    /// The range is 1 November to 24 December. The visible month counts as a whole.
    @Test(arguments: [
        ((12, 24), (12, 31), true), ((11, 1), (11, 1), true), ((12, 25), (12, 1), false),
        ((10, 31), (12, 1), false), ((12, 24), (10, 31), false), ((12, 24), (11, 1), true),
    ])
    func aPosition_isInside_whenItsDayAndMonthAre(day: (Int, Int), month: (Int, Int), expected: Bool) {
        let warsaw = TestZone.calendar("Europe/Warsaw")
        let range = DateInterval(start: TestZone.date("Europe/Warsaw", 2026, 11, 1, 0),
                                 end: TestZone.date("Europe/Warsaw", 2026, 12, 25, 0))
        let position = HistoryCalendarPosition(selectedDay: TestZone.date("Europe/Warsaw", 2026, day.0, day.1, 0),
                                               visibleMonth: TestZone.date("Europe/Warsaw", 2026, month.0, month.1))
        #expect(position.isInside(range, calendar: warsaw) == expected)
    }
}
