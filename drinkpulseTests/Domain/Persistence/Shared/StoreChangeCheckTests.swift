import Foundation
import SwiftData
import Testing
@testable import drinkpulse

struct StoreChangeCheckTests {
    private typealias Fixture = WidgetStoreFixture

    private static let drink = StoredDrink(date: DrinkStatisticsFixture.date(2026, 12, 5))

    private static func save(_ container: ModelContainer) throws {
        let context = ModelContext(container)
        context.insert(drink.event)
        try context.save()
    }

    @Test func withoutASave_returnsTheValue() throws {
        try Fixture.with([Self.drink]) { fixture in
            let value = try StoreChangeCheck.unchanged(storeURL: fixture.location.storeURL) { 7 }
            #expect(value == 7)
        }
    }

    /// A save from before the check, still in the `-wal`, is no change.
    @Test func withASaveBefore_returnsTheValue() throws {
        try Fixture.with([]) { fixture in
            let container = try fixture.openAsApp()
            try Self.save(container)
            let value = try StoreChangeCheck.unchanged(storeURL: fixture.location.storeURL) { 7 }
            #expect(value == 7)
            withExtendedLifetime(container) {}
        }
    }

    @Test func withASaveDuringIt_isNil() throws {
        try Fixture.with([Self.drink]) { fixture in
            let container = try fixture.openAsApp()
            let value = try StoreChangeCheck.unchanged(storeURL: fixture.location.storeURL) {
                try Self.save(container)
                return 7
            }
            #expect(value == nil)
        }
    }

    @Test func anErrorOfTheBody_isPassedOn_andTheFileIsClosed() throws {
        try Fixture.with([Self.drink]) { fixture in
            #expect(throws: CancellationError.self) {
                try StoreChangeCheck.unchanged(storeURL: fixture.location.storeURL) { throw CancellationError() }
            }
            #expect(StoreHandles.openFiles(under: fixture.root).isEmpty)
        }
    }

    @Test func withoutAStore_throws_andCreatesNothing() throws {
        try Fixture.with([]) { fixture in
            let url = fixture.root.appending(path: "missing.store")
            let before = try fixture.snapshot()
            #expect(throws: StoreChangeCheck.Failure.self) { try StoreChangeCheck.unchanged(storeURL: url) { 7 } }
            #expect(try fixture.changes(since: before) == [])
        }
    }

    @Test func withAFileThatIsNoStore_throws() throws {
        try Fixture.with([]) { fixture in
            let url = fixture.root.appending(path: "other.store")
            try Data(repeating: 7, count: 8192).write(to: url)
            #expect(throws: StoreChangeCheck.Failure.self) { try StoreChangeCheck.unchanged(storeURL: url) { 7 } }
        }
    }
}
