import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Phase 15 review: the first migration (V1 to V2) gives every row one shared uuid until its
/// `didMigrate` saves. `RecordDeduplicator.sweep`, run by `ShellStartup`, keeps one row per uuid,
/// so a live store that stopped in between must not reach it with shared uuids. Real files, the
/// real plan, synthetic drinks.
@MainActor
struct InterruptedFirstMigrationSweepTests {

    private static let buildA = StoreOpenCoordinatorEndToEndTests.buildA
    private static let buildB = StoreOpenCoordinatorEndToEndTests.buildB
    private static let seededDrinks = 2

    private struct Counts: Equatable {
        var beforeSweep = 0
        var uuidsBeforeSweep = 0
        var afterSweep = 0
    }

    /// One app launch with the shipped plan, up to and including the startup sweep.
    private func launchAndSweep(_ store: E2EStore, build: BuildIdentity) throws -> Counts {
        var counts = Counts()
        store.onOpened = { container in
            let context = container.mainContext
            let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
            counts.beforeSweep = events.count
            counts.uuidsBeforeSweep = Set(events.map(\.uuid)).count
            ShellStartup.run(context: context)
            try context.save()
            counts.afterSweep = try context.fetchCount(FetchDescriptor<ConsumptionEvent>())
        }
        defer { store.onOpened = { _ in } }
        let result = store.launch(plan: MigrationPlan.self, build: build)
        try #require(result.error == nil, "the store did not open")
        if let hookError = result.hookError { throw hookError }
        return counts
    }

    /// Stops the first migration and returns the disk as a killed process leaves it.
    private func killedImage(of store: E2EStore) throws -> E2EStore {
        _ = try MigrationFixtures.seedV1Store(at: store.storeURL)
        let stopped = store.launch(plan: KilledFirstMigrationPlan.self, build: Self.buildA)
        try #require(stopped.openError != nil, "the first migration did not stop")
        let image = E2EStore(
            directory: store.directory.appendingPathComponent(KilledProcessImage.folderName, isDirectory: true)
        )
        try #require(FileManager.default.fileExists(atPath: image.storeURL.path), "no image of the killed process")
        return image
    }

    // MARK: - The step fails

    @Test func stepFails_rollbackRestoresTheStore_everyDrinkSurvivesTheSweep() throws {
        try E2EStore.with { store in
            _ = try killedImage(of: store)
            let restored = store.launch(plan: MigrationPlan.self, build: Self.buildA)
            #expect(restored.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))

            let counts = try launchAndSweep(store, build: Self.buildB)
            #expect(counts == Counts(
                beforeSweep: Self.seededDrinks, uuidsBeforeSweep: Self.seededDrinks, afterSweep: Self.seededDrinks
            ))
        }
    }

    // MARK: - The process is killed

    @Test func processKilled_nextLaunch_everyDrinkSurvivesTheSweep() throws {
        try E2EStore.with { store in
            let image = try killedImage(of: store)
            try #require(image.loadState()?.journal?.phase == .opening)
            try #require(image.folders(in: image.backupRoot).count == 1)

            let counts = try launchAndSweep(image, build: Self.buildA)
            #expect(counts.beforeSweep == Self.seededDrinks)
            #expect(counts.uuidsBeforeSweep == Self.seededDrinks, "the half-migrated store was opened")
            #expect(counts.afterSweep == Self.seededDrinks, "the sweep deleted drinks: \(counts)")
        }
    }

    // MARK: - Killed before Phase 14: no journal and no backup

    @Test func killedByAnOlderBuild_withoutJournal_everyDrinkSurvivesTheSweep() throws {
        try E2EStore.with { store in
            let image = try killedImage(of: store)
            try FileManager.default.removeItem(at: StoreStateFile.url(forStore: image.storeURL))
            try FileManager.default.removeItem(at: image.backupRoot)

            let counts = try launchAndSweep(image, build: Self.buildB)
            #expect(counts.beforeSweep == Self.seededDrinks)
            #expect(counts.afterSweep == Self.seededDrinks, "the sweep deleted drinks: \(counts)")
        }
    }
}
