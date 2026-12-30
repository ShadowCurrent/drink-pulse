import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-03 Task 2: which copies the app shows, what it says about them and what a restore does.
@MainActor
struct RecoveredDataModelTests {

    typealias Harness = RecoveredDataHarness
    typealias Plan = MergePlanTests

    static let twoDrinks = Plan.records([Plan.drink(1), Plan.drink(2, at: Plan.date.addingTimeInterval(86_400))])
    static let profile = ProfileRecord(from: UserProfile(bodyWeightKg: 61, biologicalSex: .female))

    static func insertDrink(_ number: Int, into context: ModelContext) {
        let event = ConsumptionEvent(consumptionDate: Plan.date, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        event.uuid = Plan.id(number)
        context.insert(event)
    }

    // MARK: - Listing

    @Test func start_readsCopiesOneAfterAnother_newestFirst() async throws {
        let copies = [Harness.oldest: Self.twoDrinks, Harness.newest: Self.twoDrinks, Harness.middle: Self.twoDrinks]
        try await Harness.with(copies) { harness in
            await harness.model.start()
            let order = [Harness.newest, Harness.middle, Harness.oldest]
            #expect(harness.reads == order.flatMap { ["begin \($0)", "end \($0)"] })
            #expect(harness.model.unhandled.map(\.id) == order)
        }
    }

    @Test func start_readsEachCopyOnce_whenCalledTwice() async throws {
        try await Harness.with([Harness.newest: Self.twoDrinks]) { harness in
            async let first: Void = harness.model.start()
            async let second: Void = harness.model.start()
            _ = await (first, second)
            await harness.model.start()
            #expect(harness.reads.count == 2)
        }
    }

    @Test func start_removesTheScratchOfAnEndedProcess() async throws {
        try await Harness.with([Harness.newest: Self.twoDrinks]) { harness in
            _ = try RecoveredScratch.makeFolder(in: harness.fixture.scratchRoot)
            await harness.model.start()
            #expect(try harness.fixture.names(in: harness.fixture.scratchRoot).isEmpty)
            #expect(harness.model.unhandled.count == 1)
        }
    }

    @Test func copies_areHidden_untilTheirContentIsKnown() async throws {
        try await Harness.with([Harness.newest: Self.twoDrinks]) { harness in
            harness.gate.close()
            let start = Task { await harness.model.start() }
            for _ in 0..<400 where harness.reads.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
            #expect(harness.copy?.activity == .reading)
            #expect(harness.model.unhandled.isEmpty)
            harness.gate.open()
            await start.value
            #expect(harness.copy?.activity == nil)
            #expect(harness.model.unhandled.count == 1)
        }
    }

    @Test func emptyCopy_isNeverVisible_andStaysOnDisk() async throws {
        try await Harness.with([Harness.newest: Plan.records()]) { harness in
            await harness.model.start()
            #expect(harness.copy?.content != nil)
            #expect(harness.model.unhandled.isEmpty)
            #expect(harness.model.handled.isEmpty)
            #expect(harness.fixture.catalog.entries().count == 1)
        }
    }

    @Test func unhandled_andHandled_areSeparate() async throws {
        try await Harness.with([Harness.newest: Self.twoDrinks, Harness.oldest: Self.twoDrinks]) { harness in
            try harness.fixture.catalog.markHandled(Harness.oldest, at: harness.now)
            await harness.model.start()
            #expect(harness.model.unhandled.map(\.id) == [Harness.newest])
            #expect(harness.model.handled.map(\.id) == [Harness.oldest])
        }
    }

    @Test func unreadableCopy_isVisible() async throws {
        try await Harness.with([Harness.newest: nil]) { harness in
            await harness.model.start()
            #expect(harness.model.unhandled.map(\.id) == [Harness.newest])
            #expect(harness.copy?.records == nil)
        }
    }

    @Test func withoutARoot_thereAreNoCopies() async {
        let model = RecoveredDataModel(catalog: nil, loader: nil)
        await model.start()
        #expect(model.copies.isEmpty)
    }

    /// A copy that Delete All Data removed goes away; the known ones are not read again.
    @Test func reload_dropsMissingCopies_andReadsOnlyNewOnes() async throws {
        try await Harness.with([Harness.newest: Self.twoDrinks, Harness.oldest: Self.twoDrinks]) { harness in
            await harness.model.start()
            try FileManager.default.removeItem(at: harness.fixture.folder(Harness.newest))
            try harness.fixture.addPlaceholder(Harness.middle)
            harness.setContent(Self.twoDrinks, of: Harness.middle)
            await harness.model.reload()
            #expect(harness.model.unhandled.map(\.id) == [Harness.middle, Harness.oldest])
            #expect(harness.reads.count { $0 == "begin \(Harness.oldest)" } == 1)
            #expect(harness.model.screenAppeared(Harness.newest, isNew: false, in: harness.context) == false)
        }
    }

    // MARK: - Preview

    @Test func preview_numbersAddUp() async throws {
        let records = Plan.records([Plan.drink(1), Plan.drink(2), Plan.drink(3, volume: -1)])
        try await Harness.opened(records, prepare: { Self.insertDrink(1, into: $0) }) { harness in
            let preview = try #require(harness.copy?.preview)
            #expect(preview.drinks == 3)
            #expect(preview.new == 1)
            #expect(preview.existing == 1)
            #expect(preview.rejected == 1)
            #expect(preview.dateRange == Plan.date...Plan.date)
        }
    }

    @Test func preview_countsTemplatesThatCannotBeRestored_onTheirOwn() async throws {
        let records = Plan.records([Plan.drink(1)], templates: [Plan.template(2), Plan.template(3, volume: 0)])
        try await Harness.opened(records) { harness in
            let preview = try #require(harness.copy?.preview)
            #expect(preview.templates == 2)
            #expect(preview.rejectedTemplates == 1)
            #expect(preview.rejected == 0)
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            #expect(harness.copy?.result?.templatesAdded == 1)
            #expect(harness.copy?.result?.rejectedTemplates == 1)
        }
    }

    enum OfferCase: String, CaseIterable, Sendable, CustomTestStringConvertible {
        case newDrinks, newDrinksAndProfile, newDrinksButProfileInApp, profileOnly, templatesOnly, nothing

        var testDescription: String { rawValue }
        var appHasProfile: Bool { [.newDrinksButProfileInApp, .templatesOnly, .nothing].contains(self) }

        @MainActor var records: RecoveredRecords {
            switch self {
            case .newDrinks: twoDrinks
            case .newDrinksAndProfile, .newDrinksButProfileInApp: Plan.records([Plan.drink(1)], profile: profile)
            case .profileOnly: Plan.records(templates: [Plan.template(1)], profile: profile)
            case .templatesOnly: Plan.records(templates: [Plan.template(1)])
            case .nothing: Plan.records(profile: profile)
            }
        }

        var offer: RecoveredPreview.Offer {
            switch self {
            case .newDrinks: .drinks(2)
            case .newDrinksAndProfile, .newDrinksButProfileInApp: .drinks(1)
            case .profileOnly: .profile
            case .templatesOnly: .templates
            case .nothing: .nothing
            }
        }

        var note: RecoveredPreview.ProfileNote? {
            switch self {
            case .newDrinks, .templatesOnly: nil
            case .newDrinksAndProfile, .profileOnly: .restoredToo
            case .newDrinksButProfileInApp, .nothing: .currentStays
            }
        }
    }

    @Test(arguments: OfferCase.allCases)
    func preview_offer_isDrinks_profile_templates_orNothing(_ example: OfferCase) async throws {
        try await Harness.opened(example.records, prepare: { context in
            if example.appHasProfile { context.insert(UserProfile()) }
        }) { harness in
            let preview = try #require(harness.copy?.preview)
            #expect(preview.offer == example.offer)
            #expect(preview.profileNote == example.note)
            #expect(preview.hasProfile == (example.note != nil))
        }
    }

    @Test func preview_isComputedAgain_afterADrinkWasDeleted() async throws {
        try await Harness.opened(Self.twoDrinks, prepare: { Self.insertDrink(1, into: $0) }) { harness in
            #expect(harness.copy?.preview?.new == 1)
            for event in try harness.context.fetch(FetchDescriptor<ConsumptionEvent>()) { harness.context.delete(event) }
            harness.model.screenAppeared(Harness.newest, isNew: false, in: harness.context)
            #expect(harness.copy?.preview?.new == 2)
        }
    }

    /// Without the current data there is no honest number: no preview, and a failure is shown.
    @Test func preview_isMissing_whenTheCurrentDataCannotBeRead() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            harness.model.refreshPreview(Harness.newest, in: harness.context, fetch: { _ in throw Harness.SaveFailure() })
            #expect(harness.copy?.preview == nil)
            #expect(harness.copy?.status?.kind == .failure)
        }
    }
}
