import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Grams mode, DE male: 24 g a day and 120 g a week. "Now" is Wednesday 16 December 2026, 15:00, in
/// Warsaw unless a test moves it. A class, so that `deinit` can delete the folder of each test.
@MainActor
final class WidgetSummaryServiceTests {
    static let zone = "Europe/Warsaw"

    let folder: URL
    let file: WidgetSummaryFile
    let container: ModelContainer
    let reloader = FakeWidgetReloader()
    let profile = UserProfile(guidelineChoice: .de, alcoholUnit: .grams)
    var now = TestZone.date(zone, 2026, 12, 16, 15)
    var onboardingDone = true
    /// The service reads the date once for each summary it calculates.
    var calculations = 0

    var context: ModelContext { container.mainContext }
    var dates: DateSource {
        DateSource(now: {
            self.calculations += 1
            return self.now
        }, calendar: { TestZone.calendar(Self.zone) })
    }

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "widget-service-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        file = WidgetSummaryFile(url: folder.appending(path: "widget-summary.json"))
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.insert(profile)
        try container.mainContext.save()
    }

    deinit {
        // Best effort: a folder left behind in tmp does not affect another test.
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
        try? FileManager.default.removeItem(at: folder)
    }

    func makeService(file: WidgetSummaryFile?) -> WidgetSummaryService {
        WidgetSummaryService(file: file, reloader: reloader, delay: .milliseconds(20))
    }

    func refresh(_ service: WidgetSummaryService, in other: ModelContext? = nil) {
        service.refresh(context: other ?? context, onboardingDone: onboardingDone, dates: dates)
    }

    func schedule(_ service: WidgetSummaryService) {
        service.scheduleRefresh(context: context, onboardingDone: { self.onboardingDone }, dates: dates)
    }

    /// Much longer than the delay of the service.
    func waitForScheduled() async throws {
        try await Task.sleep(for: .milliseconds(400))
    }

    /// Saved, like every drink the app logs.
    @discardableResult
    func logDrink(grams: Double = 20) throws -> ConsumptionEvent {
        let event = ConsumptionEvent(consumptionDate: now, volumeMl: 500, abv: grams / (500 * 0.789),
                                     category: .beer, icon: "🍺", timeZoneIdentifier: Self.zone)
        context.insert(event)
        try context.save()
        return event
    }

    func setFolder(_ permissions: Int) throws {
        try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: folder.path)
    }

    var written: WidgetSummary? {
        guard case .summary(let summary) = file.read() else { return nil }
        return summary
    }
    var todayText: String? { written?.days.first?.today.text }

    // MARK: - Writing

    @Test func refresh_writesTheFile_andReloadsOnce() throws {
        refresh(makeService(file: file))
        #expect(written?.days.count == WidgetSummary.dayCount)
        #expect(todayText == "0.0 g")
        #expect(written?.days.first?.today.limitText == "24.0 g")
        #expect(reloader.reloads == 1)
    }

    /// The deleted file shows that the second call does not write.
    @Test func refresh_unchanged_neitherWritesNorReloads() throws {
        let service = makeService(file: file)
        refresh(service)
        try file.remove()
        now += 60
        refresh(service)
        #expect(file.read() == .missing)
        #expect(reloader.reloads == 1)
    }

    @Test func refresh_unchangedAfterALaunch_doesNotReload() throws {
        try logDrink(grams: 20.0 / 3)
        refresh(makeService(file: file))
        refresh(makeService(file: file))
        #expect(reloader.reloads == 1)
    }

    @Test func refresh_afterADrink_writesTheNewAmount() throws {
        let service = makeService(file: file)
        refresh(service)
        #expect(todayText == "0.0 g")
        try logDrink()
        refresh(service)
        #expect(todayText == "20.0 g")
        #expect(reloader.reloads == 2)
    }

    /// The app can go to the background before the store is saved.
    @Test func refresh_includesADrinkThatIsNotSavedYet() throws {
        context.autosaveEnabled = false
        context.insert(ConsumptionEvent(consumptionDate: now, volumeMl: 500, abv: 20 / (500 * 0.789),
                                        category: .beer, icon: "🍺", timeZoneIdentifier: Self.zone))
        refresh(makeService(file: file))
        #expect(context.hasChanges)
        #expect(todayText == "20.0 g")
    }

    @Test func refresh_afterADeletedDrink_writesTheNewAmount() throws {
        let service = makeService(file: file)
        let event = try logDrink()
        refresh(service)
        #expect(todayText == "20.0 g")
        context.delete(event)
        try context.save()
        refresh(service)
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 2)
    }

    @Test func refresh_afterAUnitChange_writesTheNewText() throws {
        let service = makeService(file: file)
        try logDrink()
        refresh(service)
        profile.alcoholUnit = .standardDrinks
        try context.save()
        refresh(service)
        #expect(todayText == "2.0 std")
        #expect(reloader.reloads == 2)
    }

    @Test func refresh_onTheNextDay_movesTheFirstDay() throws {
        let service = makeService(file: file)
        try logDrink()
        refresh(service)
        now = TestZone.date(Self.zone, 2026, 12, 17, 0)
        refresh(service)
        #expect(written?.days.first?.start == now)
        #expect(todayText == "0.0 g")
        #expect(written?.days.first?.sevenDays.text == "20.0 g")
        #expect(reloader.reloads == 2)
    }

    // MARK: - Onboarding and Delete Data

    @Test func refresh_notOnboarded_removesTheFile_andReloads() throws {
        let service = makeService(file: file)
        refresh(service)
        onboardingDone = false
        refresh(service)
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
        #expect(reloader.reloads == 2)
        // Onboarding again, with the same summary as before.
        onboardingDone = true
        refresh(service)
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 3)
    }

    @Test func refresh_notOnboarded_withoutAFile_doesNotReload() {
        onboardingDone = false
        refresh(makeService(file: file))
        #expect(file.read() == .missing)
        #expect(reloader.reloads == 0)
    }

    @Test func refresh_notOnboarded_failedRemoval_triesAgain() throws {
        let service = makeService(file: file)
        refresh(service)
        onboardingDone = false
        try setFolder(0o500)
        refresh(service)
        #expect(written != nil)
        #expect(reloader.reloads == 1)
        try setFolder(0o700)
        refresh(service)
        #expect(file.read() == .missing)
        #expect(reloader.reloads == 2)
    }

    @Test func refresh_afterDeletingOnlyTheDrinks_writesZeroWithTheLimits() async throws {
        let service = makeService(file: file)
        try logDrink()
        refresh(service)
        #expect(await deleteData(.drinks, service) == .deleted(healthRemovalIncomplete: false, copiesRemain: false))
        try await waitForScheduled()
        #expect(written?.days.first?.today == .init(text: "0.0 g", limitText: "24.0 g", fraction: 0))
        #expect(written?.days.first?.sevenDays == .init(text: "0.0 g", limitText: "120.0 g", fraction: 0))
    }

    /// Its save and the flag both schedule a refresh, in either order.
    @Test(arguments: [true, false])
    func deletingEverything_endsWithoutAFile(flagFirst: Bool) async throws {
        let service = makeService(file: file)
        try logDrink()
        refresh(service)
        if flagFirst {
            onboardingDone = false
            schedule(service)
        }
        #expect(await deleteData(.everything, service) == .deleted(healthRemovalIncomplete: false, copiesRemain: false))
        try await waitForScheduled()
        #expect(file.read() == .missing)
        #expect(reloader.reloads == 2)
    }

    /// The real delete, with the calls that `WidgetSummaryRefresh` makes for its saves and for the flag.
    private func deleteData(_ scope: DeleteAllData.Scope, _ service: WidgetSummaryService) async -> DeleteAllData.Outcome {
        await DeleteAllData.run(
            scope, in: context, healthService: nil, recoveryRoot: folder.appending(path: "recovered"),
            backupRoot: folder.appending(path: "backups"), tempRoot: folder, removeOldStore: { true },
            suspendRecovery: {},
            resetOnboarding: {
                self.onboardingDone = false
                self.schedule(service)
            },
            save: {
                try $0.save()
                self.schedule(service)
            }
        )
    }
}
