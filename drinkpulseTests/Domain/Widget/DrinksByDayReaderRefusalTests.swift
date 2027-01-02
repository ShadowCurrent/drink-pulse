import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Reads that end with "open the app". None of them may change or create a file.
struct DrinksByDayReaderRefusalTests {
    private typealias Fixture = WidgetStoreFixture

    private static let drinks = (1...6).map { StoredDrink(date: DrinkStatisticsFixture.date(2026, 12, $0)) }

    /// Two drinks per batch and short waits.
    private static func reader(_ fixture: Fixture) -> DrinksByDayReader {
        var reader = fixture.reader
        reader.batchSize = 2
        reader.lockTimeout = .milliseconds(120)
        return reader
    }

    private func expectRefusal(
        _ reason: DrinksByDayReader.Reason, in fixture: Fixture, _ reader: DrinksByDayReader? = nil,
        isCancelled: () -> Bool = { false }, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let before = try fixture.snapshot()
        let outcome = fixture.read(using: reader ?? Self.reader(fixture), isCancelled: isCancelled)
        #expect(outcome == .openApp(reason), sourceLocation: sourceLocation)
        #expect(try fixture.changes(since: before) == [], "a file is new, gone or changed", sourceLocation: sourceLocation)
    }

    // MARK: - Marker

    @Test func withoutAMarker() throws {
        try Fixture.with(Self.drinks) { fixture in
            try StoreReadyMarker.remove(at: fixture.location.markerURL)
            try expectRefusal(.notReady, in: fixture)
        }
    }

    @Test(arguments: ["SchemaV6", "SchemaV99"]) func withAnotherSchema(name: String) throws {
        try Fixture.with(Self.drinks) { fixture in
            try StoreReadyMarker(schema: name).write(to: fixture.location.markerURL)
            try expectRefusal(.otherSchema, in: fixture)
        }
    }

    /// The app takes the lock and removes the marker while the reader waits for the lock.
    @Test func whenTheMarkerGoes_duringTheWaitForTheLock() throws {
        try Fixture.with(Self.drinks) { fixture in
            var wasAsked = false
            let outcome = fixture.read(using: Self.reader(fixture), isCancelled: {
                if !wasAsked { #expect(throws: Never.self) { try StoreReadyMarker.remove(at: fixture.location.markerURL) } }
                wasAsked = true
                return false
            })
            #expect(wasAsked)
            #expect(outcome == .openApp(.notReady))
        }
    }

    // MARK: - Lock

    @Test func whileTheAppHoldsTheLock() throws {
        try Fixture.with(Self.drinks) { fixture in
            let lock = try StoreLock.tryAcquire(.exclusive, at: fixture.location.lockURL, creating: false)
            defer { lock.release() }
            let start = ContinuousClock.now
            try expectRefusal(.lockBusy, in: fixture)
            #expect(.now - start >= .milliseconds(120))
        }
    }

    @Test func withoutALockFile() throws {
        try Fixture.with(Self.drinks) { fixture in
            try FileManager.default.removeItem(at: fixture.location.lockURL)
            try expectRefusal(.lockFailed, in: fixture)
        }
    }

    @Test func theDefaults_areThoseOfThePlan() throws {
        try Fixture.with([]) { fixture in
            #expect(fixture.reader.batchSize == 500)
            #expect(fixture.reader.lockTimeout == .seconds(1))
            #expect(fixture.reader.timeLimit == .seconds(10))
        }
    }

    // MARK: - Files

    @Test(arguments: ["", "-wal", "-shm"]) func withoutOneOfTheFiles(suffix: String) throws {
        try Fixture.with(Self.drinks) { fixture in
            try FileManager.default.removeItem(at: fixture.file(suffix))
            try expectRefusal(.filesMissing, in: fixture)
        }
    }

    @Test func withAFileThatIsNoStore() throws {
        try Fixture.with(Self.drinks) { fixture in
            try Data(repeating: 7, count: 8192).write(to: fixture.location.storeURL)
            let before = try fixture.snapshot()
            #expect(fixture.read() == .openApp(.readFailed))
            #expect(try fixture.changes(since: before, afterOpen: true) == [])
        }
    }

    // MARK: - Older store

    private static func withV6Store(marker: String, _ body: (Fixture) throws -> Void) throws {
        try Fixture.with([]) { fixture in
            for suffix in ["", "-wal", "-shm"] { try FileManager.default.removeItem(at: fixture.file(suffix)) }
            try autoreleasepool {
                let schema = Schema(SchemaV6.models)
                let container = try ModelContainer(
                    for: schema, configurations: [ModelConfiguration(schema: schema, url: fixture.location.storeURL)]
                )
                let context = ModelContext(container)
                context.insert(SchemaV6.ConsumptionEvent())
                try context.save()
            }
            try fixture.finishAsApp(schema: marker)
            try body(fixture)
        }
    }

    @Test func aV6Store_isNotOpened() throws {
        try Self.withV6Store(marker: "SchemaV6") { fixture in
            try expectRefusal(.otherSchema, in: fixture)
        }
    }

    /// Should the marker ever be wrong, SwiftData itself refuses the store, and nothing migrates it.
    @Test func aV6Store_isNotMigrated_evenWithAWrongMarker() throws {
        try Self.withV6Store(marker: StoreSchemaName.current) { fixture in
            let before = try fixture.snapshot()
            let digest = QuiescentStoreReader.digest(at: fixture.location.storeURL)
            #expect(digest != nil)
            #expect(fixture.read() == .openApp(.readFailed))
            #expect(try fixture.changes(since: before, afterOpen: true) == [])
            #expect(QuiescentStoreReader.digest(at: fixture.location.storeURL) == digest)
        }
    }

    // MARK: - Stopping

    @Test func whenCancelled_beforeTheLock() throws {
        try Fixture.with(Self.drinks) { fixture in
            try expectRefusal(.cancelled, in: fixture, isCancelled: { true })
        }
    }

    @Test func whenCancelled_whileWaitingForTheLock() throws {
        try Fixture.with(Self.drinks) { fixture in
            let lock = try StoreLock.tryAcquire(.exclusive, at: fixture.location.lockURL, creating: false)
            defer { lock.release() }
            var reader = fixture.reader
            reader.lockTimeout = .seconds(300)
            var calls = 0
            try expectRefusal(.cancelled, in: fixture, reader, isCancelled: { calls += 1; return calls > 2 })
        }
    }

    /// Everything before the sleep has to fit in, also on a busy Mac.
    private static let shortLimit = Duration.seconds(2)
    private static func sleepPastTheLimit() { Thread.sleep(forTimeInterval: 2.1) }

    /// The lock is held by then, and a store that is opened after the time of the widget ran out may keep it.
    @Test func whenCancelled_afterTheLock_doesNotOpenTheStore() throws {
        try Fixture.with(Self.drinks) { fixture in
            var calls = 0
            // Byte-identical, with the `-shm`, which changes with each open.
            try expectRefusal(.cancelled, in: fixture, isCancelled: { calls += 1; return calls > 1 })
            #expect(calls == 2)
        }
    }

    /// With the store open. The batches before it must not become a number, and the lock must be free again.
    @Test func whenCancelled_betweenTwoBatches() throws {
        try Fixture.with(Self.drinks) { fixture in
            let before = try fixture.snapshot()
            var calls = 0
            let outcome = fixture.read(using: Self.reader(fixture), isCancelled: { calls += 1; return calls > 3 })
            #expect(calls == 4, "the lock, the start, and before each of two batches")
            #expect(outcome == .openApp(.cancelled))
            #expect(try fixture.changes(since: before, afterOpen: true) == [])
            try StoreLock.tryAcquire(.exclusive, at: fixture.location.lockURL, creating: false).release()
        }
    }

    @Test func afterTheTimeLimit() throws {
        try Fixture.with(Self.drinks) { fixture in
            var reader = Self.reader(fixture)
            reader.timeLimit = Self.shortLimit
            var calls = 0
            let outcome = fixture.read(using: reader, isCancelled: {
                calls += 1
                if calls == 4 { Self.sleepPastTheLimit() }
                return false
            })
            #expect(calls == 4)
            #expect(outcome == .openApp(.tooSlow))
        }
    }

    /// The lock, the start, and four batches come before it.
    @Test(arguments: [DrinksByDayReader.Reason.cancelled, .tooSlow])
    func afterTheLastBatch(reason: DrinksByDayReader.Reason) throws {
        try Fixture.with(Self.drinks) { fixture in
            var reader = Self.reader(fixture)
            if reason == .tooSlow { reader.timeLimit = Self.shortLimit }
            var calls = 0
            let outcome = fixture.read(using: reader, isCancelled: {
                calls += 1
                guard calls == 7 else { return false }
                if reason == .tooSlow { Self.sleepPastTheLimit() }
                return reason == .cancelled
            })
            #expect(calls == 7)
            #expect(outcome == .openApp(reason))
        }
    }
}
