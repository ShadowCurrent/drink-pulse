import Accessibility
import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-03 Task 2: the restore as the screen sees it.
extension RecoveredDataModelTests {

    @Test func restore_showsTheResult_andMarksHandled() async throws {
        let records = MergePlanTests.records([MergePlanTests.drink(1), MergePlanTests.drink(2)], profile: Self.profile)
        try await Harness.opened(records, prepare: { Self.insertDrink(1, into: $0) }) { harness in
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            let result = try #require(harness.copy?.result)
            #expect(result.added == 1)
            #expect(result.skipped == 1)
            #expect(result.profileRestored)
            #expect(harness.savedDrinkCount == 2)
            #expect(harness.manifest().handledAt == harness.now)
            #expect(harness.copy?.entry.handledAt == harness.now)
            #expect(harness.model.unhandled.isEmpty)
            #expect(harness.model.handled.count == 1)
            #expect(harness.copy?.activity == nil)
            #expect(harness.spoken == [RecoveredDataText().restoreAnnouncement(result)])
            #expect(harness.announcements.first?.accessibilitySpeechAnnouncementPriority == .high)
        }
    }

    @Test func restore_marksHandled_onlyAfterTheSave() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            var handledAtSave: Date?? = .none
            await harness.model.restore(Harness.newest, in: harness.context, save: { context in
                handledAtSave = .some(harness.manifest().handledAt)
                try context.save()
            })?.value
            #expect(handledAtSave == .some(nil))
            #expect(harness.manifest().handledAt != nil)
        }
    }

    @Test func restore_failure_keepsThePreview_andTheCopyUnhandled() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            await harness.model.restore(
                Harness.newest, in: harness.context, save: { _ in throw Harness.SaveFailure() }
            )?.value
            #expect(harness.copy?.result == nil)
            #expect(harness.copy?.preview?.new == 2)
            #expect(harness.copy?.status == RecoveredStatus(kind: .failure, text: RecoveredDataText.restoreFailed))
            #expect(harness.copy?.activity == nil)
            #expect(harness.manifest().handledAt == nil)
            #expect(harness.model.unhandled.count == 1)
            #expect(harness.savedDrinkCount == 0)
            #expect(harness.spoken == [RecoveredDataText.restoreFailed])
        }
    }

    @Test func restore_startsOnce_onADoubleCall() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            let first = harness.model.restore(Harness.newest, in: harness.context)
            #expect(harness.copy?.activity == .restoring)
            #expect(harness.model.restore(Harness.newest, in: harness.context) == nil)
            await first?.value
            #expect(first != nil)
            #expect(harness.savedDrinkCount == 2)
            #expect(harness.announcements.count == 1)
        }
    }

    /// The model owns the task. The next screen of the copy still shows how the restore ended.
    @Test func restore_continues_whenTheScreenIsLeft() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            let restore = harness.model.restore(Harness.newest, in: harness.context)
            harness.model.screenDisappeared(Harness.newest)
            await restore?.value
            #expect(harness.savedDrinkCount == 2)

            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            #expect(harness.copy?.result?.added == 2)
        }
    }

    /// The drinks are saved, so the summary is true; only the 30 days have not started.
    @Test func restore_keepsTheSummary_whenWritingTheDateFails() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            try harness.lockCopy()
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            #expect(harness.copy?.result?.added == 2)
            #expect(harness.copy?.entry.handledAt == nil)
            #expect(harness.copy?.entry.deletedAfter == nil)
            #expect(harness.model.unhandled.count == 1)
            #expect(harness.copy?.status == nil)
        }
    }

    /// Going back and opening the copy again shows the preview, now with nothing to add.
    @Test func secondRestore_ofAHandledCopy_offersNothingNew() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            harness.model.screenAppeared(Harness.newest, isNew: false, in: harness.context)
            #expect(harness.copy?.result != nil, "Coming back from another tab keeps the summary")

            harness.model.screenDisappeared(Harness.newest)
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            #expect(harness.copy?.result == nil)
            #expect(harness.copy?.preview?.offer == .nothing)
            #expect(harness.copy?.preview?.existing == 2)
            #expect(harness.copy?.preview?.handledAt == harness.now)
        }
    }

    /// D-06: every restore writes the date again.
    @Test func restore_ofAHandledCopy_writesTheDateAgain() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            for event in try harness.context.fetch(FetchDescriptor<ConsumptionEvent>()) { harness.context.delete(event) }
            harness.now += 86_400
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            #expect(harness.copy?.result?.added == 2)
            #expect(harness.manifest().handledAt == harness.now)
        }
    }

    @Test func restore_doesNothing_forAnUnreadableCopy() async throws {
        try await Harness.with([Harness.newest: nil]) { harness in
            await harness.model.start()
            #expect(harness.model.restore(Harness.newest, in: harness.context) == nil)
            #expect(harness.copy?.activity == nil)
            #expect(harness.model.restore("unknown", in: harness.context) == nil)
        }
    }
}
