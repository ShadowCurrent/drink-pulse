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

    /// A reload in the background has no delay, and it must still not come between the steps of a delete.
    @Test func deleteData_inTheBackground_reloadsTheStoreWidget_onlyAfterItsLastStep() async throws {
        defer {
            closeWindows()
            // It holds the context, which must not outlive the container of this test.
            storeReloader.onReload = {}
        }
        let phase = try await showWindow(.active, makeService(file: file))
        context.insert(Self.drink(at: now))
        try context.save()
        try await set(phase, .background)
        let folder = FileManager.default.temporaryDirectory.appending(path: "widget-delete-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let before = storeReloader.reloads
        var isFinished = false
        var seen: [Bool] = []
        storeReloader.onReload = { [context] in
            let drinks = try? context.fetchCount(FetchDescriptor<ConsumptionEvent>())
            seen.append(isFinished && drinks == 0)
        }
        let outcome = await DeleteAllData.run(
            .everything, in: context, healthService: nil, recoveryRoot: folder.appending(path: "recovered"),
            backupRoot: folder.appending(path: "backups"), tempRoot: folder,
            removeOldStore: { true }, suspendRecovery: {}, resetOnboarding: {}, reloadWidgets: { isFinished = true }
        )
        try await settle()
        #expect(outcome == .deleted(healthRemovalIncomplete: false, copiesRemain: false))
        #expect(storeReloader.reloads > before)
        #expect(!seen.contains(false))
    }
}
