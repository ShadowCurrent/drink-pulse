import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 0055: the weekly summary counts a drink in the week of its own day.
///
/// The phone is in Warsaw on Wednesday 23 December 2026: last week is 14 to 20 December, the week
/// before it 7 to 13 December.
@MainActor
struct WeeklySummaryOwnDayTests {
    private struct FetchFailure: Error {}

    private let calendar = TestZone.calendar("Europe/Warsaw")
    private let now = TestZone.date("Europe/Warsaw", 2026, 12, 23, 12)
    private let container: ModelContainer

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func log(_ zone: String, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, quantity: Int = 1) {
        container.mainContext.insert(ConsumptionEvent(
            consumptionDate: TestZone.date(zone, 2026, month, day, hour, minute),
            volumeMl: 500, abv: 0.05, quantity: quantity, category: .beer, icon: "🍺", timeZoneIdentifier: zone
        ))
    }

    private func content() throws -> WeeklySummaryContent {
        try WeeklySummaryService(center: FakeNotificationCenter())
            .summaryContent(in: container.mainContext, now: now, calendar: calendar)
    }

    private func fraction(_ content: WeeklySummaryContent) -> Double? {
        guard case let .percentage(fraction, _) = content else { return nil }
        return fraction
    }

    /// 05:30 on Monday in Warsaw, so by its instant it is in the week in progress.
    @Test func sundayNight_inNewYork_countsInTheWeekThatEndedThatSunday() throws {
        log("Europe/Warsaw", 12, 9, 20, quantity: 2)
        log("America/New_York", 12, 20, 23, 30)
        #expect(abs(try #require(fraction(content())) + 0.5) < 1e-9)
    }

    /// 17:00 on the Sunday before in Warsaw, so by its instant it is a week earlier.
    @Test func mondayNight_inTokyo_countsInTheWeekThatStartsThatMonday() throws {
        log("Asia/Tokyo", 12, 7, 1, quantity: 2)
        log("Asia/Tokyo", 12, 14, 1)
        #expect(abs(try #require(fraction(content())) + 0.5) < 1e-9)
    }

    @Test func aDrinkOlderThanTwoWeeks_isEarlierData() throws {
        log("Europe/Warsaw", 11, 1, 20)
        log("Europe/Warsaw", 12, 16, 20)
        #expect(try content() == .directionOnly(.up))
    }

    /// Its instant is in the week before last, its day is not.
    @Test func aDrinkJustBeforeTheTwoWeeks_isOnlyEarlierData() throws {
        log("America/New_York", 12, 6, 23, 30)
        log("Europe/Warsaw", 12, 16, 20)
        #expect(try content() == .directionOnly(.up))
    }

    @Test func withoutADrinkOnADayBeforeLastWeek_nothingIsCompared() throws {
        log("Asia/Tokyo", 12, 14, 1)
        #expect(try content() == .skip)
    }

    /// Only last week has a drink, so both reads happen: the two weeks and the older drink.
    @Test(arguments: [0, 1])
    func aFailedFetch_throws(failingCall: Int) {
        log("Europe/Warsaw", 12, 16, 20)
        var calls = 0
        let service = WeeklySummaryService(center: FakeNotificationCenter(), fetch: { context, descriptor in
            defer { calls += 1 }
            if calls == failingCall { throw FetchFailure() }
            return try context.fetch(descriptor)
        })
        #expect(throws: FetchFailure.self) {
            try service.summaryContent(in: container.mainContext, now: now, calendar: calendar)
        }
    }
}
