import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The store that stays at the old place for some days after the move into the App Group (ADR 0025). What
/// exactly is removed is in `OldStoreRemovalTests`.
extension DeleteAllDataTests {

    // MARK: - When, and what the user hears

    @Test(arguments: DeleteAllData.Scope.allCases)
    func run_removesTheOldStore_onlyAfterTheSave(_ scope: DeleteAllData.Scope) async throws {
        var fx = try makeFixture()
        defer { fx.folders.remove() }
        var removals = 0, removalsAtSave: Int?, savesAtRemoval: Int?, drinksAtRemoval: Int?
        let (container, saved) = (fx.container, fx.saved)
        fx.removeOldStore = {
            removals += 1
            savesAtRemoval = saved.count
            drinksAtRemoval = (try? counts(in: container))?.events
            return true
        }

        let outcome = await fx.run(scope) { context in
            removalsAtSave = removals
            try context.save()
        }

        #expect(outcome == Self.complete)
        #expect(removalsAtSave == 0)
        #expect(savesAtRemoval == 1)
        #expect(drinksAtRemoval == 0)
        #expect(removals == 1)
    }

    /// `flush`: the save of earlier changes, before anything is deleted.
    @Test(arguments: DeleteAllData.Scope.allCases, ["flush", "delete"])
    func run_keepsTheOldStore_whenTheSaveThrows(_ scope: DeleteAllData.Scope, save: String) async throws {
        var fx = try makeFixture()
        defer { fx.folders.remove() }
        var removals = 0
        fx.removeOldStore = { removals += 1; return true }
        if save == "flush" {
            fx.context.insert(ConsumptionEvent(volumeMl: 330, abv: 0.04, category: .beer, icon: "🍺"))
        }

        #expect(await fx.run(scope, save: { _ in throw SaveFailure() }) == .storeFailed)
        #expect(removals == 0)
    }

    @Test(arguments: DeleteAllData.Scope.allCases)
    func run_reportsCopiesRemain_whenTheOldStoreStays(_ scope: DeleteAllData.Scope) async throws {
        var fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.removeOldStore = { false }

        #expect(await fx.run(scope) == .deleted(healthRemovalIncomplete: false, copiesRemain: true))
        #expect(!fx.folders.exists(fx.folders.recovery), "One failure does not keep the others")
        #expect(!fx.folders.exists(fx.folders.backup))
        #expect(fx.folders.temporaryNames.isEmpty)
    }

    @Test func run_removesTheOldStore_alsoWhenAnotherFolderStays() async throws {
        var fx = try makeFixture()
        defer { fx.folders.remove() }
        var removals = 0
        fx.removeOldStore = { removals += 1; return true }
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o555], ofItemAtPath: fx.folders.recovery.appendingPathComponent("copy").path
        )

        #expect(await fx.run() == .deleted(healthRemovalIncomplete: false, copiesRemain: true))
        #expect(removals == 1)
    }

    /// The removal writes down what the user wants. A process that ends before that leaves the whole history
    /// at the old place, so no other step comes first.
    @Test func run_removesTheOldStore_beforeEveryOtherCopy() async throws {
        var fx = try makeFixture()
        defer { fx.folders.remove() }
        let (folders, before) = (fx.folders, fx.folders.temporaryNames)
        var isUntouched: Bool?
        fx.removeOldStore = {
            isUntouched = folders.exists(folders.recovery) && folders.exists(folders.backup)
                && folders.temporaryNames.sorted() == before.sorted()
            return true
        }

        #expect(await fx.run() == Self.complete)
        #expect(!before.isEmpty)
        #expect(isUntouched == true)
    }

    // MARK: - Whole launches

    /// The delete as Settings runs it, on the store that this launch has open.
    private static func delete(
        _ scope: DeleteAllData.Scope, _ container: ModelContainer, _ fixture: LaunchFixture
    ) async -> DeleteAllData.Outcome {
        await DeleteAllData.run(
            scope, in: container.mainContext, healthService: nil, recoveryRoot: fixture.recoveryRoot,
            backupRoot: fixture.backupRoot, tempRoot: fixture.root.appending(path: "tmp"),
            removeOldStore: { fixture.removal(live: container.onlyStoreURL).run() },
            suspendRecovery: {}, resetOnboarding: {}
        )
    }

    @Test(arguments: DeleteAllData.Scope.allCases)
    func run_afterTheMove_leavesNoDrinkAnywhere(_ scope: DeleteAllData.Scope) async throws {
        try await LaunchFixture.with { fixture in
            try FileManager.default.createDirectory(at: fixture.root.appending(path: "tmp"), withIntermediateDirectories: true)
            try fixture.seed(.v6, at: fixture.oldStoreURL)
            var outcome: DeleteAllData.Outcome?
            let launch = try await fixture.launch { container in
                let old = try fixture.oldFiles()
                #expect(old.count >= 1)
                outcome = await Self.delete(scope, container, fixture)
            }

            #expect(launch.storeURL == fixture.location.storeURL)
            #expect(outcome == Self.complete)
            #expect(launch.drinks == 0)
            #expect(try fixture.names(in: fixture.app) == ["store-move.json"])
            #expect(try fixture.names(in: fixture.group) == ["Store", "store-ready.json", "store.lock"])

            let next = try await fixture.launch()
            #expect(next.storeURL == fixture.location.storeURL)
            #expect(next.drinks == 0)
            #expect(try fixture.names(in: fixture.app) == ["store-move.json"], "no recovered copy, no old store")
        }
    }

    /// The move did not work, so the files at the old place are the store that the app has open.
    @Test(arguments: DeleteAllData.Scope.allCases)
    func run_withTheStoreAtTheOldPlace_keepsItsFiles(_ scope: DeleteAllData.Scope) async throws {
        try await LaunchFixture.with { fixture in
            try FileManager.default.createDirectory(at: fixture.root.appending(path: "tmp"), withIntermediateDirectories: true)
            _ = try await StoreMoveEndToEndTests.openOnceAtTheOldPlace(fixture)
            let state = try Data(contentsOf: StoreStateFile.url(forStore: fixture.oldStoreURL))
            var outcome: DeleteAllData.Outcome?
            var launch: LaunchFixture.Launch?
            try await fixture.whileAWidgetReads {
                launch = try await fixture.launch { container in
                    try fixture.write("half", to: fixture.incoming.appending(path: "default.store"))
                    outcome = await Self.delete(scope, container, fixture)
                    #expect(fixture.exists(fixture.oldStoreURL))
                    try fixture.addDrink(container)
                }
            }

            #expect(launch?.storeURL == fixture.oldStoreURL)
            #expect(outcome == Self.complete)
            #expect(launch?.drinks == 1)
            #expect(try Data(contentsOf: StoreStateFile.url(forStore: fixture.oldStoreURL)) == state)
            #expect(!fixture.exists(fixture.incoming))

            let next = try await fixture.launch()
            #expect(next.storeURL == fixture.location.storeURL)
            #expect(next.drinks == 1, "the drink logged after the delete moves, and no other one")
        }
    }
}
