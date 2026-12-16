import Foundation
import Testing
import UserNotifications
@testable import drinkpulse

extension ReminderServiceTests {

    private var fridayAndSaturday: ReminderWeekdays { [ReminderWeekdays(weekday: 6), ReminderWeekdays(weekday: 7)] }

    private func weekdayComponents(of requests: [UNNotificationRequest]) -> [Int?] {
        requests.map { ($0.trigger as? UNCalendarNotificationTrigger)?.dateComponents.weekday }
    }

    // MARK: - Identifiers

    @Test func identifiers_coverTheDailyIdAndEveryWeekday() {
        #expect(ReminderService.allIdentifiers == [
            "dp.daily.log.reminder",
            "dp.daily.log.reminder.1", "dp.daily.log.reminder.2", "dp.daily.log.reminder.3",
            "dp.daily.log.reminder.4", "dp.daily.log.reminder.5", "dp.daily.log.reminder.6",
            "dp.daily.log.reminder.7",
        ])
    }

    // MARK: - Requests per selection

    @Test func schedule_everyDay_addsOneDailyRequest_withoutWeekday() async throws {
        let fake = FakeNotificationCenter()
        let service = ReminderService(center: fake, defaults: makeDefaults())

        try await service.schedule(hour: 21, minute: 0, weekdays: .everyDay)

        #expect(fake.pendingIds == ["dp.daily.log.reminder"])
        #expect(weekdayComponents(of: fake.addedRequests) == [nil])
    }

    @Test func schedule_fridayAndSaturday_addsOneRepeatingRequestPerDay() async throws {
        let fake = FakeNotificationCenter()
        let service = ReminderService(center: fake, defaults: makeDefaults())

        try await service.schedule(hour: 20, minute: 15, weekdays: fridayAndSaturday)

        #expect(fake.pendingIds == ["dp.daily.log.reminder.6", "dp.daily.log.reminder.7"])
        #expect(weekdayComponents(of: fake.addedRequests) == [6, 7])
        let triggers = fake.addedRequests.compactMap { $0.trigger as? UNCalendarNotificationTrigger }
        #expect(triggers.count == 2)
        #expect(triggers.allSatisfy { $0.repeats && $0.dateComponents.hour == 20 && $0.dateComponents.minute == 15 })
    }

    @Test func schedule_oneDay_addsOneWeekdayRequest() async throws {
        let fake = FakeNotificationCenter()
        let service = ReminderService(center: fake, defaults: makeDefaults())

        try await service.schedule(hour: 21, minute: 0, weekdays: ReminderWeekdays(weekday: 1))

        #expect(fake.pendingIds == ["dp.daily.log.reminder.1"])
        #expect(weekdayComponents(of: fake.addedRequests) == [1])
    }

    @Test func schedule_emptySelection_fallsBackToTheDailyRequest() async throws {
        let fake = FakeNotificationCenter()
        let service = ReminderService(center: fake, defaults: makeDefaults())

        try await service.schedule(hour: 21, minute: 0, weekdays: [])

        #expect(fake.pendingIds == ["dp.daily.log.reminder"])
    }

    // MARK: - Changing the selection

    /// A request left by an earlier app version must not survive next to the weekday requests.
    @Test func schedule_fewerDays_removesTheLegacyDailyRequest() async throws {
        let fake = FakeNotificationCenter()
        let service = ReminderService(center: fake, defaults: makeDefaults())
        try await fake.add(service.makeRequest(hour: 21, minute: 0))

        try await service.schedule(hour: 21, minute: 0, weekdays: fridayAndSaturday)

        #expect(fake.pendingIds == ["dp.daily.log.reminder.6", "dp.daily.log.reminder.7"])
    }

    @Test func schedule_sevenToTwoToSevenDays_leavesNoStaleRequest() async throws {
        let fake = FakeNotificationCenter()
        let service = ReminderService(center: fake, defaults: makeDefaults())

        try await service.schedule(hour: 21, minute: 0, weekdays: .everyDay)
        try await service.schedule(hour: 21, minute: 0, weekdays: fridayAndSaturday)
        #expect(fake.pendingIds == ["dp.daily.log.reminder.6", "dp.daily.log.reminder.7"])

        try await service.schedule(hour: 21, minute: 0, weekdays: .everyDay)
        #expect(fake.pendingIds == ["dp.daily.log.reminder"])
    }

    @Test func cancel_removesWeekdayRequests() async throws {
        let fake = FakeNotificationCenter()
        let service = ReminderService(center: fake, defaults: makeDefaults())
        try await service.schedule(hour: 21, minute: 0, weekdays: fridayAndSaturday)

        await service.cancel()

        #expect(fake.pendingIds.isEmpty)
    }

    // MARK: - Failing add

    @Test func schedule_addFailingMidway_removesWhatItAdded_andRethrows() async {
        let fake = FakeNotificationCenter()
        fake.failingAddNumber = 2
        let service = ReminderService(center: fake, defaults: makeDefaults())

        await #expect(throws: FakeNotificationCenter.AddFailure.self) {
            try await service.schedule(hour: 21, minute: 0, weekdays: fridayAndSaturday)
        }

        #expect(fake.addedRequests.map(\.identifier) == ["dp.daily.log.reminder.6"])
        #expect(fake.pendingIds.isEmpty)
    }

    // MARK: - scheduleIfEnabled

    @Test func scheduleIfEnabled_schedulesTheStoredDays() async {
        let fake = FakeNotificationCenter()
        let defaults = makeDefaults()
        defaults.set(true, forKey: AppStorageKeys.reminderEnabled)
        defaults.set(fridayAndSaturday.rawValue, forKey: AppStorageKeys.reminderWeekdays)
        let service = ReminderService(center: fake, defaults: defaults)

        await service.scheduleIfEnabled()

        #expect(fake.pendingIds == ["dp.daily.log.reminder.6", "dp.daily.log.reminder.7"])
    }
}
