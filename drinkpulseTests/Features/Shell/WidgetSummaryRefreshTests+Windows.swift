import SwiftUI
import Testing
@testable import drinkpulse

/// Two windows on the iPad. Each has its own scene phase.
extension WidgetSummaryRefreshTests {
    @Test func everyWindow_usesTheSharedService() {
        #expect(WidgetSummaryRefresh().service === WidgetSummaryService.shared)
    }

    @Test func twoWindows_oneInTheBackground_writeASaveOnce() async throws {
        defer { closeWindows() }
        let service = makeService(file: file)
        let first = try await showWindow(.active, service)
        try await showWindow(.active, service)
        try await set(first, .background)
        let before = reloader.reloads
        context.insert(Self.drink(at: now))
        try context.save()
        try await settle()
        #expect(todayText == "20.0 g")
        #expect(reloader.reloads == before + 1)
    }

    @Test func twoWindows_becomingActiveTogether_reloadOnce() async throws {
        defer { closeWindows() }
        let service = makeService(file: file)
        let first = try await showWindow(.background, service)
        let second = try await showWindow(.background, service)
        let before = reloader.reloads
        first.value = .active
        second.value = .active
        try await settle()
        #expect(reloader.reloads == before + 1)
    }
}
