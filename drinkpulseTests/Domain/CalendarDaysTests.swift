import Testing
import Foundation
@testable import drinkpulse

@MainActor
struct CalendarDaysTests {

    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        return c
    }

    private func date(_ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    // MARK: - days(in:)

    @Test func days_sameDay_returnsOneStartOfDay() {
        let days = cal.days(in: date(7, 18, 9)...date(7, 18, 21))
        #expect(days == [cal.startOfDay(for: date(7, 18))])
    }

    @Test func days_spanningMonthEnd_isInclusive() {
        let days = cal.days(in: date(7, 30, 15)...date(8, 2, 9))
        #expect(days.count == 4)
        #expect(days.first == cal.startOfDay(for: date(7, 30)))
        #expect(days.last == cal.startOfDay(for: date(8, 2)))
    }

    @Test func days_acrossSpringForward_keepsOneEntryPerDay() {
        let days = cal.days(in: date(3, 28)...date(3, 30))
        #expect(days.count == 3)
        #expect(days.allSatisfy { cal.startOfDay(for: $0) == $0 })
    }
}

extension CalendarDaysTests {

    private func gregorian(_ identifier: String) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: identifier)!
        return c
    }

    private func date(_ month: Int, _ day: Int, _ hour: Int, in calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    /// Expected start of day, built from a noon instant of that day (never by adding a day).
    private func startOfDay(_ month: Int, _ day: Int, in calendar: Calendar) -> Date {
        calendar.startOfDay(for: date(month, day, 12, in: calendar))
    }

    // MARK: - DST at midnight

    @Test func days_santiagoSpringForwardAtMidnight_returnsFiveStartsOfDay() {
        let santiago = gregorian("America/Santiago")
        let days = santiago.days(in: date(9, 4, 0, in: santiago)...date(9, 8, 12, in: santiago))
        #expect(days.count == 5)
        #expect(days.allSatisfy { santiago.startOfDay(for: $0) == $0 })
    }

    @Test func days_santiagoSpringForwardAtMidnight_includesLastDay() {
        let santiago = gregorian("America/Santiago")
        let days = santiago.days(in: date(9, 4, 0, in: santiago)...date(9, 8, 12, in: santiago))
        #expect(days.last == startOfDay(9, 8, in: santiago))
    }

    @Test func days_santiagoSpringForwardAtMidnight_matchesStartOfDayOfEachDate() {
        let santiago = gregorian("America/Santiago")
        let days = santiago.days(in: date(9, 4, 0, in: santiago)...date(9, 8, 12, in: santiago))
        let expected = (4...8).map { startOfDay(9, $0, in: santiago) }
        #expect(days == expected)
        #expect(days.count == 5 && santiago.component(.hour, from: days[2]) == 1)
        #expect(days.count == 5 && santiago.component(.hour, from: days[3]) == 0)
    }

    @Test func days_santiagoFallBack_keepsFiveStartsOfDay() {
        let santiago = gregorian("America/Santiago")
        let days = santiago.days(in: date(4, 3, 0, in: santiago)...date(4, 7, 12, in: santiago))
        #expect(days.count == 5)
        #expect(days.allSatisfy { santiago.startOfDay(for: $0) == $0 })
    }

    @Test func days_havanaSpringForwardAtMidnight_returnsFiveStartsOfDay() {
        let havana = gregorian("America/Havana")
        let days = havana.days(in: date(3, 6, 0, in: havana)...date(3, 10, 12, in: havana))
        #expect(days.count == 5)
        #expect(days.allSatisfy { havana.startOfDay(for: $0) == $0 })
        #expect(days.count == 5 && havana.component(.hour, from: days[2]) == 1)
        #expect(days.last == startOfDay(3, 10, in: havana))
    }
}
