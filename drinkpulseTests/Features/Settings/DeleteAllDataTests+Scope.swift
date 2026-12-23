import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// What each scope of a delete keeps. Everything outside of the profile and the onboarding flag is
/// the same for both.
extension DeleteAllDataTests {

    @Test func run_drinks_keepsTheProfile() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        #expect(await fx.run(.drinks) == Self.complete)

        #expect(try counts(in: fx.container) == Counts(events: 0, templates: 0, profiles: 1))
        let profile = try #require(try ModelContext(fx.container).fetch(FetchDescriptor<UserProfile>()).first)
        #expect(profile.bodyWeightKg == 95)
        #expect(profile.biologicalSex == .female)
        #expect(profile.guidelineChoice == .us)
        #expect(profile.currency == "EUR")
        #expect(profile.modifiedDate == Date(timeIntervalSince1970: 1_000), "The user edited nothing")
    }

    @Test func run_drinks_neverResetsOnboarding() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run(.drinks)

        #expect(fx.flag.count == 0)
        #expect(fx.saved.count == 1)
    }

    /// A copy that stays could offer the deleted drinks again on Today.
    @Test func run_drinks_removesSamples_copies_andBackups() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run(.drinks)

        #expect(fx.store.samplesByEvent.isEmpty)
        #expect(!fx.folders.exists(fx.folders.recovery))
        #expect(!fx.folders.exists(fx.folders.backup))
        #expect(fx.folders.temporaryNames.isEmpty)
    }

    @Test(arguments: DeleteAllData.Scope.allCases)
    func run_callsDidSave_beforeTheFolders(_ scope: DeleteAllData.Scope) async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run(scope)

        #expect(fx.saved.count == 1)
        #expect(fx.saved.recoveryExisted)
        #expect(fx.saved.backupExisted)
        #expect(!fx.folders.exists(fx.folders.recovery))
        #expect(!fx.folders.exists(fx.folders.backup))
    }

    @Test(arguments: DeleteAllData.Scope.allCases)
    func run_keepsEverything_whenSaveThrows(_ scope: DeleteAllData.Scope) async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        #expect(await fx.run(scope) { _ in throw SaveFailure() } == .storeFailed)

        #expect(try counts(in: fx.container) == Counts(events: 2, templates: 1, profiles: 1))
        #expect(!fx.context.hasChanges, "The delete was rolled back")
        #expect(fx.folders.exists(fx.folders.recovery))
        #expect(fx.folders.exists(fx.folders.backup))
        #expect(fx.folders.temporaryNames.count == 2)
        #expect(fx.flag.count == 0)
        #expect(fx.saved.count == 0)
    }

    @Test func run_drinks_reportsWhatRemains() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.store.status = .denied
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o555], ofItemAtPath: fx.folders.recovery.appendingPathComponent("copy").path
        )

        #expect(await fx.run(.drinks) == .deleted(healthRemovalIncomplete: true, copiesRemain: true))

        #expect(try counts(in: fx.container) == Counts(events: 0, templates: 0, profiles: 1))
    }

    @Test func run_drinks_createsNoProfile_whenNoneExists() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.context.delete(fx.profile)
        try fx.context.save()

        #expect(await fx.run(.drinks) == Self.complete)

        #expect(try counts(in: fx.container) == Counts())
    }
}
