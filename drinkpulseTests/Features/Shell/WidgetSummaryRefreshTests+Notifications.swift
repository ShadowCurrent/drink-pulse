import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The notifications behind the triggers.
extension WidgetSummaryRefreshTests {
    /// Opens another store, as the reading of a recovered copy does, saves, and drops it.
    private func saveInAnotherStore() throws -> () -> ModelContext? {
        try autoreleasepool {
            let container = try ModelContainer(
                for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
            let other = ModelContext(container)
            other.insert(Self.drink(at: now))
            try other.save()
            return { [weak other] in other }
        }
    }

    /// The notification of a save holds the context. Whoever keeps it keeps the store open, and its file can
    /// then not be moved or deleted cleanly. No `await` before the check: the main queue must not run.
    @Test func save_ofAnotherStore_doesNotKeepItOpen() async throws {
        defer { closeWindows() }
        try await showWindow(.active, makeService(file: file))
        let context = try saveInAnotherStore()
        #expect(context() == nil)
    }

    @Test(arguments: [Notification.Name.NSCalendarDayChanged, .NSSystemTimeZoneDidChange])
    func dayOrZoneChange_writesTheNewDay(_ name: Notification.Name) async throws {
        defer { closeWindows() }
        context.insert(Self.drink(at: now))
        try context.save()
        try await showWindow(.active, makeService(file: file))
        #expect(todayText == "20.0 g")
        now += 86_400
        NotificationCenter.default.post(name: name, object: nil)
        try await settle()
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 2)
    }

    /// Only a save and the onboarding flag must not wait there: a day that is written late shows no deleted
    /// amount, and the next activation reloads anyway.
    @Test func dayChange_inTheBackground_keepsTheDelay() async throws {
        defer { closeWindows() }
        try await showWindow(.background, makeService(delay: .seconds(600), file: file))
        NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)
        try await settle()
        #expect(todayText == nil)
    }
}
