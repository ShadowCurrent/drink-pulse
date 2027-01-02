import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import drinkpulse

/// When the widget that reads the store itself is reloaded.
extension WidgetSummaryRefreshTests {
    @Test func launch_andEachActivation_reloadTheStoreWidgetOnce() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        #expect(storeReloader.reloads == 1)
        try await set(phase, .inactive)
        try await set(phase, .background)
        #expect(storeReloader.reloads == 1, "nothing was saved")
        try await set(phase, .active)
        #expect(storeReloader.reloads == 2)
    }

    /// While the app is open nobody sees the widget.
    @Test func save_reloadsTheStoreWidget_onlyInTheBackground() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        context.insert(Self.drink(at: now))
        try context.save()
        try await settle()
        #expect(storeReloader.reloads == 1)
        try await set(phase, .inactive)
        #expect(storeReloader.reloads == 1)
        try await set(phase, .background)
        #expect(storeReloader.reloads == 2)
        #expect(backgroundTasks.running == 1, "the reload came inside the background time")
    }

    /// The automatic save comes after the scene is in the background, and the widget reads only what is saved.
    @Test func lateSave_inTheBackground_reloadsTheStoreWidget() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        context.insert(Self.drink(at: now))
        try await set(phase, .background)
        #expect(storeReloader.reloads == 1, "nothing is saved yet")
        try context.save()
        try await settle()
        #expect(storeReloader.reloads == 2)
    }

    /// An import and the recovery can save in a context of their own, also on another thread.
    @Test func save_ofAnotherContext_reloadsTheStoreWidget() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        let (container, date) = (context.container, now)
        try await Task.detached {
            let other = ModelContext(container)
            other.insert(Self.drink(at: date))
            try other.save()
        }.value
        try await set(phase, .background)
        #expect(storeReloader.reloads == 2)
    }

    /// The Today widget has its own file and is not reloaded more often because of the other one.
    @Test func save_withoutAChangeForToday_reloadsOnlyTheStoreWidget() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        context.insert(DrinkTemplate.previewBeer)
        try context.save()
        try await set(phase, .background)
        #expect(reloader.reloads == 1)
        #expect(storeReloader.reloads == 2)
    }
}
