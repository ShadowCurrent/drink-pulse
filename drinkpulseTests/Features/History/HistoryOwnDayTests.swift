import Foundation
import Testing
@testable import drinkpulse

/// History uses the day of a drink in its own zone, shown in the calendar of the phone.
@MainActor
struct HistoryOwnDayTests {
    private let vm = HistoryViewModel()
    private let warsaw = "Europe/Warsaw"
    private let istanbul = "Europe/Istanbul"
    private let newYork = "America/New_York"

    private func drink(_ zone: String, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> ConsumptionEvent {
        ConsumptionEvent(consumptionDate: TestZone.date(zone, 2026, month, day, hour, minute), volumeMl: 500, abv: 0.05,
                         category: .beer, icon: "🍺", timeZoneIdentifier: zone)
    }

    private func midnight(_ zone: String, _ month: Int, _ day: Int) -> Date { TestZone.date(zone, 2026, month, day, 0) }

    // MARK: - Sections

    /// Both are on 23 or 24 December in New York.
    @Test func sections_groupByOwnDay() {
        let late = drink(istanbul, 12, 25, 0, 30)
        let early = drink(warsaw, 12, 24, 23, 30)
        let sections = vm.daySections([early, late], now: TestZone.date(newYork, 2026, 12, 24),
                                      calendar: TestZone.calendar(newYork))
        #expect(sections.map(\.id) == [midnight(newYork, 12, 25), midnight(newYork, 12, 24)])
        #expect(sections.map { $0.events.map(\.uuid) } == [[late.uuid], [early.uuid]])
        #expect(sections.last?.title == String(localized: "history.today"))
        #expect(sections.first?.title.contains("25") == true, "A drink dated tomorrow shows its date")
    }

    // MARK: - Identity of a section

    /// The lists identify a section by this: a new identity on a flight would close a form opened from a row.
    @Test func calendarDay_staysTheSame_inAnotherZone() {
        let drinks = [drink(istanbul, 12, 25, 0, 30), drink(warsaw, 12, 24, 23, 30), drink(warsaw, 12, 23)]
        let now = TestZone.date(newYork, 2026, 12, 24)
        let atHome = vm.daySections(drinks, now: now, calendar: TestZone.calendar(warsaw))
        #expect(atHome.count == 3)
        for zone in [newYork, "Pacific/Kiritimati", "Pacific/Honolulu"] {
            let away = vm.daySections(drinks, now: now, calendar: TestZone.calendar(zone))
            #expect(away.map(\.calendarDay) == atHome.map(\.calendarDay), "\(zone)")
            #expect(away.map(\.id) != atHome.map(\.id), "The instants differ in \(zone)")
        }
    }

    /// In Santiago the clock skips midnight, in Havana midnight comes twice.
    @Test(arguments: [
        ("Europe/Warsaw", 3, 29), ("Europe/Warsaw", 10, 25), ("America/Santiago", 9, 6), ("America/Santiago", 4, 5),
        ("America/Havana", 3, 8), ("America/Havana", 11, 1),
    ])
    func calendarDay_isDifferentForEveryDay_aroundAClockChange(zone: String, month: Int, day: Int) {
        let calendar = TestZone.calendar(zone)
        let noon = TestZone.date(zone, 2026, month, day)
        // Every half hour of five days.
        let drinks = (-120...120).map {
            ConsumptionEvent(consumptionDate: noon.addingTimeInterval(Double($0) * 1800), volumeMl: 500, abv: 0.05,
                             category: .beer, icon: "🍺", timeZoneIdentifier: zone)
        }
        let sections = vm.daySections(drinks, now: noon, calendar: calendar)
        let days = Set(drinks.map { calendar.component(.dayOfYear, from: $0.consumptionDate) })
        #expect(sections.count == days.count)
        #expect(Set(sections.map(\.calendarDay)).count == sections.count)
    }

    // MARK: - Calendar range

    /// Tuesday evening in New York; the drink is from Wednesday in Istanbul.
    @Test func range_endsAfterTomorrow_withADrinkDatedTomorrow() {
        let calendar = TestZone.calendar(newYork)
        let range = vm.calendarRange(drinkDays: [drink(istanbul, 12, 23, 2).day(in: calendar)],
                                     now: TestZone.date(newYork, 2026, 12, 22, 20), calendar: calendar)
        #expect(range.end == midnight(newYork, 12, 24))
        #expect(range.start == midnight(newYork, 12, 1))
    }

    @Test func range_endsAfterToday_otherwise() {
        let calendar = TestZone.calendar(newYork)
        let now = TestZone.date(newYork, 2026, 12, 22, 20)
        // The last one is a wrong date, too far ahead for any zone.
        for days in [[], [midnight(newYork, 12, 21)], [midnight(newYork, 12, 22)], [midnight(newYork, 12, 29)]] {
            #expect(vm.calendarRange(drinkDays: days, now: now, calendar: calendar).end == midnight(newYork, 12, 23))
        }
    }

    @Test func range_startsInTheMonthOfTheEarliestOwnDay() {
        let calendar = TestZone.calendar(newYork)
        let days = [drink(warsaw, 12, 20), drink(warsaw, 12, 1, 0, 30)].map { $0.day(in: calendar) }
        let range = vm.calendarRange(drinkDays: days, now: TestZone.date(newYork, 2026, 12, 22), calendar: calendar)
        #expect(range.start == midnight(newYork, 12, 1))
    }

    // MARK: - Calendar drinks and marks

    @Test func calendarEvents_dropNeighbourMonths() {
        let calendar = TestZone.calendar(newYork)
        let november = drink(newYork, 11, 30)
        let firstOfDecember = drink(warsaw, 12, 1, 0, 30)
        let fetched = [firstOfDecember, november]
        let december = HistoryViewModel.calendarEvents(fetched, month: TestZone.date(newYork, 2026, 12, 22),
                                                       selectedDay: midnight(newYork, 12, 22), calendar: calendar)
        #expect(december.map(\.uuid) == [firstOfDecember.uuid])
        let withSelectedDay = HistoryViewModel.calendarEvents(fetched, month: TestZone.date(newYork, 2026, 12, 22),
                                                              selectedDay: midnight(newYork, 11, 30), calendar: calendar)
        #expect(withSelectedDay.map(\.uuid) == fetched.map(\.uuid), "The selected day can lie in another month")
    }

    @Test func marks_useOwnDays() {
        let marks = HistoryCalendarMarks.levels(events: [drink(istanbul, 12, 25, 0, 30), drink(warsaw, 12, 24, 23, 30)],
                                                dailyLimitGrams: 20, density: 0.8, calendar: TestZone.calendar(newYork))
        #expect(marks == [midnight(newYork, 12, 25): .caution, midnight(newYork, 12, 24): .caution])
    }

    // MARK: - Paging

    /// Newest first by instant, limit 2: Warsaw Thursday, Wednesday and Tuesday 23:50. The next one, not fetched, is
    /// Istanbul Wednesday 00:30, so Wednesday would lack its last drink.
    @Test func page_neverShowsADayThatAnUnfetchedDrinkCanBelongTo() {
        let thursday = drink(warsaw, 12, 24)
        let all = [thursday, drink(warsaw, 12, 23), drink(warsaw, 12, 22, 23, 50), drink(istanbul, 12, 23, 0, 30)]
        #expect(all.map(\.consumptionDate) == all.map(\.consumptionDate).sorted(by: >))
        let page = vm.listPage(from: Array(all.prefix(3)), pageLimit: 2, calendar: TestZone.calendar(warsaw))
        #expect(page.events.map(\.uuid) == [thursday.uuid])
        #expect(page.hasMore)
    }

    @Test func page_ofTwoBigDays_stillShowsTheWholeNewestDay() {
        let all = (0..<80).map { drink(warsaw, 12, 24 - $0 / 40, 20, 59 - $0 % 40) }
        let page = vm.listPage(from: Array(all.prefix(51)), pageLimit: 50, calendar: TestZone.calendar(warsaw))
        #expect(page.events.map(\.uuid) == all.prefix(40).map(\.uuid))
        #expect(page.hasMore)
    }
}
