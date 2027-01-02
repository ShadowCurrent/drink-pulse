import Foundation
import Synchronization
@testable import drinkpulse

/// How often each outcome came. Not a list of all: a failed expectation prints its values, and a reader that
/// fails at once can come back millions of times.
struct OutcomeCounts {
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
final class ReaderThreads: Sendable {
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

    var outcomes: OutcomeCounts { counts.withLock { $0 } }

    /// Repeats `step` until `outcome` came once more than now; false at `end`.
    func waitForOne(
        _ outcome: Outcome, until end: ContinuousClock.Instant, repeating step: () throws -> Void
    ) rethrows -> Bool {
        let before = outcomes[outcome]
        while outcomes[outcome] == before {
            guard .now < end else { return false }
            try step()
            Thread.sleep(forTimeInterval: 0.002)
        }
        return true
    }

    func waitForOne(_ outcome: Outcome, until end: ContinuousClock.Instant) -> Bool {
        waitForOne(outcome, until: end) {}
    }

    func stop() -> OutcomeCounts {
        isStopped.store(true, ordering: .relaxed)
        group.wait()
        return outcomes
    }

    static func run(
        _ count: Int, _ read: @escaping @Sendable () -> Outcome, during body: (ReaderThreads) throws -> Void
    ) throws -> OutcomeCounts {
        let threads = ReaderThreads(count, read)
        let result = Result { try autoreleasepool { try body(threads) } }
        let counts = threads.stop()
        try result.get()
        return counts
    }
}
