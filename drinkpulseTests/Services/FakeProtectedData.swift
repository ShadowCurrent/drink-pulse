import Foundation
@testable import drinkpulse

/// Scripted protected-data availability. Each `isAvailable` read takes the next value of
/// `readings`; the last value repeats once the queue is used up.
@MainActor
final class FakeProtectedData: ProtectedDataProviding {
    private var readings: [Bool]
    private(set) var readCount = 0
    private var continuations: [AsyncStream<Void>.Continuation] = []

    init(readings: [Bool]) {
        precondition(!readings.isEmpty, "FakeProtectedData needs at least one reading")
        self.readings = readings
    }

    convenience init(available: Bool) {
        self.init(readings: [available])
    }

    var isAvailable: Bool {
        readCount += 1
        return readings.count > 1 ? readings.removeFirst() : readings[0]
    }

    func becameAvailable() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        continuations.append(continuation)
        return stream
    }

    /// Yields one "became available" event into every stream handed out so far.
    func signalAvailable() {
        for continuation in continuations { continuation.yield() }
    }
}
