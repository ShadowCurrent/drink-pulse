import Foundation
import Synchronization
import Testing
@testable import drinkpulse

/// The read inside an activity of the system. A fake activity calls in every order that Apple documents, and in
/// some that it does not exclude. Every wait has an end, so a failure cannot hang the run.
@Suite(.timeLimit(.minutes(1)))
struct DrinksByDayLoaderTests {
    private typealias Outcome = DrinksByDayReader.Outcome
    private static let number = Outcome.count(18, on: 12)

    /// Notes what one read was asked and answered.
    private final class Record: Sendable {
        private let state = Mutex((reads: 0, isReading: false, answers: [Outcome]()))

        var reads: Int { state.withLock { $0.reads } }
        var isReading: Bool { state.withLock { $0.isReading } }
        var answers: [Outcome] { state.withLock { $0.answers } }

        func answer(_ outcome: Outcome) { state.withLock { $0.answers.append(outcome) } }

        /// `body` gets the number of the read, from 1.
        func read(_ body: (Int) -> Outcome) -> Outcome {
            let number = state.withLock { state in
                state.reads += 1
                state.isReading = true
                return state.reads
            }
            defer { state.withLock { $0.isReading = false } }
            return body(number)
        }
    }

    private static func expiringRead(
        _ record: Record, pause: Duration = .milliseconds(1),
        _ body: @escaping @Sendable (Int, () -> Bool) -> Outcome = { _, _ in number }
    ) -> ExpiringRead {
        ExpiringRead(pause: pause) { isCancelled in
            record.read { body($0, isCancelled) }
        } answer: { record.answer($0) }
    }

    /// False when it did not happen within 10 s.
    private static func wait(until isTrue: () -> Bool) -> Bool {
        let end = ContinuousClock.now + .seconds(10)
        while !isTrue() {
            guard .now < end else { return false }
            Thread.sleep(forTimeInterval: 0.002)
        }
        return true
    }

    // MARK: - Order of the calls

    @Test(arguments: [
        ([false], 1), ([false, false], 1), ([false, true], 1), ([false, true, true], 1), ([false, true, false], 1),
        ([true], 0), ([true, true], 0), ([true, false], 0), ([true, false, true], 0)
    ] as [([Bool], Int)])
    func callsOneAfterAnother_haveOneAnswer(expired: [Bool], reads: Int) {
        let record = Record()
        let read = Self.expiringRead(record)
        for isExpired in expired { read.run(expired: isExpired) }
        #expect(record.answers == [reads == 1 ? Self.number : .openApp(.cancelled)])
        #expect(record.reads == reads)
    }

    /// The second call comes while the first one reads. It has to wait, because the system may suspend the process
    /// as soon as it returns, and the lock is held until the read ends.
    @Test func expiredDuringTheRead_cancelsIt_andReturnsOnlyAfterIt() {
        let record = Record()
        let staysCancelled = Atomic(false)
        let read = Self.expiringRead(record) { _, isCancelled in
            guard Self.wait(until: isCancelled) else { return .openApp(.tooSlow) }
            Thread.sleep(forTimeInterval: 0.1)
            staysCancelled.store(isCancelled() && isCancelled(), ordering: .relaxed)
            return .openApp(.cancelled)
        }
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) { read.run(expired: false) }
        #expect(Self.wait { record.isReading })
        read.run(expired: true)
        #expect(!record.isReading)
        #expect(group.wait(timeout: .now() + 10) == .success)
        let stayedCancelled = staysCancelled.load(ordering: .relaxed)
        #expect(stayedCancelled)
        #expect(record.answers == [.openApp(.cancelled)])
        #expect(record.reads == 1)
    }

    /// The number was complete when the time ran out.
    @Test func expiredTooLateForTheReader_keepsTheNumber() {
        let record = Record()
        let read = Self.expiringRead(record) { _, isCancelled in
            Self.wait(until: isCancelled) ? Self.number : .openApp(.tooSlow)
        }
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) { read.run(expired: false) }
        #expect(Self.wait { record.isReading })
        read.run(expired: true)
        #expect(group.wait(timeout: .now() + 10) == .success)
        #expect(record.answers == [Self.number])
    }

    @Test func callsAtTheSameTime_haveOneAnswer() {
        for _ in 0..<200 {
            let record = Record()
            let read = Self.expiringRead(record) { _, isCancelled in isCancelled() ? .openApp(.cancelled) : Self.number }
            DispatchQueue.concurrentPerform(iterations: 4) { read.run(expired: $0.isMultiple(of: 2)) }
            #expect(record.answers.count == 1)
            #expect(record.reads <= 1)
        }
    }

    // MARK: - Second read

    /// The user may be logging right now.
    @Test func whenTheStoreChanged_readsOnceMore_afterThePause() {
        let record = Record()
        let read = Self.expiringRead(record, pause: .milliseconds(150)) { count, _ in
            count == 1 ? .openApp(.storeChanged) : Self.number
        }
        let start = ContinuousClock.now
        read.run(expired: false)
        #expect(.now - start >= .milliseconds(150))
        #expect(record.answers == [Self.number])
        #expect(record.reads == 2)
    }

    @Test func whenTheStoreChangesAgain_asksToOpenTheApp() {
        let record = Record()
        Self.expiringRead(record) { _, _ in .openApp(.storeChanged) }.run(expired: false)
        #expect(record.answers == [.openApp(.storeChanged)])
        #expect(record.reads == 2)
    }

    @Test(arguments: [DrinksByDayReader.Reason.notReady, .lockBusy, .filesMissing, .tooSlow, .readFailed])
    func otherReasons_areNotReadAgain(reason: DrinksByDayReader.Reason) {
        let record = Record()
        Self.expiringRead(record) { _, _ in .openApp(reason) }.run(expired: false)
        #expect(record.answers == [.openApp(reason)])
        #expect(record.reads == 1)
    }

    @Test func expiredDuringThePause_endsIt_withoutASecondRead() {
        let record = Record()
        let read = Self.expiringRead(record, pause: .seconds(30)) { _, _ in .openApp(.storeChanged) }
        let start = ContinuousClock.now
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) { read.run(expired: false) }
        #expect(Self.wait { record.reads == 1 && !record.isReading })
        read.run(expired: true)
        #expect(record.answers == [.openApp(.cancelled)])
        #expect(group.wait(timeout: .now() + 10) == .success)
        #expect(.now - start < .seconds(20))
        #expect(record.reads == 1)
    }

    /// The second read asks too whether the time is up.
    @Test func expiredDuringTheSecondRead_cancelsIt() {
        let record = Record()
        let read = Self.expiringRead(record) { count, isCancelled in
            guard count == 2 else { return .openApp(.storeChanged) }
            return Self.wait(until: isCancelled) ? .openApp(.cancelled) : Self.number
        }
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) { read.run(expired: false) }
        #expect(Self.wait { record.reads == 2 && record.isReading })
        read.run(expired: true)
        #expect(!record.isReading)
        #expect(group.wait(timeout: .now() + 10) == .success)
        #expect(record.answers == [.openApp(.cancelled)])
    }

    // MARK: - The real activity

    @Test func load_readsInTheActivityOfTheSystem_offTheMainThread() async {
        let outcome = await DrinksByDayLoader.load { isCancelled in
            Thread.isMainThread || isCancelled() ? .openApp(.readFailed) : Self.number
        }
        #expect(outcome == Self.number)
    }

    @Test func load_gives_theAnswerOfARefusedActivity() async {
        let outcome = await DrinksByDayLoader.load(activity: { _, block in
            DispatchQueue.global().async { block(true) }
        }, read: { _ in Self.number })
        #expect(outcome == .openApp(.cancelled))
    }

    @Test func load_withoutAnAppGroup_asksToOpenTheApp() async {
        let fixture = WidgetStoreFixture.self
        let outcome = await DrinksByDayLoader.load(.everything, from: nil, now: fixture.now, calendar: fixture.calendar)
        #expect(outcome == .openApp(.notReady))
    }

    /// From the choice to the number, over a real store.
    @Test func load_countsInTheStore() async throws {
        let fixture = WidgetStoreFixture.self
        let outcome = try await fixture.loaded([StoredDrink(date: fixture.now, quantity: 3)], .everything)
        #expect(outcome == .count(3, on: 1))
    }
}
