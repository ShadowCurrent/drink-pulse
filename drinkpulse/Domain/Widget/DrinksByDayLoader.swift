import Foundation
import Synchronization

/// Runs the blocking read of `DrinksByDayReader` while the system keeps the process awake. A process that is
/// suspended while it holds the lock in the App Group is ended (ADR 0025, decision 15).
///
/// Apple source (Xcode DocumentationSearch, 2027-01-02), Foundation, iOS 8.2+:
/// `ProcessInfo.performExpiringActivity(withReason:using:)`. The system calls the block on a concurrent queue, and
/// once more with `expired == true` when the time is up. It calls it only with `true` when it allows no time.
nonisolated enum DrinksByDayLoader {
    typealias Activity = @Sendable (_ reason: String, _ block: @escaping @Sendable (_ expired: Bool) -> Void) -> Void

    static let systemActivity: Activity = { ProcessInfo.processInfo.performExpiringActivity(withReason: $0, using: $1) }

    /// `location` is nil without an App Group.
    static func load(
        _ choice: DrinksByDayChoice, from location: StoreLocation?, now: Date, calendar: Calendar
    ) async -> DrinksByDayReader.Outcome {
        guard let location else { return .openApp(.notReady) }
        let reader = DrinksByDayReader(location: location)
        return await load { reader.read(choice, now: now, calendar: calendar, isCancelled: $0) }
    }

    /// `pause`: before the second read, when the app saved during the first.
    static func load(
        pause: Duration = .seconds(1), activity: Activity = systemActivity, read: @escaping ExpiringRead.Read
    ) async -> DrinksByDayReader.Outcome {
        await withCheckedContinuation { continuation in
            let expiringRead = ExpiringRead(pause: pause, read: read) { continuation.resume(returning: $0) }
            activity("Drinks by Day") { expiringRead.run(expired: $0) }
        }
    }
}

/// One read for one activity, with exactly one answer in every order of the calls of the system.
nonisolated final class ExpiringRead: Sendable {
    typealias Read = @Sendable (_ isCancelled: () -> Bool) -> DrinksByDayReader.Outcome

    private struct State {
        var isExpired = false
        var phase = Phase.waiting
    }

    private enum Phase { case waiting, reading, done }

    private let state = Mutex(State())
    /// Entered while the store is read.
    private let reading = DispatchGroup()
    private let read: Read
    private let pause: Duration
    private let answer: @Sendable (DrinksByDayReader.Outcome) -> Void

    init(pause: Duration, read: @escaping Read, answer: @escaping @Sendable (DrinksByDayReader.Outcome) -> Void) {
        self.pause = pause
        self.read = read
        self.answer = answer
    }

    /// The block of the activity. It blocks its thread, and returns only when nothing reads any more: after
    /// that the system may suspend the process.
    func run(expired: Bool) {
        if expired { expire() } else { start() }
    }

    private func start() {
        let isFirst = state.withLock { state in
            guard state.phase == .waiting else { return false }
            state.phase = .reading
            reading.enter()
            return true
        }
        guard isFirst else { return }
        let outcome = readTwiceAtMost()
        state.withLock { $0.phase = .done }
        reading.leave()
        answer(outcome)
    }

    private func expire() {
        let neverStarted = state.withLock { state in
            state.isExpired = true
            guard state.phase == .waiting else { return false }
            state.phase = .done
            return true
        }
        if neverStarted { answer(.openApp(.cancelled)) } else { reading.wait() }
    }

    private var isExpired: Bool { state.withLock { $0.isExpired } }

    /// The user may be logging right now, and "Open DrinkPulse" would be wrong a moment later.
    private func readTwiceAtMost() -> DrinksByDayReader.Outcome {
        let first = read { isExpired }
        guard first == .openApp(.storeChanged) else { return first }
        let end = ContinuousClock.now + pause
        while ContinuousClock.now < end {
            guard !isExpired else { return .openApp(.cancelled) }
            Thread.sleep(forTimeInterval: 0.02)
        }
        return read { isExpired }
    }
}
