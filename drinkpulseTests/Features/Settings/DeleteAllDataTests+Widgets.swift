import Testing
@testable import drinkpulse

/// The widget counts in the store, so it has to read again after a delete.
extension DeleteAllDataTests {
    @Test(arguments: DeleteAllData.Scope.allCases)
    func run_reloadsTheWidgets_afterEveryOtherStep(_ scope: DeleteAllData.Scope) async throws {
        var fixture = try makeFixture()
        defer { fixture.folders.remove() }
        try fixture.folders.fill()
        let reloaded = fixture.reloaded
        fixture.removeOldStore = {
            #expect(reloaded.count == 0)
            return true
        }
        #expect(await fixture.run(scope) == Self.complete)
        #expect(reloaded.count == 1)
        #expect(!reloaded.recoveryExisted)
        #expect(!reloaded.backupExisted)
    }

    @Test func run_reloadsTheWidgets_alsoWhenCopiesRemain() async throws {
        var fixture = try makeFixture()
        defer { fixture.folders.remove() }
        fixture.removeOldStore = { false }
        #expect(await fixture.run() == .deleted(healthRemovalIncomplete: false, copiesRemain: true))
        #expect(fixture.reloaded.count == 1)
    }

    @Test func run_failedSave_doesNotReloadTheWidgets() async throws {
        let fixture = try makeFixture()
        defer { fixture.folders.remove() }
        #expect(await fixture.run(save: { _ in throw SaveFailure() }) == .storeFailed)
        #expect(fixture.reloaded.count == 0)
    }
}
