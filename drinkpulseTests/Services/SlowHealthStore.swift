import Foundation
@testable import drinkpulse

/// Forwards to a `FakeHealthStore`, but takes a moment for every call, as Apple Health does. So
/// other work of the main actor runs between two samples.
@MainActor
final class SlowHealthStore: HealthWriting {
    let wrapped: FakeHealthStore
    /// Runs before the first sample is deleted.
    var onFirstDelete: (() -> Void)?

    init(wrapped: FakeHealthStore) { self.wrapped = wrapped }

    nonisolated var isHealthDataAvailable: Bool { true }
    nonisolated func requestAuthorization() async throws -> Bool { true }
    nonisolated func authorizationStatus() -> HealthAuthStatus { .authorized }

    func save(grams: Double, date: Date, eventUUID: UUID) async throws -> UUID {
        try await Task.sleep(for: .milliseconds(2))
        return try await wrapped.save(grams: grams, date: date, eventUUID: eventUUID)
    }

    func sampleUUID(forEventUUID eventUUID: UUID) async throws -> UUID? {
        try await Task.sleep(for: .milliseconds(1))
        return try await wrapped.sampleUUID(forEventUUID: eventUUID)
    }

    func delete(uuid: UUID) async throws {
        let first = onFirstDelete
        onFirstDelete = nil
        first?()
        try await Task.sleep(for: .milliseconds(1))
        try await wrapped.delete(uuid: uuid)
    }
}
