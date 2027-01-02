import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Reads while the app saves, migrates or waits for the lock.
@Suite(.serialized, .timeLimit(.minutes(2)))
struct DrinksByDayReaderParallelTests {
    private typealias Fixture = WidgetStoreFixture

    /// 25 drinks on each of 60 days, one portion each, and one more of 7 portions on the oldest day. Moving
    /// that one to today shifts all others by one place, so a read that mixes two states counts 7 portions
    /// twice or not at all, and one other drink not at all or twice. Every state of the store has 1507 portions.
    private static let total = DrinksByDayReader.Outcome.count(1507, on: 60)
    private static let oldest = DrinkStatisticsFixture.date(2026, 12, 18 - 59, 1)
    private static let newest = DrinkStatisticsFixture.date(2026, 12, 18, 19)

    private static func drinks() -> [StoredDrink] {
        let others = (0..<1500).map {
            StoredDrink(date: DrinkStatisticsFixture.date(2026, 12, 18 - $0 % 60, 12, $0 / 60))
        }
        return others + [StoredDrink(date: oldest, quantity: 7)]
    }

    /// The app in this process: one container, and saves that change the drink of 7 portions.
    private final class Writer {
        private let context: ModelContext
        private let drink: ConsumptionEvent

        init(_ container: ModelContainer) throws {
            context = ModelContext(container)
            drink = try #require(try context.fetch(FetchDescriptor(predicate: #Predicate { $0.quantity == 7 })).first)
        }

        func moveDrink() throws {
            drink.consumptionDate = drink.consumptionDate == oldest ? newest : oldest
            try context.save()
        }

        func save(deleting: Bool, inserting new: StoredDrink?) throws {
            if deleting { context.delete(drink) }
            if let new { context.insert(new.event) }
            try context.save()
        }
    }

    /// A wait ends much earlier; this only ends a test that would never get what it waits for.
    private static let patience = Duration.seconds(30)

    // MARK: - A save between two batches

    @Test func aSaveBetweenTwoBatches_isReadAgain() throws {
        try Fixture.with(Self.drinks()) { fixture in
            let writer = try Writer(fixture.openAsApp())
            var calls = 0
            let outcome = fixture.read(isCancelled: {
                calls += 1
                if calls == 4 { #expect(throws: Never.self) { try writer.moveDrink() } }
                return false
            })
            #expect(outcome == Self.total)
            #expect(calls == 1 + 2 * (1 + 4) + 1, "the lock, the start and four batches of two reads, and the end")
        }
    }

    /// Deletes the drink of 7 portions, adds one of 5, or both. Each moves the others by a place, so without
    /// the second read one of them would be left out or counted twice.
    @Test(arguments: [(true, false, 1500), (false, true, 1512), (true, true, 1505)])
    func drinksDeletedOrInserted_betweenTwoBatches_areReadAgain(deletes: Bool, inserts: Bool, total: Int) throws {
        try Fixture.with(Self.drinks()) { fixture in
            let writer = try Writer(fixture.openAsApp())
            let new = inserts ? StoredDrink(date: deletes ? Self.newest : Self.oldest, quantity: 5) : nil
            var calls = 0
            let outcome = fixture.read(isCancelled: {
                calls += 1
                if calls == 4 { #expect(throws: Never.self) { try writer.save(deleting: deletes, inserting: new) } }
                return false
            })
            #expect(outcome == .count(total, on: 60))
        }
    }

    /// At the start of each try the reader has no file of the store open, so a read that is cancelled there
    /// leaves the store closed.
    @Test func eachTry_asksBeforeItOpensTheStore() throws {
        try Fixture.with(Self.drinks()) { fixture in
            var calls = 0
            var stillOpen: [Int: [String]] = [:]
            let outcome = fixture.read(isCancelled: {
                calls += 1
                if calls == 2 || calls == 7 { stillOpen[calls] = Self.openStoreFiles(of: fixture) }
                if calls == 4 {
                    #expect(throws: Never.self) { try autoreleasepool { try Writer(fixture.openAsApp()).moveDrink() } }
                }
                return calls == 7
            })
            #expect(stillOpen == [2: [], 7: []])
            #expect(outcome == .openApp(.cancelled))
        }
    }

    /// Waits a moment, because SQLite may close its files shortly after the container is gone.
    private static func openStoreFiles(of fixture: Fixture) -> [String] {
        let end = ContinuousClock.now + .seconds(2)
        while true {
            let files = StoreHandles.openFiles(under: fixture.root).filter { !$0.hasSuffix("store.lock") }
            if files.isEmpty || .now > end { return files }
            Thread.sleep(forTimeInterval: 0.005)
        }
    }

    @Test func aSaveInEachRead_isNoNumber() throws {
        try Fixture.with(Self.drinks()) { fixture in
            let writer = try Writer(fixture.openAsApp())
            var calls = 0
            let outcome = fixture.read(isCancelled: {
                calls += 1
                if calls == 4 || calls == 9 { #expect(throws: Never.self) { try writer.moveDrink() } }
                return false
            })
            #expect(outcome == .openApp(.storeChanged))
        }
    }

    // MARK: - Many saves

    @Test func whileTheAppSaves_everyNumberIsRight() throws {
        try Fixture.with(Self.drinks()) { fixture in
            let outcomes = try ReaderThreads.run(2, { fixture.read() }, during: { threads in
                let writer = try Writer(fixture.openAsApp())
                // Saves without a break until a read gave up, then a break until a read got through.
                let end = ContinuousClock.now + Self.patience
                for round in 0..<10 {
                    let didGiveUp = try threads.waitForOne(.openApp(.storeChanged), until: end) {
                        try writer.moveDrink()
                    }
                    try #require(didGiveUp, "no read met the saves of round \(round)")
                    try #require(threads.waitForOne(Self.total, until: end), "no read after round \(round)")
                }
            })
            #expect(outcomes.others(than: [Self.total, .openApp(.storeChanged)]) == [], "a number from two states, or a failed read")
            #expect(fixture.read() == Self.total)
            #expect(StoreHandles.waitUntilClosed(under: fixture.root))
            #expect(QuiescentStoreReader.quickCheck(fixture.location.storeURL) == .ok)
        }
    }

    // MARK: - Migration

    /// 400 drinks in a V6 store, which the app migrates in a whole launch. The widget has the new build already.
    @MainActor
    @Test func whileTheAppMigrates_everyNumberIsRight() async throws {
        for _ in 0..<4 {
            try await LaunchFixture.with { fixture in
                fixture.openLockTimeout = .seconds(5)
                try FileManager.default.createDirectory(
                    at: fixture.location.storeFolder, withIntermediateDirectories: true)
                try autoreleasepool { try Self.writeV6Store(at: fixture.location.storeURL) }
                #expect(fixture.waitUntilClosed())
                try StoreReadyMarker(schema: "SchemaV6").write(to: fixture.location.markerURL)
                try StoreLock.tryAcquire(.exclusive, at: fixture.location.lockURL, creating: true).release()

                let threads = ReaderThreads(2) { [location = fixture.location] in
                    DrinksByDayReader(location: location).read(
                        .everything, now: Fixture.now, calendar: Fixture.calendar, isCancelled: { false })
                }
                defer { _ = threads.stop() }
                let end = ContinuousClock.now + Self.patience
                let didReadBefore = threads.waitForOne(.openApp(.otherSchema), until: end)
                #expect(didReadBefore, "no read came before the migration")
                let launch = try await fixture.launch(onOpened: { _ in
                    // The app stays open, as a real one does, until a read got through beside it.
                    let didReadBeside = threads.waitForOne(.count(400, on: 40), until: end)
                    #expect(didReadBeside, "no right number beside the open app")
                })
                let outcomes = threads.stop()

                #expect(launch.drinks == 400)
                #expect(outcomes.others(than: [
                    .count(400, on: 40), .openApp(.otherSchema), .openApp(.notReady), .openApp(.lockBusy),
                    .openApp(.storeChanged)
                ]) == [], "a wrong number or a failed read")
                #expect(QuiescentStoreReader.quickCheck(fixture.location.storeURL) == .ok)
            }
        }
    }

    private static func writeV6Store(at url: URL) throws {
        let schema = Schema(SchemaV6.models)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = ModelContext(container)
        for index in 0..<400 {
            let drink = SchemaV6.ConsumptionEvent()
            drink.uuid = UUID()
            drink.consumptionDate = DrinkStatisticsFixture.date(2026, 12, 18 - index % 40, 12, index / 40)
            drink.timeZoneIdentifier = "Europe/Warsaw"
            drink.volumeMl = 500
            drink.abv = 0.05
            context.insert(drink)
        }
        try context.save()
    }

    // MARK: - The order at the end

    /// The app may replace the files as soon as it has the lock, so the reader must have none of them open then.
    @Test func whenTheLockIsFree_theReaderHasClosedTheStore() throws {
        try Fixture.with(Self.drinks()) { fixture in
            var acquired = 0
            var openFiles: Set<String> = []
            let outcomes = try ReaderThreads.run(1, { fixture.read() }, during: { threads in
                let end = ContinuousClock.now + Self.patience
                while acquired < 20 || threads.outcomes[Self.total] < 20, .now < end {
                    // `try?`: a lock that a reader holds is the normal case here.
                    guard let lock = try? StoreLock.tryAcquire(.exclusive, at: fixture.location.lockURL, creating: false)
                    else { continue }
                    acquired += 1
                    openFiles.formUnion(StoreHandles.openFiles(under: fixture.root).filter { !$0.hasSuffix("store.lock") })
                    lock.release()
                    // Lets the reader take the lock again.
                    Thread.sleep(forTimeInterval: 0.02)
                }
            })
            #expect(acquired >= 20)
            #expect(outcomes[Self.total] >= 20)
            #expect(openFiles.isEmpty)
        }
    }
}
