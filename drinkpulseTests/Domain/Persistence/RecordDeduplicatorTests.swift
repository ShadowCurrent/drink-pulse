import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct RecordDeduplicatorTests {

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    private func makeEvent(uuid: UUID, stamp: TimeInterval, note: String) -> ConsumptionEvent {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        event.uuid = uuid
        event.notes = note
        event.modifiedDate = Date(timeIntervalSince1970: stamp)
        return event
    }

    private func makeTemplate(uuid: UUID, stamp: TimeInterval, name: String) -> DrinkTemplate {
        let template = DrinkTemplate(name: name, category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺", colorHex: "#000")
        template.uuid = uuid
        template.modifiedDate = Date(timeIntervalSince1970: stamp)
        return template
    }

    /// Saves after each insert so the store's row order follows insertion order.
    private func insertAndSave<T: PersistentModel>(_ models: [T], in context: ModelContext) throws {
        for model in models {
            context.insert(model)
            try context.save()
        }
    }

    /// The tie tests assume that two consecutive unsorted fetches of an unchanged in-memory
    /// context return one order, and that the production fetch sees that same order. This
    /// helper turns a violation into a red test instead of a flaky or silently weak pass.
    private func fetchInStoreOrder<T: PersistentModel>(_ type: T.Type, in context: ModelContext) throws -> [T] {
        let first = try context.fetch(FetchDescriptor<T>())
        let second = try context.fetch(FetchDescriptor<T>())
        try #require(
            first.map(\.persistentModelID) == second.map(\.persistentModelID),
            "the store did not return a stable order for an unchanged context"
        )
        return first
    }

    @Test func dedupe_collapsesSameUUID_keepingNewestModifiedDate() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()

        let older = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        older.uuid = shared
        older.modifiedDate = Date(timeIntervalSince1970: 100)
        older.notes = "old"

        let newer = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        newer.uuid = shared
        newer.modifiedDate = Date(timeIntervalSince1970: 900)
        newer.notes = "new"

        context.insert(older)
        context.insert(newer)
        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        let all = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(all.count == 1)
        #expect(all.first?.notes == "new")
    }

    @Test func dedupe_leavesDistinctUUIDsUntouched() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let a = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        let b = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺")
        context.insert(a)
        context.insert(b)
        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<ConsumptionEvent>()).count == 2)
    }

    @Test func dedupe_collapsesTemplates() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        let t1 = DrinkTemplate(name: "A", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺", colorHex: "#000")
        t1.uuid = shared
        t1.modifiedDate = Date(timeIntervalSince1970: 1)
        let t2 = DrinkTemplate(name: "B", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺", colorHex: "#000")
        t2.uuid = shared
        t2.modifiedDate = Date(timeIntervalSince1970: 2)
        context.insert(t1)
        context.insert(t2)
        RecordDeduplicator.dedupe(DrinkTemplate.self, in: context)
        try context.save()

        let all = try context.fetch(FetchDescriptor<DrinkTemplate>())
        #expect(all.count == 1)
        #expect(all.first?.name == "B")
    }

    @Test func ensureUniqueIdentity_regeneratesOnCollision() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        let existing = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        existing.uuid = shared
        context.insert(existing)

        let inserted = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺")
        inserted.uuid = shared
        context.insert(inserted)
        RecordDeduplicator.ensureUniqueIdentity(inserted, in: context)

        #expect(inserted.uuid != shared)
        #expect(existing.uuid == shared)
    }

    @Test func sweep_collapsesEventsTemplatesAndProfiles() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let u = UUID()
        let e1 = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        e1.uuid = u; e1.modifiedDate = Date(timeIntervalSince1970: 1)
        let e2 = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        e2.uuid = u; e2.modifiedDate = Date(timeIntervalSince1970: 2)
        context.insert(e1); context.insert(e2)
        context.insert(UserProfile())
        context.insert(UserProfile())

        RecordDeduplicator.sweep(in: context)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<ConsumptionEvent>()).count == 1)
        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
    }

    @Test func dedupe_keepsFirstFetchedEvent_whenStampsTie() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        try insertAndSave([makeEvent(uuid: shared, stamp: 500, note: "A"), makeEvent(uuid: shared, stamp: 500, note: "B")], in: context)
        let before = try fetchInStoreOrder(ConsumptionEvent.self, in: context)
        let expected = before[0].persistentModelID

        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        let after = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(after.count == 1)
        #expect(after.first?.persistentModelID == expected)
    }

    @Test func dedupe_isStable_whenRunTwiceOnATie() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        try insertAndSave([makeEvent(uuid: shared, stamp: 500, note: "A"), makeEvent(uuid: shared, stamp: 500, note: "B")], in: context)

        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()
        let survivor = try #require(try context.fetch(FetchDescriptor<ConsumptionEvent>()).first)
        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)

        let after = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(after.count == 1)
        #expect(after.first === survivor)
    }

    @Test func dedupe_keepsFirstTopStampedEvent_whenTwoTieAboveAnOlderOne() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        try insertAndSave([
            makeEvent(uuid: shared, stamp: 500, note: "A"),
            makeEvent(uuid: shared, stamp: 100, note: "older"),
            makeEvent(uuid: shared, stamp: 500, note: "B")
        ], in: context)
        let before = try fetchInStoreOrder(ConsumptionEvent.self, in: context)
        let expected = try #require(before.first { $0.modifiedDate == Date(timeIntervalSince1970: 500) }).persistentModelID

        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        let after = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(after.count == 1)
        #expect(after.first?.persistentModelID == expected)
    }

    @Test func dedupe_keepsFirstFetchedTemplate_whenStampsTie() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        try insertAndSave([makeTemplate(uuid: shared, stamp: 500, name: "A"), makeTemplate(uuid: shared, stamp: 500, name: "B")], in: context)
        let before = try fetchInStoreOrder(DrinkTemplate.self, in: context)
        let expected = before[0].persistentModelID

        RecordDeduplicator.dedupe(DrinkTemplate.self, in: context)
        try context.save()

        let after = try context.fetch(FetchDescriptor<DrinkTemplate>())
        #expect(after.count == 1)
        #expect(after.first?.persistentModelID == expected)
    }

    @Test(arguments: [true, false])
    func dedupe_newerEventWins_inEitherInsertionOrder(newerFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        let older = makeEvent(uuid: shared, stamp: 100, note: "older")
        let newer = makeEvent(uuid: shared, stamp: 900, note: "newer")
        try insertAndSave(newerFirst ? [newer, older] : [older, newer], in: context)

        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        let after = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(after.count == 1)
        #expect(after.first?.notes == "newer")
    }

    @Test(arguments: [true, false])
    func dedupe_laterStampWins_byOneMillisecond(newerFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        let older = makeEvent(uuid: shared, stamp: 1_000.000, note: "older")
        let newer = makeEvent(uuid: shared, stamp: 1_000.001, note: "newer")
        try insertAndSave(newerFirst ? [newer, older] : [older, newer], in: context)

        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<ConsumptionEvent>()).first?.notes == "newer")
    }

    @Test(arguments: [true, false])
    func dedupe_recordWithEpochStamp_losesToAStampedRecord(epochFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        // Epoch is the model default for rows materialized without init (legacy or CloudKit).
        let unstamped = makeEvent(uuid: shared, stamp: 0, note: "default")
        let stamped = makeEvent(uuid: shared, stamp: 1, note: "stamped")
        try insertAndSave(epochFirst ? [unstamped, stamped] : [stamped, unstamped], in: context)

        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        let after = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(after.count == 1)
        #expect(after.first?.notes == "stamped")
    }

    // Device A's clock runs fast, so its earlier edit carries a higher stamp than
    // device B's later edit made on an accurate clock. Last-write-wins keeps A's record.
    @Test(arguments: [true, false])
    func dedupe_fastClockStaleEvent_beatsLaterAccurateEdit_asADR0010Accepts(fastFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        let fastClock = makeEvent(uuid: shared, stamp: 10_000, note: "fast-clock")
        let accurate = makeEvent(uuid: shared, stamp: 5_000, note: "accurate-later")
        try insertAndSave(fastFirst ? [fastClock, accurate] : [accurate, fastClock], in: context)

        RecordDeduplicator.dedupe(ConsumptionEvent.self, in: context)
        try context.save()

        let after = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(after.count == 1)
        #expect(after.first?.notes == "fast-clock")
    }

    @Test(arguments: [true, false])
    func dedupe_fastClockStaleTemplate_beatsLaterAccurateEdit_asADR0010Accepts(fastFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        let shared = UUID()
        let fastClock = makeTemplate(uuid: shared, stamp: 10_000, name: "fast-clock")
        let accurate = makeTemplate(uuid: shared, stamp: 5_000, name: "accurate-later")
        try insertAndSave(fastFirst ? [fastClock, accurate] : [accurate, fastClock], in: context)

        RecordDeduplicator.dedupe(DrinkTemplate.self, in: context)
        try context.save()

        let after = try context.fetch(FetchDescriptor<DrinkTemplate>())
        #expect(after.count == 1)
        #expect(after.first?.name == "fast-clock")
    }
}
