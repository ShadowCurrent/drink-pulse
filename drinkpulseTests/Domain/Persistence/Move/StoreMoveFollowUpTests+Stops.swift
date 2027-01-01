import Foundation
import Testing
@testable import drinkpulse

/// The app is killed during the follow-up. The stops come from the operations of a real run, so a new step is
/// covered without a change here.
extension StoreMoveFollowUpTests {

    enum Work: CaseIterable {
        /// The receipt and the comparison.
        case confirm
        case remove
        case preserve
    }

    @Test(arguments: Work.allCases)
    func test_followUp_isCompleteAfterTheNextLaunch_whenStoppedAtAnyStep(work: Work) async throws {
        try await LaunchFixture.with { original in
            let old = try Self.prepare(work, original)
            let stops = try await Self.stops(work, original, after: nil)
            #expect(stops.contains { $0.operation.kind == .write && $0.moment == .after })
            #expect(stops.contains { $0.operation.kind == .remove } == (work != .confirm))
            #expect(stops.contains { $0.operation.kind == .move } == (work == .preserve))
            for stop in stops {
                try await Self.withCopy(of: original) { fixture in
                    try Self.launchAndKill(fixture, at: stop, work, old)
                    fixture.followUp()
                    try Self.expectDone(work, fixture, old, "\(stop)")
                }
            }
        }
    }

    @Test(arguments: Work.allCases)
    func test_followUp_isCompleteAfterTheNextLaunch_whenThatIsStoppedToo(work: Work) async throws {
        try await LaunchFixture.with { original in
            let old = try Self.prepare(work, original)
            for first in try await Self.stops(work, original, after: nil) {
                for second in try await Self.stops(work, original, after: first) {
                    try await Self.withCopy(of: original) { fixture in
                        try Self.launchAndKill(fixture, at: first, work, old)
                        try Self.launchAndKill(fixture, at: second, work, old)
                        fixture.followUp()
                        try Self.expectDone(work, fixture, old, "\(first), then \(second)")
                    }
                }
            }
        }
    }

    // MARK: - Steps

    /// Returns the files at the old place.
    private static func prepare(_ work: Work, _ fixture: LaunchFixture) throws -> [String: Data] {
        switch work {
        case .confirm:
            try fixture.makeMovedStore()
        case .remove:
            try fixture.makeDue()
        case .preserve:
            try fixture.makeDue()
            try append("x", to: fixture.app.appending(path: "default.store-wal"))
        }
        return try fixture.oldFiles()
    }

    private static func stops(
        _ work: Work, _ original: LaunchFixture, after first: MoveRecorder.Stop?
    ) async throws -> [MoveRecorder.Stop] {
        var stops: [MoveRecorder.Stop] = []
        try await withCopy(of: original) { fixture in
            if let first { kill(fixture, at: first) }
            let recorder = MoveRecorder()
            launch(fixture, recorder)
            stops = recorder.possibleStops
        }
        return stops
    }

    /// The same files with the same times, which the fingerprints need.
    private static func withCopy(of original: LaunchFixture, _ body: (LaunchFixture) async throws -> Void) async throws {
        try await LaunchFixture.with { fixture in
            for (source, target) in [(original.app, fixture.app), (original.group, fixture.group)] {
                try FileManager.default.removeItem(at: target)
                try FileManager.default.copyItem(at: source, to: target)
            }
            fixture.now = original.now
            try await body(fixture)
        }
    }

    private static func launch(_ fixture: LaunchFixture, _ recorder: MoveRecorder) {
        fixture.write = recorder.write
        fixture.flush = recorder.sync
        fixture.followUp(ops: recorder.ops)
        fixture.write = { try $0.write(to: $1, options: .atomic) }
        fixture.flush = { _ in }
    }

    private static func kill(_ fixture: LaunchFixture, at stop: MoveRecorder.Stop) {
        let recorder = MoveRecorder(stop: stop)
        launch(fixture, recorder)
        #expect(recorder.isStopped, "\(stop)")
    }

    /// After a kill no byte of the old store is gone that is not proven to be in the new one.
    private static func launchAndKill(
        _ fixture: LaunchFixture, at stop: MoveRecorder.Stop, _ work: Work, _ old: [String: Data]
    ) throws {
        kill(fixture, at: stop)
        let left = try fixture.oldFiles()
        switch work {
        case .confirm:
            #expect(try fixture.oldDataFiles() == old.filter { !$0.key.hasSuffix("-shm") }, "\(stop)")
        case .remove:
            let receipt = try #require(fixture.receipt)
            #expect(left == old || receipt.removalStartedAt != nil || receipt.oldStoreRemovedAt != nil, "\(stop)")
            #expect(receipt.oldStoreRemovedAt == nil || left.isEmpty, "\(stop)")
        case .preserve:
            let hasCopy = fixture.exists(fixture.recoveryRoot) ? try !fixture.names(in: fixture.recoveryRoot).isEmpty : false
            let copies = hasCopy ? try fixture.copyFiles() : [:]
            for name in ["default.store", "default.store-wal"] {
                #expect((left[name] ?? copies[name]) == old[name], "\(stop): \(name)")
            }
        }
    }

    private static func expectDone(
        _ work: Work, _ fixture: LaunchFixture, _ old: [String: Data], _ comment: Comment
    ) throws {
        let receipt = try #require(fixture.receipt, comment)
        let left = try fixture.oldFiles()
        #expect(receipt.comparison == .equal, comment)
        #expect(receipt.removalStartedAt == nil && receipt.copyFolderName == nil, comment)
        switch work {
        case .confirm:
            #expect(receipt.confirmedAt == LaunchFixture.movedAt, comment)
            #expect(left["default.store"] == old["default.store"], comment)
        case .remove:
            #expect(left.isEmpty && receipt.oldStoreRemovedAt != nil, comment)
            #expect(!fixture.exists(fixture.recoveryRoot), comment)
        case .preserve:
            #expect(left.isEmpty && receipt.oldStoreRemovedAt != nil, comment)
            #expect(try fixture.copyFiles() == old.filter { !$0.key.hasSuffix(".json") }, comment)
        }
    }
}
