import Foundation
import Testing
@testable import drinkpulse

struct WidgetSummaryTests {
    private static let zone = "Europe/Warsaw"

    /// 30 days from 1 December 2026.
    private let summary = WidgetSummary(version: WidgetSummary.currentVersion, days: (1...WidgetSummary.dayCount).map {
        day(from: TestZone.date(zone, 2026, 12, $0, 0), to: TestZone.date(zone, 2026, 12, $0 + 1, 0))
    })

    private static func day(from start: Date, to end: Date) -> WidgetSummary.Day {
        WidgetSummary.Day(
            start: start, end: end,
            today: .init(text: "20.0 g", limitText: "24.0 g", fraction: 20.0 / 24),
            sevenDays: .init(text: "40.1 g", limitText: nil, fraction: nil),
            week: [
                .init(label: "M", height: 1.0 / 3, fraction: 0.1, hasAlcohol: true, isFuture: false),
                .init(label: "T", height: 0, fraction: nil, hasAlcohol: false, isFuture: true),
            ],
            limitHeight: 2.0 / 3, streakDays: 4, alcoholFreeDaysThisMonth: 11
        )
    }

    @Test func days_startWithTheDayThatContainsNow() {
        let days = summary.days(from: TestZone.date(Self.zone, 2026, 12, 3, 12))
        #expect(days.count == 28)
        #expect(days.first == summary.days[2])
        #expect(days.last == summary.days[29])
    }

    @Test func days_atMidnight_startWithTheNewDay() {
        #expect(summary.days(from: summary.days[1].start).first == summary.days[1])
    }

    @Test func days_atTheStartOfTheFirstDay_areAll() {
        #expect(summary.days(from: summary.days[0].start) == summary.days)
    }

    @Test func days_inTheLastSecond_areTheLastDay() {
        #expect(summary.days(from: summary.days[29].end - 1) == [summary.days[29]])
    }

    @Test func days_afterTheLastDay_areEmpty() {
        #expect(summary.days(from: summary.days[29].end).isEmpty)
    }

    /// The clock was set back: no day of the summary is the right one.
    @Test func days_beforeTheFirstDay_areEmpty() {
        #expect(summary.days(from: summary.days[0].start - 1).isEmpty)
    }

    @Test func days_ofAnEmptySummary_areEmpty() {
        #expect(WidgetSummary(version: 1, days: []).days(from: .now).isEmpty)
    }

    @Test func encodingAndDecoding_keepsEveryValue() throws {
        let data = try JSONEncoder().encode(summary)
        #expect(try JSONDecoder().decode(WidgetSummary.self, from: data) == summary)
    }
}
