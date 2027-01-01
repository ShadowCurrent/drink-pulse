import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Regression for the Delete All Data crash (2026-12-05): a History row rendered from a stale
/// `@Query` array read an attribute of an event that was deleted and saved, and SwiftData
/// trapped. `isDetached` is the signal the row checks before reading anything.
@MainActor
struct ConsumptionEventDetachedTests {
    private func savedEvents(count: Int) throws -> (ModelContainer, ModelContext, [ConsumptionEvent]) {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let writer = ModelContext(container)
        for _ in 0..<count {
            writer.insert(ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺"))
        }
        try writer.save()
        let context = container.mainContext
        return (container, context, try context.fetch(FetchDescriptor<ConsumptionEvent>()))
    }

    @Test func isDetached_isFalse_forAFetchedEvent() throws {
        let (container, _, events) = try savedEvents(count: 2)
        _ = container
        #expect(events.allSatisfy { !$0.isDetached })
    }

    @Test func isDetached_isFalse_whileTheDeleteIsUnsaved() throws {
        let (container, context, events) = try savedEvents(count: 2)
        _ = container
        for event in events { context.delete(event) }
        #expect(events.allSatisfy { !$0.isDetached })
    }

    @Test func isDetached_isTrue_afterTheDeleteIsSaved() throws {
        let (container, context, events) = try savedEvents(count: 2)
        _ = container
        for event in events { context.delete(event) }
        try context.save()
        #expect(events.allSatisfy { $0.isDetached })
    }

    @Test func isDetached_isTrue_afterDeleteAllData() async throws {
        let (container, context, events) = try savedEvents(count: 3)
        _ = container
        let folders = DeleteAllDataTests.Folders()
        try folders.fill()
        defer { folders.remove() }
        let outcome = await DeleteAllData.run(
            .everything, in: context, healthService: nil, recoveryRoot: folders.recovery, backupRoot: folders.backup,
            tempRoot: folders.temp, removeOldStore: { true }, suspendRecovery: {}, resetOnboarding: {}
        )
        #expect(outcome == DeleteAllDataTests.complete)
        #expect(events.allSatisfy { $0.isDetached })
    }
}
