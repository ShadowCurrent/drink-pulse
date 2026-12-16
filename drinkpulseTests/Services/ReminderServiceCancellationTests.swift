import Foundation
import Testing
import UserNotifications
@testable import drinkpulse

@MainActor
struct ReminderServiceCancellationTests {

    private let identifier = ReminderService.reminderIdentifier

    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "test.reminderCancellation.\(UUID().uuidString)")!
    }

    // MARK: - F3 regression

    /// Finding F3 (10-DECISION-F3.md, outcome fix-service-epoch): a cancel issued while schedule
    /// is suspended in add must win, so the in-flight add's request does not stay pending.
    @Test func cancel_whileScheduleSuspendedInAdd_leavesNoPendingRequest() async throws {
        let center = SlowNotificationCenter()
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let scheduling = Task { try await service.schedule(hour: 9, minute: 0) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        await service.cancel()
        center.release()
        try await scheduling.value

        let pending = await center.pendingRequestIdentifiers()
        #expect(pending.isEmpty)
    }

    /// Schedule A is held in add, cancel runs, schedule B completes, then A's add returns.
    /// A must not remove B's request: the latest lifecycle event is B's schedule, not a cancel.
    @Test func scheduleHeld_thenCancel_thenLaterSchedule_keepsLaterRequest() async throws {
        let center = SlowNotificationCenter()
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let first = Task { try await service.schedule(hour: 9, minute: 0) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        await service.cancel()
        try await service.schedule(hour: 10, minute: 30)
        center.release()
        try await first.value

        let pending = await center.pendingRequestIdentifiers()
        #expect(pending == [identifier])
        #expect(removalsAfterFirstAdd(in: center) == 0)
    }

    /// Schedule A is held, schedule B completes with no cancel, then A's add returns.
    @Test func scheduleHeld_thenLaterSchedule_keepsLaterRequest() async throws {
        let center = SlowNotificationCenter()
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let first = Task { try await service.schedule(hour: 9, minute: 0) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        try await service.schedule(hour: 10, minute: 30)
        center.release()
        try await first.value

        let pending = await center.pendingRequestIdentifiers()
        #expect(pending == [identifier])
        #expect(removalsAfterFirstAdd(in: center) == 0)
    }

    private func removalsAfterFirstAdd(in center: SlowNotificationCenter) -> Int {
        let log = center.operationLog
        guard let firstAdd = log.firstIndex(where: { if case .add = $0 { return true } else { return false } }) else {
            return 0
        }
        return log[(firstAdd + 1)...].filter { if case .remove = $0 { return true } else { return false } }.count
    }

    // MARK: - Several adds per schedule

    private let friday = ReminderWeekdays(weekday: 6)
    private let saturday = ReminderWeekdays(weekday: 7)
    private let fridayId = ReminderService.identifier(forWeekday: 6)
    private let saturdayId = ReminderService.identifier(forWeekday: 7)

    private func addedIds(in center: SlowNotificationCenter) -> [String] {
        center.operationLog.compactMap { if case .add(let id) = $0 { return id } else { return nil } }
    }

    @Test func cancel_duringFirstOfSeveralAdds_stopsTheLoop_andLeavesNothingPending() async throws {
        let center = SlowNotificationCenter()
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let scheduling = Task { try await service.schedule(hour: 9, minute: 0, weekdays: [friday, saturday]) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        await service.cancel()
        center.release()
        try await scheduling.value

        #expect(addedIds(in: center) == [fridayId])
        #expect(await center.pendingRequestIdentifiers().isEmpty)
    }

    @Test func newerSchedule_withOtherDays_removesTheLateAddOfTheOlderOne() async throws {
        let center = SlowNotificationCenter()
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let older = Task { try await service.schedule(hour: 9, minute: 0, weekdays: [friday, saturday]) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        try await service.schedule(hour: 9, minute: 0, weekdays: ReminderWeekdays(weekday: 2))
        center.release()
        try await older.value

        #expect(await center.pendingRequestIdentifiers() == [ReminderService.identifier(forWeekday: 2)])
        #expect(!addedIds(in: center).contains(saturdayId))
    }

    @Test func newerSchedule_sharingTheLateDay_keepsThatDayOnly() async throws {
        let center = SlowNotificationCenter()
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let older = Task { try await service.schedule(hour: 9, minute: 0, weekdays: [friday, saturday]) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        try await service.schedule(hour: 9, minute: 0, weekdays: friday)
        center.release()
        try await older.value

        #expect(await center.pendingRequestIdentifiers() == [fridayId])
    }

    @Test func olderAddThrowing_afterNewerSchedule_leavesTheNewerRequests() async throws {
        let center = SlowNotificationCenter(failingAdds: [1])
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let older = Task { try await service.schedule(hour: 9, minute: 0, weekdays: [friday, saturday]) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        try await service.schedule(hour: 9, minute: 0, weekdays: [friday, saturday])
        center.release()
        await #expect(throws: SlowNotificationCenter.AddFailure.self) { try await older.value }

        #expect(await center.pendingRequestIdentifiers() == [fridayId, saturdayId])
    }

    /// The newest selection failed and was rolled back, so a late add of the older call is unwanted too.
    @Test func newerScheduleFailing_thenOlderAddReturning_leavesNothingPending() async throws {
        let center = SlowNotificationCenter(failingAdds: [3])
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let older = Task { try await service.schedule(hour: 9, minute: 0, weekdays: friday) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

        await #expect(throws: SlowNotificationCenter.AddFailure.self) {
            try await service.schedule(hour: 9, minute: 0, weekdays: [friday, saturday])
        }
        center.release()
        try await older.value

        #expect(await center.pendingRequestIdentifiers().isEmpty)
    }

    // MARK: - Controls

    @Test func cancel_afterScheduleCompleted_leavesNoPendingRequest() async throws {
        let center = SlowNotificationCenter()
        center.release()
        let service = ReminderService(center: center, defaults: makeDefaults())

        try await service.schedule(hour: 9, minute: 0)
        await service.cancel()

        let pending = await center.pendingRequestIdentifiers()
        #expect(pending.isEmpty)
        let removals = center.operationLog.compactMap { operation -> [String]? in
            if case .remove(let ids) = operation { return ids }
            return nil
        }
        #expect(!removals.isEmpty)
        #expect(removals.allSatisfy { $0 == ReminderService.allIdentifiers })
    }

    @Test func scheduleCancelSchedule_leavesExactlyOnePendingRequest() async throws {
        let center = SlowNotificationCenter()
        center.release()
        let service = ReminderService(center: center, defaults: makeDefaults())

        try await service.schedule(hour: 9, minute: 0)
        await service.cancel()
        try await service.schedule(hour: 10, minute: 30)

        let pending = await center.pendingRequestIdentifiers()
        #expect(pending == [identifier])
    }

    @Test func schedule_withoutCancel_leavesRequestPendingAfterAdd() async throws {
        let center = SlowNotificationCenter()
        let service = ReminderService(center: center, defaults: makeDefaults())
        defer { center.release() }

        let scheduling = Task { try await service.schedule(hour: 9, minute: 0) }
        try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")
        center.release()
        try await scheduling.value

        let pending = await center.pendingRequestIdentifiers()
        #expect(pending == [identifier])
    }
}
