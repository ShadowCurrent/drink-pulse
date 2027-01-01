import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct ShellStartupTests {
    /// The shell can appear after the app went to the background, and the sweep writes to the store.
    @Test func run_hasABackgroundTask_aroundTheSweep() throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let drinks = (0..<2).map { _ in ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺") }
        drinks[1].uuid = drinks[0].uuid
        drinks.forEach(context.insert)
        try context.save()
        let tasks = FakeBackgroundTasks()
        var counts: [Int?] = []
        tasks.onEvent = { _ in counts.append(try? context.fetchCount(FetchDescriptor<ConsumptionEvent>())) }

        ShellStartup.run(context: context, backgroundTasks: tasks)

        #expect(tasks.events == [.begin("Shell startup"), .end])
        #expect(counts == [2, 1])
    }
}
