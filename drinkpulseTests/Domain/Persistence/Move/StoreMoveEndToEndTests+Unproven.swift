import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Whole launches in which nothing proves that the new store has everything of the old one: the receipt or
/// the comparison is missing, and one of the two stores was used in between.
extension StoreMoveEndToEndTests {
    enum MissingReceipt: CaseIterable { case killedAfterTheRename, notWritten }
    enum Change: CaseIterable { case editedDrink, newDrink }

    private static let editedVolume = 987.0

    /// An older build changed the old store before there was a receipt. An edited drink leaves all numbers
    /// equal, so only the bytes show it.
    @Test(arguments: MissingReceipt.allCases, Change.allCases)
    func test_changeByAnOlderBuildBeforeTheReceipt_isInARecoveredCopy(missing: MissingReceipt, change: Change) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            fixture.setTime(0)
            try await Self.moveWithoutAReceipt(fixture, missing)
            #expect(fixture.exists(fixture.location.storeURL))
            #expect(!fixture.exists(fixture.location.receiptURL))

            let older = try await fixture.launch(hasAppGroup: false, onOpened: { container in
                switch change {
                case .editedDrink: try Self.editADrink(container)
                case .newDrink: try fixture.addDrink(container)
                }
            })
            #expect(older.storeURL == fixture.oldStoreURL)

            for seconds in [0, LaunchFixture.threeDays, LaunchFixture.threeDays, LaunchFixture.threeDays] {
                fixture.setTime(seconds)
                let launch = try await fixture.launch()
                #expect(launch.storeURL == fixture.location.storeURL)
                #expect(launch.drinks == 2)
            }
            #expect(try fixture.oldFiles().isEmpty)
            #expect(fixture.receipt?.origin == .moved)
            #expect(fixture.receipt?.confirmedAt == nil)
            let drinks = try Self.recordsOfTheCopy(fixture).events
            #expect(drinks.count == (change == .newDrink ? 3 : 2))
            #expect(drinks.contains { $0.volumeMl == Self.editedVolume } == (change == .editedDrink))
        }
    }

    /// The open lost a drink, the result was not saved, and the user logged another drink. The numbers are
    /// equal again, and the lost drink is only in the old store.
    @Test func test_comparisonNotSaved_isNotMadeUpFor_afterTheStoreWasUsed() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            fixture.setTime(0)
            var writes = 0
            fixture.write = { data, url in
                if url == fixture.location.receiptURL {
                    writes += 1
                    if writes > 1 { throw Injected() }
                }
                try data.write(to: url, options: .atomic)
            }
            fixture.aroundOpen = Self.losingADrink
            let first = try await fixture.launch(onOpened: fixture.addDrink)
            #expect(first.drinks == 2)
            #expect(fixture.receipt != nil && fixture.receipt?.comparison == nil)

            fixture.write = { try $0.write(to: $1, options: .atomic) }
            fixture.aroundOpen = { try $0() }
            for launch in 1...4 {
                fixture.setTime(LaunchFixture.threeDays * Double(launch))
                _ = try await fixture.launch()
                #expect(fixture.receipt?.comparison == .unreadable)
                #expect(fixture.exists(fixture.oldStoreURL))
            }
        }
    }

    // MARK: - Steps

    private static func moveWithoutAReceipt(_ fixture: LaunchFixture, _ missing: MissingReceipt) async throws {
        switch missing {
        case .killedAfterTheRename:
            let all = try await stops { try $0.seed(.v7, at: $0.oldStoreURL) }
            let stop = try #require(all.first { $0.operation.kind == .move && $0.moment == .after })
            let recorder = MoveRecorder(stop: stop)
            try await launch(fixture, recorder)
            #expect(recorder.isStopped)
        case .notWritten:
            fixture.write = { data, url in
                if url == fixture.location.receiptURL { throw Injected() }
                try data.write(to: url, options: .atomic)
            }
            _ = try await fixture.launch()
            fixture.write = { try $0.write(to: $1, options: .atomic) }
        }
    }

    private static func editADrink(_ container: ModelContainer) throws {
        let drink = try #require(try container.mainContext.fetch(FetchDescriptor<ConsumptionEvent>()).first)
        drink.volumeMl = editedVolume
        drink.touch()
        try container.mainContext.save()
    }

    static func losingADrink(_ open: () throws -> ModelContainer) throws -> ModelContainer {
        let container = try open()
        let drink = try #require(try container.mainContext.fetch(FetchDescriptor<ConsumptionEvent>()).first)
        container.mainContext.delete(drink)
        try container.mainContext.save()
        return container
    }

    /// As the card on Today reads the only recovered copy.
    static func recordsOfTheCopy(_ fixture: LaunchFixture) throws -> RecoveredRecords {
        let catalog = RecoveredCopyCatalog(root: fixture.recoveryRoot)
        let entry = try #require(catalog.entries().first)
        #expect(catalog.entries().count == 1)
        let scratch = fixture.root.appending(path: "tmp", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        return try RecoveredCopyReader.read(
            storeURL: try catalog.storeURL(for: entry.id), scratchRoot: scratch, available: nil
        )
    }
}
