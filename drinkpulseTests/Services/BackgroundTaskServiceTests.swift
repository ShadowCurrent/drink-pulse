import Testing
import UIKit
@testable import drinkpulse

@MainActor
struct BackgroundTaskServiceTests {
    private struct Failed: Error {}
    private let tasks = FakeBackgroundTasks()

    // MARK: - Around one piece of work

    @Test func run_beginsBeforeTheWork_andEndsAfterIt() async {
        let value = await tasks.run("Open") {
            #expect(tasks.events == [.begin("Open")])
            await Task.yield()
            #expect(tasks.running == 1)
            return 7
        }
        #expect(value == 7)
        #expect(tasks.events == [.begin("Open"), .end])
    }

    @Test func run_endsWhenTheWorkThrows() async {
        await #expect(throws: Failed.self) {
            try await tasks.run("Open") { () throws(Failed) in throw Failed() }
        }
        #expect(tasks.events == [.begin("Open"), .end])
    }

    /// The system ends the app when the task does not end by then. The work itself goes on.
    @Test func run_endsOnce_whenTheTimeIsUp() async {
        await tasks.run("Open") {
            tasks.expire()
            #expect(tasks.running == 0)
        }
        #expect(tasks.events == [.begin("Open"), .end])
        #expect(tasks.wrongEnds == 0)
    }

    @Test func run_worksWithoutBackgroundTime() async {
        tasks.refuses = true
        #expect(await tasks.run("Open") { 7 } == 7)
        #expect(tasks.events == [.begin("Open")], "there is nothing to end")
    }

    // MARK: - Around the way to the background

    private func scene(grace: Duration = .milliseconds(20)) -> SceneBackgroundTask {
        SceneBackgroundTask(provider: tasks, grace: grace)
    }

    private func waitForTheEnd() async throws {
        for _ in 0..<200 where tasks.running > 0 { try await Task.sleep(for: .milliseconds(10)) }
    }

    @Test func scene_isCovered_untilTheGraceIsOver() async throws {
        let scene = scene()
        scene.willLeave()
        try await Task.sleep(for: .milliseconds(60))
        #expect(tasks.running == 1, "still on the screen, so the grace has not begun")
        scene.didLeave()
        #expect(tasks.running == 1)
        try await waitForTheEnd()
        #expect(tasks.events == [.begin("Save and refresh"), .end])
    }

    @Test func scene_returns_andTheNextWayHasItsOwnTask() async throws {
        let scene = scene(grace: .seconds(600))
        for _ in 0..<2 {
            scene.willLeave()
            scene.willLeave()
            scene.didLeave()
            scene.didReturn()
            #expect(tasks.running == 0)
        }
        scene.didReturn()
        #expect(tasks.events.count == 4)
        #expect(tasks.wrongEnds == 0)
    }

    /// An old grace must not end the task of the next way.
    @Test func scene_leavesAgain_duringTheGrace() async throws {
        let scene = scene(grace: .milliseconds(200))
        scene.didLeave()
        scene.didReturn()
        scene.willLeave()
        try await Task.sleep(for: .milliseconds(400))
        #expect(tasks.running == 1)
        scene.didReturn()
    }

    @Test func scene_beginsAgain_afterTheTimeWasUp() {
        let scene = scene(grace: .seconds(600))
        scene.didLeave()
        tasks.expire()
        #expect(tasks.running == 0)
        scene.willLeave()
        #expect(tasks.running == 1)
        scene.didReturn()
        #expect(tasks.wrongEnds == 0)
    }

    // MARK: - The system

    @Test func system_givesAndTakesATask() {
        let identifier = SystemBackgroundTasks.shared.begin("Test") {}
        #expect(identifier != .invalid)
        SystemBackgroundTasks.shared.end(identifier)
    }
}
