import Foundation
import SwiftData
import Synchronization
@testable import drinkpulse

/// A `RecoveredDataModel` on a private recovery root, with the content of each copy given by the
/// test instead of a real store (plan 15-03). All values are synthetic.
@MainActor
final class RecoveredDataHarness {
    struct SaveFailure: Error {}

    /// Names as `StoreBootstrap.recoverStore` makes them, newest first.
    nonisolated static let newest = "2026-11-09T10-00-00Z-0000000a"
    nonisolated static let middle = "2026-10-09T10-00-00Z-0000000b"
    nonisolated static let oldest = "2026-09-09T10-00-00Z-0000000c"

    let fixture: RecoveredCopyFixture
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    var now = Date(timeIntervalSince1970: 1_800_000_000)
    private(set) var announcements: [AttributedString] = []
    private(set) var model: RecoveredDataModel!

    /// What a read returns by copy name; nil is a copy that cannot be read.
    private let contents: Mutex<[String: RecoveredRecords?]>
    /// "begin <name>" and "end <name>" of every read, in order.
    private let journal = Mutex<[String]>([])
    /// A read waits here while the gate is closed.
    let gate = ReadGate()

    init(_ fixture: RecoveredCopyFixture, copies: [String: RecoveredRecords?]) throws {
        self.fixture = fixture
        contents = Mutex(copies)
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        for name in copies.keys { try fixture.addPlaceholder(name) }
        model = RecoveredDataModel(
            catalog: fixture.catalog,
            loader: RecoveredCopyLoader(marker: RecoveredReadMarker(root: fixture.root)) { [unowned self] in try read($0) },
            scratchRoot: fixture.scratchRoot,
            now: { [unowned self] in now },
            announce: { [unowned self] in announcements.append($0) }
        )
    }

    static func with(
        _ copies: [String: RecoveredRecords?], _ body: (RecoveredDataHarness) async throws -> Void
    ) async throws {
        try await RecoveredCopyFixture.with { fixture in
            try await body(RecoveredDataHarness(fixture, copies: copies))
        }
    }

    /// One started model with one readable copy that holds these records, its screen just opened.
    static func opened(
        _ records: RecoveredRecords, prepare: (ModelContext) -> Void = { _ in },
        _ body: (RecoveredDataHarness) async throws -> Void
    ) async throws {
        try await with([newest: records]) { harness in
            prepare(harness.context)
            try harness.context.save()
            await harness.model.start()
            harness.model.screenAppeared(newest, isNew: true, in: harness.context)
            try await body(harness)
        }
    }

    var reads: [String] { journal.withLock { $0 } }
    var copy: RecoveredCopyState? { model.state(Self.newest) }
    var spoken: [String] { announcements.map { String($0.characters) } }

    func setContent(_ records: RecoveredRecords?, of name: String) {
        contents.withLock { $0[name] = .some(records) }
    }

    func manifest(_ name: String = newest) -> RecoveryManifest { RecoveryManifest.read(in: fixture.folder(name)) }

    /// Makes writing the manifest and deleting the copy fail.
    func lockCopy(_ name: String = newest) throws {
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: fixture.folder(name).path)
    }

    /// Seen by a context that shares no pending change. Nil when the fetch fails.
    var savedDrinkCount: Int? { try? ModelContext(container).fetchCount(FetchDescriptor<ConsumptionEvent>()) }

    private nonisolated func read(_ name: String) throws -> RecoveredRecords {
        journal.withLock { $0.append("begin \(name)") }
        defer { journal.withLock { $0.append("end \(name)") } }
        gate.wait()
        guard let records = contents.withLock({ $0[name] ?? nil }) else { throw RecoveredCopyReadError.openFailed }
        return records
    }
}

/// Holds a read on its background thread until the test opens it. Open at the start.
nonisolated final class ReadGate: Sendable {
    private let isClosed = Mutex(false)

    func close() { isClosed.withLock { $0 = true } }
    func open() { isClosed.withLock { $0 = false } }

    func wait() {
        while isClosed.withLock({ $0 }) { usleep(2_000) }
    }
}
