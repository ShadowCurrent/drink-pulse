import Foundation
import Testing
@testable import drinkpulse

/// The app is killed during the move. The cases come from the operations of a real run, so a new step in
/// the mover is covered without a change here.
extension StoreMoverTests {

    @Test func test_move_isCompleteAfterNextRun_whenStoppedAtAnyStep() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        let stops = try Self.stops(after: nil, image)
        #expect(stops.contains { $0.operation.kind == .move && $0.moment == .before })
        #expect(stops.contains { $0.operation.kind == .move && $0.moment == .after })
        #expect(stops.last?.operation.kind == .sync)

        for stop in stops {
            try MoveFixture.with(image.files) { fixture in
                try Self.launchAndKill(fixture, at: stop, image)
                try Self.finish(fixture, image, "\(stop)")
                #expect(try MoveFixture.records(at: fixture.target) == image.records, "\(stop)")
            }
        }
    }

    /// Compares bytes only. That equal bytes hold equal drinks is what the tests with one stop show.
    @Test func test_move_isCompleteAfterNextRun_whenTheNextRunIsStoppedToo() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        var removedLeftovers = 0
        for first in try Self.stops(after: nil, image) {
            for second in try Self.stops(after: first, image) {
                removedLeftovers += second.operation.kind == .remove ? 1 : 0
                try MoveFixture.with(image.files) { fixture in
                    try Self.launchAndKill(fixture, at: first, image)
                    try Self.launchAndKill(fixture, at: second, image)
                    try Self.finish(fixture, image, "\(first), then \(second)")
                }
            }
        }
        #expect(removedLeftovers > 0)
    }

    // MARK: - Steps

    /// Every stop of a launch that follows a launch killed at `first`. Empty when that one had already
    /// switched to the new store.
    private static func stops(after first: MoveRecorder.Stop?, _ image: StoreImage) throws -> [MoveRecorder.Stop] {
        var stops: [MoveRecorder.Stop] = []
        try MoveFixture.with(image.files) { fixture in
            if let first { try launchAndKill(fixture, at: first, image) }
            let switched = fixture.targetExists
            let recorder = MoveRecorder()
            #expect(fixture.launch(recorder) == (switched ? .targetExists : nil))
            stops = recorder.possibleStops
            #expect(stops.contains { $0.operation.kind == .move } == !switched)
        }
        return stops
    }

    /// After a kill either nothing has changed for the app, or the new store is complete.
    private static func launchAndKill(_ fixture: MoveFixture, at stop: MoveRecorder.Stop, _ image: StoreImage) throws {
        let recorder = MoveRecorder(stop: stop)
        let error = fixture.launch(recorder)
        #expect(recorder.isStopped, "\(stop)")
        #expect(try fixture.sourceFiles() == image.files, "\(stop)")
        #expect((error == nil) == fixture.targetExists, "\(stop)")
        if fixture.targetExists {
            #expect(try fixture.targetFiles() == image.movedFiles, "\(stop)")
        }
    }

    private static func finish(_ fixture: MoveFixture, _ image: StoreImage, _ comment: Comment) throws {
        let switched = fixture.targetExists
        #expect(fixture.launch(MoveRecorder()) == (switched ? .targetExists : nil), comment)
        #expect(try fixture.sourceFiles() == image.files, comment)
        #expect(try fixture.targetFiles() == image.movedFiles, comment)
        #expect(try fixture.groupNames() == ["Store"], comment)
    }
}
