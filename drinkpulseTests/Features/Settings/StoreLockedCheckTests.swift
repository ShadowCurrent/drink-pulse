import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct StoreLockedCheckTests {
    private static func check(
        _ fixture: LaunchFixture, isLocked: Bool, setClass: @escaping (URL) -> Void = { _ in }
    ) -> StoreLockedCheck {
        StoreLockedCheck(
            location: fixture.location, wait: .zero, protectedData: FakeProtectedData(available: !isLocked),
            backgroundTasks: fixture.backgroundTasks, setClass: setClass
        )
    }

    @Test(arguments: [(true, "locked, 300 drinks"), (false, "not locked, 300 drinks")])
    func check_countsTheDrinks_andSetsTheClass(isLocked: Bool, text: String) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            var names: [String] = []
            let result = await Self.check(fixture, isLocked: isLocked) {
                #expect(fixture.backgroundTasks.running == 1)
                names.append($0.lastPathComponent)
            }.run()
            #expect(result == text)
            #expect(names.contains("default.store") && names.contains("default.store-wal"))
            #expect(fixture.backgroundTasks.events == [.begin("Locked check"), .end])
        }
    }

    @Test func check_saysWhenNothingCanBeRead() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("damaged", to: fixture.location.storeURL)
            #expect(await Self.check(fixture, isLocked: true).run() == "locked, unreadable")
        }
    }
}
