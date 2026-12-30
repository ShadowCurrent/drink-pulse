import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-03 Task 1: a recovered copy reaches the live store once, completely or not at all.
@MainActor
struct RestoreMergeTests {

    typealias Seed = RecoveredCopyFixture.Seed

    struct Failure: Error {}

    static let date = MergePlanTests.date

    /// Stored, because a context does not keep its container alive.
    private let container: ModelContainer
    /// The context the app restores into; it also saves on its own.
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private static func drinks(in context: ModelContext) throws -> [ConsumptionEvent] {
        try context.fetch(FetchDescriptor(sortBy: [SortDescriptor(\ConsumptionEvent.consumptionDate)]))
    }

    /// What is on disk, seen by a context that shares no pending change.
    private var saved: ModelContext { ModelContext(container) }

    private func insertDrink(_ number: Int, volume: Double) -> ConsumptionEvent {
        let event = ConsumptionEvent(consumptionDate: Self.date, volumeMl: volume, abv: 0.05, category: .beer, icon: "🍺")
        event.uuid = MergePlanTests.id(number)
        context.insert(event)
        return event
    }

    // MARK: - Tracer

    /// Files on disk, catalog, reader, merge, a store on disk, a second context; then once more.
    @Test(arguments: [Seed.v2, .v1])
    func restore_addsTheDrinksOfARealCopy_andASecondRestoreAddsNone(seed: Seed) async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addCopy("copy", seed: seed)
            let liveURL = fixture.root.deletingLastPathComponent().appendingPathComponent("live.store")
            let live = try ModelContainer(
                for: MigrationFixtures.liveSchema(), configurations: [MigrationFixtures.liveConfiguration(at: liveURL)]
            )
            @MainActor func restore() throws -> RestoreResult {
                let entry = try #require(fixture.catalog.entries().first)
                return try RestoreMerge.apply(fixture.read(fixture.catalog.storeURL(for: entry.id)), in: live.mainContext)
            }

            let first = try restore()
            #expect(first.added == 2)
            #expect(first.skipped == 0)
            #expect(first.templatesAdded == 1)
            #expect(first.profileRestored)
            let onDisk = ModelContext(live)
            let events = try Self.drinks(in: onDisk)
            #expect(Set(events.map(\.uuid)) == Set(first.addedDrinkIDs))
            if let stored = seed.drinkUUIDs { #expect(Set(events.map(\.uuid)) == stored) }
            #expect(try onDisk.fetchCount(FetchDescriptor<UserProfile>()) == 1)

            let second = try restore()
            #expect(second.added == 0)
            #expect(second.skipped == 2)
            #expect(second.templatesAdded == 0)
            #expect(!second.profileRestored)
            #expect(try ModelContext(live).fetchCount(FetchDescriptor<ConsumptionEvent>()) == 2)
        }
    }

    /// The same first-schema store was also migrated in place, which gave its drinks random uuids.
    @Test func restore_ofTheFirstSchema_doesNotDuplicateDrinksMigratedInPlace() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { try MigrationFixtures.seedV1IdenticalEventsStore(at: $0) }
                for seconds in [2_000_000.0, 2_000_060] {
                context.insert(ConsumptionEvent(
                    consumptionDate: Date(timeIntervalSince1970: seconds), volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺"
                ))
            }
            // Three drinks in the copy, two of them in the app: one is added, once.
            let first = try RestoreMerge.apply(fixture.read(storeURL), in: context)
            #expect(first.added == 1)
            #expect(first.skipped == 2)
            let second = try RestoreMerge.apply(fixture.read(storeURL), in: context)
            #expect(second.added == 0)
            #expect(second.skipped == 3)
        }
    }

    /// The accepted limit of the content match (docs/domain.md, "Restore rule").
    @Test func restore_countsAContentMatchAsNew_afterItWasEdited_butNotADrinkItAdded() throws {
        let inApp = insertDrink(9, volume: 500)
        let records = RecoveredRecords(
            events: [MergePlanTests.drink(), MergePlanTests.drink(at: Self.date.addingTimeInterval(60))],
            templates: [], profile: nil, hasStoredIdentity: false
        )
        #expect(try RestoreMerge.apply(records, in: context).added == 1)

        let added = try #require(try Self.drinks(in: context).last)
        added.volumeMl = 330
        #expect(try RestoreMerge.apply(records, in: context).added == 0)

        inApp.volumeMl = 330
        #expect(try RestoreMerge.apply(records, in: context).added == 1)
    }

    // MARK: - Nothing in the app changes

    @Test func apply_keepsTheCurrentRecord_whenTheCopyIsNewer() throws {
        let event = insertDrink(1, volume: 330)
        event.modifiedDate = Self.date
        let template = DrinkTemplate(
            name: "Mine", category: .wine, defaultVolumeMl: 150, abv: 0.12, icon: "wineglass.fill"
        )
        template.uuid = MergePlanTests.id(2)
        template.modifiedDate = Self.date
        context.insert(template)
        try context.save()

        var drink = MergePlanTests.drink(1, volume: 500)
        drink.modifiedDate = Self.date.addingTimeInterval(1_000)
        var newerTemplate = MergePlanTests.template(2)
        newerTemplate.modifiedDate = Self.date.addingTimeInterval(1_000)
        let result = try RestoreMerge.apply(MergePlanTests.records([drink], templates: [newerTemplate]), in: context)

        #expect(result.added == 0)
        #expect(result.skipped == 1)
        #expect(result.templatesAdded == 0)
        let events = try Self.drinks(in: saved)
        #expect(events.map(\.volumeMl) == [330])
        #expect(events.map(\.modifiedDate) == [Self.date])
        #expect(try saved.fetch(FetchDescriptor<DrinkTemplate>()).map(\.name) == ["Mine"])
    }

    @Test func apply_checksTheProfileAgain_onFreshData() throws {
        let copy = ProfileRecord(from: UserProfile(bodyWeightKg: 60, biologicalSex: .female, guidelineChoice: .uk))
        let records = MergePlanTests.records(profile: copy)
        #expect(MergePlan.make(records: records, current: try CurrentData.fetch(from: context)).newProfile != nil)

        context.insert(UserProfile(bodyWeightKg: 90, guidelineChoice: .de))
        let result = try RestoreMerge.apply(records, in: context)
        #expect(!result.profileRestored)
        let profiles = try saved.fetch(FetchDescriptor<UserProfile>())
        #expect(profiles.map(\.bodyWeightKg) == [90])
        #expect(profiles.map(\.guidelineChoice) == [.de])
    }

    // MARK: - What is added

    @Test func apply_keepsUUID_creationDate_modifiedDate_ofRestoredDrinks() throws {
        var drink = MergePlanTests.drink(1, quantity: 3)
        drink.creationDate = Self.date.addingTimeInterval(10)
        drink.modifiedDate = Self.date.addingTimeInterval(20)
        drink.enteredUnit = UnitSystem.imperial.rawValue
        drink.customName = "Pint"
        drink.notes = "Pub"
        drink.price = 5.4
        drink.priceCurrency = "GBP"
        var bare = MergePlanTests.drink(2, at: Self.date.addingTimeInterval(60))
        bare.creationDate = nil
        bare.modifiedDate = nil
        let copy = ProfileRecord(from: UserProfile(bodyWeightKg: 60, biologicalSex: .female, guidelineChoice: .uk))

        let result = try RestoreMerge.apply(MergePlanTests.records([bare, drink], profile: copy), in: context)
        #expect(result.addedDrinkIDs == [MergePlanTests.id(1), MergePlanTests.id(2)])

        let saved = self.saved
        let events = try Self.drinks(in: saved)
        #expect(events.map(\.uuid) == result.addedDrinkIDs)
        #expect(events.map(\.creationDate) == [Self.date.addingTimeInterval(10), Self.date.addingTimeInterval(60)])
        #expect(events.map(\.modifiedDate) == [Self.date.addingTimeInterval(20), Self.date.addingTimeInterval(60)])
        let first = try #require(events.first)
        #expect(ExportRecord(from: first).quantity == 3)
        #expect(first.enteredUnit == .imperial)
        #expect(first.customName == "Pint")
        #expect(first.notes == "Pub")
        #expect(first.price == 5.4)
        #expect(first.priceCurrency == "GBP")
        #expect(try saved.fetch(FetchDescriptor<UserProfile>()).map(ProfileRecord.init(from:)) == [copy])
    }

    @Test func apply_leavesHealthLinkAndTemplateLinkEmpty() throws {
        let records = MergePlanTests.records([MergePlanTests.drink(1)], templates: [MergePlanTests.template(2)])
        #expect(try RestoreMerge.apply(records, in: context).templatesAdded == 1)
        let event = try #require(try Self.drinks(in: saved).first)
        #expect(event.healthKitUUID == nil)
        #expect(event.template == nil)
        let template = try #require(try saved.fetch(FetchDescriptor<DrinkTemplate>()).first)
        #expect(template.uuid == MergePlanTests.id(2))
        #expect((template.events ?? []).isEmpty)
    }

    @Test func restoredTemplate_keepsPriceNotesAndHidden() throws {
        var template = MergePlanTests.template(1)
        template.price = 4.5
        template.priceCurrency = "EUR"
        template.notes = "Bottle"
        template.isArchived = true
        var unusable = MergePlanTests.template(2, name: "Stout")
        unusable.price = -5
        unusable.priceCurrency = "EUR"
        let result = try RestoreMerge.apply(
            MergePlanTests.records(templates: [template, unusable, MergePlanTests.template(3, volume: 0)]), in: context
        )
        #expect(result.templatesAdded == 2)
        #expect(result.rejectedTemplates == 1)
        #expect(result.rejected == 0)
        let saved = self.saved
        let stored = try saved.fetch(FetchDescriptor<DrinkTemplate>(sortBy: [SortDescriptor(\.name)]))
        #expect(stored.map(\.name) == ["Lager", "Stout"])
        #expect(stored.map(\.price) == [4.5, nil])
        #expect(stored.map(\.priceCurrency) == ["EUR", nil])
        #expect(stored.map(\.notes) == ["Bottle", nil])
        #expect(stored.map(\.isArchived) == [true, false])
    }

    @Test func restoredProfile_keepsTheDrinkListSettings() throws {
        let profile = UserProfile()
        (profile.hiddenTypesRaw, profile.templateLayoutRaw, profile.showsRecent) = ("absinthe,beer", "byCategory", false)
        _ = try RestoreMerge.apply(MergePlanTests.records(profile: ProfileRecord(from: profile)), in: context)
        let saved = self.saved
        let stored = try #require(try saved.fetch(FetchDescriptor<UserProfile>()).first)
        #expect(StoredProfileValues(stored) == StoredProfileValues(profile))
    }

    @Test func apply_dropsAnUnusablePrice_andCountsRejectedDrinks() throws {
        var drink = MergePlanTests.drink(1)
        drink.price = -5
        drink.priceCurrency = "EUR"
        let result = try RestoreMerge.apply(
            MergePlanTests.records([drink, MergePlanTests.drink(2, volume: 0)]), in: context
        )
        #expect(result.added == 1)
        #expect(result.rejected == 1)
        let event = try #require(try Self.drinks(in: saved).first)
        #expect(event.price == nil)
        #expect(event.priceCurrency == nil)
    }

    // MARK: - Failures

    /// The flush saves the user's earlier edit; the failed restore then leaves no trace.
    @Test func apply_rollsBackEverything_whenSaveThrows() throws {
        let event = insertDrink(1, volume: 330)
        try context.save()
        event.volumeMl = 440
        let records = MergePlanTests.records(
            [MergePlanTests.drink(2)], templates: [MergePlanTests.template(3)], profile: ProfileRecord(from: UserProfile())
        )
        var saves = 0
        #expect(throws: RestoreError.saveFailed) {
            try RestoreMerge.apply(records, in: context, save: {
                saves += 1
                if saves == 2 { throw Failure() }
                try $0.save()
            })
        }
        #expect(saves == 2)
        #expect(!context.hasChanges)
        // Saving again must bring nothing back.
        try context.save()
        for view in [context, saved] {
            #expect(try Self.drinks(in: view).map(\.volumeMl) == [440])
            #expect(try view.fetchCount(FetchDescriptor<DrinkTemplate>()) == 0)
            #expect(try view.fetchCount(FetchDescriptor<UserProfile>()) == 0)
        }
    }

    @Test func apply_keepsEarlierEditsPending_whenTheFlushFails() throws {
        let event = insertDrink(1, volume: 330)
        try context.save()
        event.volumeMl = 440
        #expect(throws: RestoreError.saveFailed) {
            try RestoreMerge.apply(MergePlanTests.records([MergePlanTests.drink(2)]), in: context, save: { _ in throw Failure() })
        }
        #expect(context.hasChanges)
        #expect(event.volumeMl == 440)
        #expect(try Self.drinks(in: context).count == 1)
        try context.save()
        #expect(try Self.drinks(in: saved).map(\.volumeMl) == [440])
    }

    @Test func apply_throws_withoutChanges_whenAFetchFails() throws {
        _ = insertDrink(1, volume: 330)
        try context.save()
        #expect(throws: RestoreError.readFailed) {
            try RestoreMerge.apply(MergePlanTests.records([MergePlanTests.drink(1)]), in: context, fetch: { _ in throw Failure() })
        }
        #expect(!context.hasChanges)
        #expect(try Self.drinks(in: context).map(\.volumeMl) == [330])
    }
}
