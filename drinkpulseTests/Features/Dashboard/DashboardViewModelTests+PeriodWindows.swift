import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
extension DashboardViewModelTests {

    // MARK: - thirtyDayGrams

    @Test func thirtyDayGrams_includesEventFromDay29() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = gramsProfile(in: c.mainContext)
        vm.events = [event(daysAgo: 29, grams: 20, in: c.mainContext)]
        vm.now = .now
        #expect(abs(vm.thirtyDayGrams - 20) < 0.01)
    }

    @Test func thirtyDayGrams_excludesEventFromDay30() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.events = [event(daysAgo: 30, grams: 20, in: c.mainContext)]
        vm.now = .now
        #expect(vm.thirtyDayGrams == 0)
    }

    @Test func thirtyDayGrams_excludesEventFromDay31() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.events = [event(daysAgo: 31, grams: 20, in: c.mainContext)]
        vm.now = .now
        #expect(vm.thirtyDayGrams == 0)
    }

    // MARK: - thirtyDayLimitGrams

    @Test func thirtyDayLimitGrams_isWeeklyLimitScaledTo30Days() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .who, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        #expect(try abs(#require(vm.thirtyDayLimitGrams) - 100.0 * 30 / 7) < 0.001)
    }

    // MARK: - weeklyGrams

    @Test func weeklyGrams_sumsCurrentCalendarWeekOnly() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = gramsProfile(in: c.mainContext)
        vm.events = [
            event(daysAgo: 0, grams: 30, in: c.mainContext),
            event(daysAgo: 8, grams: 50, in: c.mainContext),
        ]
        vm.now = .now
        #expect(abs(vm.weeklyGrams - 30) < 0.01)
    }

    // MARK: - weeklyGrams locale-aware (Sunday-first vs Monday-first)

    private func calendar(firstWeekday: Int) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = firstWeekday
        return cal
    }

    private func eventOnDate(_ components: DateComponents, grams: Double, in context: ModelContext) -> ConsumptionEvent {
        let ts = Calendar.current.date(from: components)!.addingTimeInterval(12 * 3600)
        let abv = grams / (500 * 0.789)
        let e = ConsumptionEvent(consumptionDate: ts, volumeMl: 500, abv: abv, category: .beer, icon: "🍺")
        context.insert(e)
        return e
    }

    @Test func weeklyGrams_includesPrecedingSunday_whenWeekStartsSunday() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = gramsProfile(in: c.mainContext)
        vm.calendar = calendar(firstWeekday: 1)
        vm.now = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 27))!
        vm.events = [eventOnDate(DateComponents(year: 2026, month: 5, day: 24), grams: 20, in: c.mainContext)]
        #expect(abs(vm.weeklyGrams - 20) < 0.01)
    }

    @Test func weeklyGrams_excludesPrecedingSunday_whenWeekStartsMonday() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.calendar = calendar(firstWeekday: 2)
        vm.now = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 27))!
        vm.events = [eventOnDate(DateComponents(year: 2026, month: 5, day: 24), grams: 20, in: c.mainContext)]
        #expect(vm.weeklyGrams == 0)
    }
}
