import Foundation
import SwiftData
import Synchronization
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

    /// The app in this process: one container, and a save that moves the drink of 7 portions.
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
    }

    // MARK: - A save between two batches

    @Test func aSaveBetweenTwoBatches_isReadAgain() throws {
        try Fixture.with(Self.drinks()) { fixture in
            let writer = try Writer(fixture.openAsApp())
            var calls = 0
            let outcome = fixture.read(isCancelled: {
                calls += 1
                if calls == 3 { #expect(throws: Never.self) { try writer.moveDrink() } }
                return false
            })
            #expect(outcome == Self.total)
            #expect(calls == 1 + 4 + 4, "the lock, and four batches for each of two reads")
        }
    }

    @Test func aSaveInEachRead_isNoNumber() throws {
        try Fixture.with(Self.drinks()) { fixture in
            let writer = try Writer(fixture.openAsApp())
            var calls = 0
            let outcome = fixture.read(isCancelled: {
                calls += 1
                if calls == 3 || calls == 7 { #expect(throws: Never.self) { try writer.moveDrink() } }
                return false
            })
            #expect(outcome == .openApp(.storeChanged))
        }
    }

    // MARK: - Many saves

    @Test func whileTheAppSaves_everyNumberIsRight() throws {
        try Fixture.with(Self.drinks()) { fixture in
            let outcomes = try ReaderThreads.run(2, { fixture.read() }, during: {
                let writer = try Writer(fixture.openAsApp())
                for save in 0..<200 {
                    try writer.moveDrink()
                    // Some saves follow at once and some leave time for a whole read.
                    Thread.sleep(forTimeInterval: save % 10 == 0 ? 0.15 : 0.002)
                }
            })
            #expect(outcomes.others(than: [Self.total, .openApp(.storeChanged)]) == [], "a number from two states, or a failed read")
            #expect(outcomes[Self.total] > 20)
            #expect(outcomes[.openApp(.storeChanged)] > 0, "the saves never met a read")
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
                let launch = try await fixture.launch(onOpened: { _ in
                    // The app stays open for a moment, as a real one does, so that reads meet the open store.
                    try await Task.sleep(for: .milliseconds(150))
                })
                let outcomes = threads.stop()

                #expect(launch.drinks == 400)
                #expect(outcomes[.count(400, on: 40)] > 0)
                #expect(outcomes[.openApp(.otherSchema)] > 0, "no read came before the migration")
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
            let outcomes = try ReaderThreads.run(1, { fixture.read() }, during: {
                let deadline = ContinuousClock.now + .seconds(5)
                while acquired < 60, .now < deadline {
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
            #expect(acquired > 20)
            #expect(outcomes[Self.total] > 20)
            #expect(openFiles.isEmpty)
        }
    }
}

/// How often each outcome came. Not a list of all: a failed expectation prints its values, and a reader that
/// fails at once can come back millions of times.
private struct OutcomeCounts {
    private(set) var all: [(outcome: DrinksByDayReader.Outcome, count: Int)] = []

    mutating func add(_ outcome: DrinksByDayReader.Outcome) {
        if let index = all.firstIndex(where: { $0.outcome == outcome }) {
            all[index].count += 1
        } else {
            all.append((outcome, 1))
        }
    }

    subscript(_ outcome: DrinksByDayReader.Outcome) -> Int { all.first { $0.outcome == outcome }?.count ?? 0 }

    func others(than expected: [DrinksByDayReader.Outcome]) -> [DrinksByDayReader.Outcome] {
        all.map(\.outcome).filter { !expected.contains($0) }
    }
}

/// Reads again and again on threads of their own, as widgets do in their process. Stops by itself after
/// `maxReads` of each thread.
private final class ReaderThreads: Sendable {
    typealias Outcome = DrinksByDayReader.Outcome

    private static let maxReads = 5_000
    private let counts = Mutex(OutcomeCounts())
    private let isStopped = Atomic(false)
    private let group = DispatchGroup()

    init(_ count: Int, _ read: @escaping @Sendable () -> Outcome) {
        for _ in 0..<count {
            DispatchQueue.global().async(group: group) { [self] in
                for _ in 0..<Self.maxReads where !isStopped.load(ordering: .relaxed) {
                    let outcome = autoreleasepool { read() }
                    counts.withLock { $0.add(outcome) }
                    // A read that refuses at once would otherwise only spin.
                    Thread.sleep(forTimeInterval: 0.002)
                }
            }
        }
    }

    func stop() -> OutcomeCounts {
        isStopped.store(true, ordering: .relaxed)
        group.wait()
        return counts.withLock { $0 }
    }

    static func run(
        _ count: Int, _ read: @escaping @Sendable () -> Outcome, during body: () throws -> Void
    ) throws -> OutcomeCounts {
        let threads = ReaderThreads(count, read)
        let result = Result { try autoreleasepool { try body() } }
        let counts = threads.stop()
        try result.get()
        return counts
    }
}
