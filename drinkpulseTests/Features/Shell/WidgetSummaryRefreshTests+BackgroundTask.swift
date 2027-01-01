import SwiftUI
import Testing
@testable import drinkpulse

extension WidgetSummaryRefreshTests {
    /// The last refresh reads the store in the App Group, so the background task has to be around it.
    @Test func goingToTheBackground_refreshesInsideOneBackgroundTask() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        #expect(backgroundTasks.events.isEmpty)
        try await set(phase, .inactive)
        #expect(backgroundTasks.events == [.begin("Save and refresh")])
        context.insert(Self.drink(at: now))
        try await set(phase, .background)
        #expect(todayText == "20.0 g")
        #expect(backgroundTasks.running == 1, "a late autosave still has time")
        try await set(phase, .active)
        #expect(backgroundTasks.running == 0)
        #expect(backgroundTasks.events.count == 2)
    }

    /// The store opened while the app was already in the background, so no change of the phase comes.
    @Test func windowThatAppearsInTheBackground_hasABackgroundTask() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.background, makeService(file: file))
        #expect(backgroundTasks.events == [.begin("Save and refresh")])
        try await set(phase, .active)
        #expect(backgroundTasks.running == 0)
        #expect(backgroundTasks.wrongEnds == 0)
    }
}
