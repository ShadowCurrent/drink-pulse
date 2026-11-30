import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct UserProfileStoreTests {

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    private func makeProfile(weight: Double, stamp: TimeInterval) -> UserProfile {
        let profile = UserProfile(bodyWeightKg: weight)
        profile.modifiedDate = Date(timeIntervalSince1970: stamp)
        return profile
    }

    /// Saves after each insert so the store's row order follows insertion order.
    private func insertAndSave(_ profiles: [UserProfile], in context: ModelContext) throws {
        for profile in profiles {
            context.insert(profile)
            try context.save()
        }
    }

    /// The tie tests assume that two consecutive unsorted fetches of an unchanged in-memory
    /// context return one order, and that the production fetch sees that same order. This
    /// helper turns a violation into a red test instead of a flaky or silently weak pass.
    private func fetchInStoreOrder(in context: ModelContext) throws -> [UserProfile] {
        let first = try context.fetch(FetchDescriptor<UserProfile>())
        let second = try context.fetch(FetchDescriptor<UserProfile>())
        try #require(
            first.map(\.persistentModelID) == second.map(\.persistentModelID),
            "the store did not return a stable order for an unchanged context"
        )
        return first
    }

    @Test func fetchOrCreate_createsProfile_whenStoreEmpty() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let profile = UserProfileStore.fetchOrCreate(in: context)
        try context.save()

        let all = try context.fetch(FetchDescriptor<UserProfile>())
        #expect(all.count == 1)
        #expect(all.first === profile)
    }

    @Test func fetchOrCreate_savesImmediately_withoutExternalSaveCall() throws {
        let container = try makeContainer()
        let context = container.mainContext
        _ = UserProfileStore.fetchOrCreate(in: context)

        #expect(context.hasChanges == false)
    }

    @Test func fetchOrCreate_isIdempotent_returnsSameProfile() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let first = UserProfileStore.fetchOrCreate(in: context)
        try context.save()
        let second = UserProfileStore.fetchOrCreate(in: context)

        #expect(first === second)
        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
    }

    @Test func deduplicated_collapsesToNewestModifiedDate() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let older = UserProfile(bodyWeightKg: 70)
        older.modifiedDate = Date(timeIntervalSince1970: 1_000)
        let newer = UserProfile(bodyWeightKg: 99)
        newer.modifiedDate = Date(timeIntervalSince1970: 9_000)
        context.insert(older)
        context.insert(newer)

        let survivor = UserProfileStore.deduplicated(in: context)
        try context.save()

        let all = try context.fetch(FetchDescriptor<UserProfile>())
        #expect(all.count == 1)
        #expect(survivor === newer)
        #expect(all.first?.bodyWeightKg == 99)
    }

    @Test func deduplicated_returnsNil_whenEmpty() throws {
        let container = try makeContainer()
        let context = container.mainContext
        #expect(UserProfileStore.deduplicated(in: context) == nil)
    }

    @Test func fetchOrCreate_afterDedupe_savesImmediately_withoutExternalSaveCall() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let older = UserProfile(bodyWeightKg: 70)
        older.modifiedDate = Date(timeIntervalSince1970: 1_000)
        let newer = UserProfile(bodyWeightKg: 99)
        newer.modifiedDate = Date(timeIntervalSince1970: 9_000)
        context.insert(older)
        context.insert(newer)
        try context.save()

        _ = UserProfileStore.fetchOrCreate(in: context)

        #expect(context.hasChanges == false)
    }

    @Test func deduplicated_keepsFirstFetchedProfile_whenStampsTie() throws {
        let container = try makeContainer()
        let context = container.mainContext
        try insertAndSave([makeProfile(weight: 70, stamp: 500), makeProfile(weight: 99, stamp: 500)], in: context)
        let before = try fetchInStoreOrder(in: context)
        let expected = before[0].persistentModelID
        let expectedWeight = before[0].bodyWeightKg

        let survivor = UserProfileStore.deduplicated(in: context)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
        #expect(survivor?.persistentModelID == expected)
        #expect(survivor?.bodyWeightKg == expectedWeight)
    }

    @Test func deduplicated_isStable_whenRunTwiceOnATie() throws {
        let container = try makeContainer()
        let context = container.mainContext
        try insertAndSave([makeProfile(weight: 70, stamp: 500), makeProfile(weight: 99, stamp: 500)], in: context)

        let first = UserProfileStore.deduplicated(in: context)
        try context.save()
        let second = UserProfileStore.deduplicated(in: context)

        #expect(first != nil)
        #expect(first === second)
        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
    }

    @Test func deduplicated_keepsFirstTopStampedProfile_whenTwoTieAboveAnOlderOne() throws {
        let container = try makeContainer()
        let context = container.mainContext
        try insertAndSave([
            makeProfile(weight: 70, stamp: 500),
            makeProfile(weight: 55, stamp: 100),
            makeProfile(weight: 99, stamp: 500)
        ], in: context)
        let before = try fetchInStoreOrder(in: context)
        let expected = try #require(before.first { $0.modifiedDate == Date(timeIntervalSince1970: 500) }).persistentModelID

        let survivor = UserProfileStore.deduplicated(in: context)
        try context.save()

        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
        #expect(survivor?.persistentModelID == expected)
    }

    @Test(arguments: [true, false])
    func deduplicated_newerProfileWins_inEitherInsertionOrder(newerFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        let older = makeProfile(weight: 70, stamp: 100)
        let newer = makeProfile(weight: 99, stamp: 900)
        try insertAndSave(newerFirst ? [newer, older] : [older, newer], in: context)

        let survivor = UserProfileStore.deduplicated(in: context)
        try context.save()

        #expect(survivor === newer)
        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
    }

    // Device A's clock runs fast, so its earlier edit carries a higher stamp than
    // device B's later edit made on an accurate clock. Last-write-wins keeps A's profile (ADR-0010).
    @Test(arguments: [true, false])
    func deduplicated_fastClockStaleProfile_beatsLaterAccurateEdit_asADR0010Accepts(fastFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        let fastClock = makeProfile(weight: 70, stamp: 10_000)
        let accurate = makeProfile(weight: 99, stamp: 5_000)
        try insertAndSave(fastFirst ? [fastClock, accurate] : [accurate, fastClock], in: context)

        let survivor = UserProfileStore.deduplicated(in: context)
        try context.save()

        #expect(survivor === fastClock)
        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
    }

    @Test(arguments: [true, false])
    func deduplicated_profileWithEpochStamp_losesToAStampedProfile(epochFirst: Bool) throws {
        let container = try makeContainer()
        let context = container.mainContext
        // Epoch is the model default for rows materialized without init (legacy or CloudKit).
        let unstamped = makeProfile(weight: 70, stamp: 0)
        let stamped = makeProfile(weight: 99, stamp: 1)
        try insertAndSave(epochFirst ? [unstamped, stamped] : [stamped, unstamped], in: context)

        let survivor = UserProfileStore.deduplicated(in: context)
        try context.save()

        #expect(survivor === stamped)
        #expect(try context.fetch(FetchDescriptor<UserProfile>()).count == 1)
    }
}
