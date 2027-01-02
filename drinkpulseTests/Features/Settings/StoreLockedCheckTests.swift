import Foundation
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct StoreLockedCheckTests {
    private static let classes = "main CompleteUntilFirstUserAuthentication, -wal Complete, -shm no file"

    /// The store in the group, opened as by the app.
    private static func withOpenStore(
        _ body: @MainActor (LaunchFixture, ModelContext) async throws -> Void
    ) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.location.storeURL)
            let schema = MigrationFixtures.liveSchema()
            let container = try ModelContainer(
                for: schema, configurations: [ModelConfiguration(schema: schema, url: fixture.location.storeURL)]
            )
            try await body(fixture, container.mainContext)
            withExtendedLifetime(container) {}
        }
    }

    private static func check(
        _ fixture: LaunchFixture, _ context: ModelContext, isLocked: Bool,
        readClass: @escaping (URL) -> FileProtectionType? = { _ in nil },
        save: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) -> StoreLockedCheck {
        StoreLockedCheck(
            location: fixture.location, context: context, wait: .zero,
            protectedData: FakeProtectedData(available: !isLocked), backgroundTasks: fixture.backgroundTasks,
            readClass: readClass, save: save
        )
    }

    private struct SaveFailure: Error {}

    private static func templates(_ context: ModelContext) throws -> [String] {
        // A context of its own reads what is on disk.
        try ModelContext(context.container).fetch(FetchDescriptor<DrinkTemplate>()).map(\.name).sorted()
    }

    @Test func locked_savesAndDeletesATemplate_andLeavesNothing() async throws {
        try await Self.withOpenStore { fixture, context in
            let before = try Self.templates(context)
            var saved: [[String]] = []
            let text = await Self.check(fixture, context, isLocked: true, save: { context in
                #expect(fixture.backgroundTasks.running == 1)
                try context.save()
                saved.append(try Self.templates(context))
            }).run()
            #expect(text.hasPrefix("locked, 2 drinks, save ok, delete ok, main not reported"))
            #expect(saved == [(before + [StoreLockedCheck.templateName]).sorted(), before])
            #expect(!context.hasChanges)
            #expect(fixture.backgroundTasks.events == [.begin("Locked check"), .end])
        }
    }

    @Test func notLocked_writesNothing() async throws {
        try await Self.withOpenStore { fixture, context in
            let text = await Self.check(fixture, context, isLocked: false, save: { _ in
                Issue.record("nothing may be saved")
            }).run()
            #expect(text.hasPrefix("not locked, 2 drinks, nothing saved, main "))
            #expect(!context.hasChanges)
        }
    }

    /// A save could make a new file. The check has no way to set a class.
    @Test func classes_areReadBeforeTheSave() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.location.storeURL)
            let files = StoreFileSet(storeURL: fixture.location.storeURL)
            let wal = files.url(suffix: "-wal"), shm = files.url(suffix: "-shm")
            try fixture.write("", to: wal)
            if fixture.exists(shm) { try FileManager.default.removeItem(at: shm) }
            let context = ModelContext(try ModelContainer(for: MigrationFixtures.liveSchema(), configurations: [
                ModelConfiguration(isStoredInMemoryOnly: true)
            ]))
            var reads = 0, readsAtSave: [Int] = []
            let text = await Self.check(fixture, context, isLocked: true, readClass: {
                reads += 1
                return $0 == wal ? .complete : .completeUntilFirstUserAuthentication
            }, save: {
                readsAtSave.append(reads)
                try $0.save()
            }).run()
            #expect(readsAtSave == [2, 2], "the main file and the -wal, and nothing later")
            #expect(text == "locked, 2 drinks, save ok, delete ok, \(Self.classes)")
        }
    }

    @Test func aFailedSave_leavesNoPendingChange() async throws {
        try await Self.withOpenStore { fixture, context in
            let before = try Self.templates(context)
            let text = await Self.check(fixture, context, isLocked: true, save: { _ in throw SaveFailure() }).run()
            #expect(text.hasPrefix("locked, 2 drinks, save failed (SaveFailure), delete not tried, main "))
            #expect(!context.hasChanges)
            try context.save()
            #expect(try Self.templates(context) == before)
        }
    }

    /// The same with an error of SwiftData itself, from a store that is open for reading only.
    @Test func aSaveThatSwiftDataRefuses_leavesNoPendingChange() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.location.storeURL)
            let schema = MigrationFixtures.liveSchema()
            let container = try ModelContainer(for: schema, configurations: [
                ModelConfiguration(schema: schema, url: fixture.location.storeURL, allowsSave: false)
            ])
            let context = container.mainContext
            let before = try Self.templates(context)
            let text = await Self.check(fixture, context, isLocked: true).run()
            #expect(text.hasPrefix("locked, 2 drinks, save failed ("))
            #expect(text.contains("), delete not tried, main "))
            #expect(!context.hasChanges)
            #expect(try Self.templates(context) == before)
        }
    }

    /// The same as after a kill between the two saves: the template is in the Drink List, and the user can
    /// delete it there.
    @Test func aFailedDelete_leavesATemplateThatTheUserCanRemove() async throws {
        try await Self.withOpenStore { fixture, context in
            let before = try Self.templates(context)
            var saves = 0
            let text = await Self.check(fixture, context, isLocked: true, save: { context in
                saves += 1
                if saves == 2 { throw SaveFailure() }
                try context.save()
            }).run()
            #expect(text.hasPrefix("locked, 2 drinks, save ok, delete failed (SaveFailure), main "))
            #expect(!context.hasChanges)

            let shown = TemplateValues.all(try context.fetch(FetchDescriptor<DrinkTemplate>()))
            let leftover = try #require(shown.first { $0.name == StoreLockedCheck.templateName })
            #expect(!leftover.isHidden)
            try TemplateActions.delete(leftover.uuid, in: context)
            #expect(try Self.templates(context) == before)
        }
    }

    /// A rollback after a failed save would drop them, and saving them is not up to this check.
    @Test func changesOfTheUser_areLeftAlone() async throws {
        try await Self.withOpenStore { fixture, context in
            context.autosaveEnabled = false
            context.insert(DrinkTemplate.previewWine)
            let text = await Self.check(fixture, context, isLocked: true, save: { _ in
                Issue.record("nothing may be saved")
            }).run()
            #expect(text.hasPrefix("locked, 2 drinks, save not tried (other changes wait), main "))
            #expect(context.insertedModelsArray.count == 1)
        }
    }

    @Test func check_saysWhenNothingCanBeRead() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("damaged", to: fixture.location.storeURL)
            let context = ModelContext(try ModelContainer(for: MigrationFixtures.liveSchema(), configurations: [
                ModelConfiguration(isStoredInMemoryOnly: true)
            ]))
            #expect(await Self.check(fixture, context, isLocked: true).run().hasPrefix("locked, unreadable, save ok"))
        }
    }
}
