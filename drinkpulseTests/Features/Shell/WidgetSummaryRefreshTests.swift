import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// What makes the shell refresh the widget's file. The modifier runs in a real window, and the test sets the
/// scene phase in its environment, because a unit test cannot send the app to the background. Grams mode, DE
/// male, Wednesday 16 December 2026 in Warsaw. A class, so that `deinit` can delete what a test leaves.
@MainActor
@Suite(.serialized)
final class WidgetSummaryRefreshTests {
    nonisolated private static let zone = "Europe/Warsaw"
    /// So long that a test never sees the end of it: what is written was written without the delay.
    private static let endless = Duration.seconds(600)

    @MainActor @Observable
    final class Phase {
        var value: ScenePhase
        init(_ value: ScenePhase) { self.value = value }
    }

    private struct Shell: View {
        let phase: Phase
        let refresh: WidgetSummaryRefresh
        let dates: DateSource

        var body: some View {
            Text(verbatim: "Shell")
                .modifier(refresh)
                .environment(\.dateSource, dates)
                .environment(\.scenePhase, phase.value)
        }
    }

    private let folder: URL
    let file: WidgetSummaryFile
    private let container: ModelContainer
    let reloader = FakeWidgetReloader()
    /// Of the widget that reads the store itself.
    let storeReloader = FakeWidgetReloader()
    let backgroundTasks = FakeBackgroundTasks()
    private let suite = "widget-refresh-\(UUID().uuidString)"
    private let defaults: UserDefaults
    var now = TestZone.date(zone, 2026, 12, 16, 15)
    private var windows: [UIWindow] = []

    var context: ModelContext { container.mainContext }

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: suite)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        file = WidgetSummaryFile(url: folder.appending(path: "widget-summary.json"))
        defaults = try #require(UserDefaults(suiteName: suite))
        defaults.set(true, forKey: AppStorageKeys.onboardingDone)
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        // Only a save that a test makes counts.
        container.mainContext.autosaveEnabled = false
        container.mainContext.insert(UserProfile(guidelineChoice: .de, alcoholUnit: .grams))
        try container.mainContext.save()
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
        // Best effort: a folder left behind in tmp does not affect another test.
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: - Helpers

    private var showsLockScreenAmounts: Bool {
        guard case .summary(let summary) = file.read() else { return false }
        return summary.showsLockScreenAmounts == true
    }

    func makeService(delay: Duration = .milliseconds(50), file: WidgetSummaryFile?) -> WidgetSummaryService {
        WidgetSummaryService(file: file, reloader: reloader, delay: delay)
    }

    /// The same service for every window of a test, as in the app.
    @discardableResult
    func showWindow(_ value: ScenePhase, _ service: WidgetSummaryService) async throws -> Phase {
        let phase = Phase(value)
        let storeWidgets = StoreWidgetReloadService(reloader: storeReloader)
        let dates = DateSource(now: { self.now }, calendar: { TestZone.calendar(Self.zone) })
        let scenes = UIApplication.shared.connectedScenes
        let window = UIWindow(windowScene: try #require(scenes.compactMap { $0 as? UIWindowScene }.first))
        window.rootViewController = UIHostingController(
            rootView: Shell(phase: phase, refresh: WidgetSummaryRefresh(service: service, storeWidgets: storeWidgets,
                                                                        defaults: defaults, backgroundTasks: backgroundTasks),
                            dates: dates).modelContainer(container)
        )
        window.makeKeyAndVisible()
        windows.append(window)
        try await settle()
        return phase
    }

    func closeWindows() {
        for window in windows {
            window.isHidden = true
            window.rootViewController = nil
        }
    }

    /// Much longer than the short delay of the service.
    func settle() async throws { try await Task.sleep(for: .milliseconds(600)) }

    func set(_ phase: Phase, _ value: ScenePhase) async throws {
        phase.value = value
        try await settle()
    }

    nonisolated static func drink(at date: Date) -> ConsumptionEvent {
        ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: 20 / (500 * 0.789),
                         category: .beer, icon: "🍺", timeZoneIdentifier: zone)
    }

    private var hasFile: Bool { FileManager.default.fileExists(atPath: file.url.path) }
    var todayText: String? {
        guard case .summary(let summary) = file.read() else { return nil }
        return summary.days.first?.today.text
    }

    // MARK: - Changes while the app is open

    @Test func launch_writesTheFile() async throws {
        defer { closeWindows() }
        try await showWindow(.active, makeService(file: file))
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 1)
    }

    @Test func save_writesTheNewAmount() async throws {
        defer { closeWindows() }
        try await showWindow(.active, makeService(file: file))
        context.insert(Self.drink(at: now))
        try context.save()
        try await settle()
        #expect(todayText == "20.0 g")
        #expect(reloader.reloads == 2)
    }

    /// A save that changes nothing in the widget.
    @Test func save_unchangedSummary_doesNotReload() async throws {
        defer { closeWindows() }
        try await showWindow(.active, makeService(file: file))
        context.insert(DrinkTemplate.previewBeer)
        try context.save()
        try await settle()
        #expect(reloader.reloads == 1)
    }

    /// As the migration of a recovered copy does.
    @Test func save_offTheMainThread_writesTheNewAmount() async throws {
        defer { closeWindows() }
        try await showWindow(.active, makeService(file: file))
        let (container, date) = (container, now)
        try await Task.detached {
            let other = ModelContext(container)
            other.insert(Self.drink(at: date))
            try other.save()
        }.value
        try await settle()
        #expect(todayText == "20.0 g")
    }

    @Test func onboardingFlag_writesTheFile_andRemovesIt() async throws {
        defer { closeWindows() }
        defaults.set(false, forKey: AppStorageKeys.onboardingDone)
        try await showWindow(.active, makeService(file: file))
        #expect(!hasFile)
        #expect(reloader.reloads == 0)
        defaults.set(true, forKey: AppStorageKeys.onboardingDone)
        try await settle()
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 1)
        defaults.set(false, forKey: AppStorageKeys.onboardingDone)
        try await settle()
        #expect(!hasFile)
        #expect(reloader.reloads == 2)
    }

    @Test func lockScreenSetting_updatesTheFile() async throws {
        defer { closeWindows() }
        let key = AppStorageKeys.lockScreenAmounts
        try await showWindow(.active, WidgetSummaryService(file: file, reloader: reloader, delay: .milliseconds(50),
                                                           showsLockScreenAmounts: { [defaults] in defaults.bool(forKey: key) }))
        #expect(!showsLockScreenAmounts)
        defaults.set(true, forKey: key)
        try await settle()
        #expect(showsLockScreenAmounts)
        #expect(reloader.reloads == 2)
    }

    // MARK: - Becoming active

    /// The widget may have found the file locked and then shows "Open DrinkPulse to update".
    @Test func becomingActive_unchangedSummary_reloadsOnce() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        try await set(phase, .background)
        #expect(reloader.reloads == 1)
        try await set(phase, .inactive)
        #expect(reloader.reloads == 1)
        try await set(phase, .active)
        #expect(reloader.reloads == 2)
    }

    @Test func becomingActive_changedSummary_reloadsOnce() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(file: file))
        try await set(phase, .background)
        now = TestZone.date(Self.zone, 2026, 12, 17, 9)
        context.insert(Self.drink(at: now))
        try await set(phase, .active)
        #expect(todayText == "20.0 g")
        #expect(reloader.reloads == 2)
        // The reload for the activation is used up.
        try context.save()
        try await settle()
        #expect(reloader.reloads == 2)
    }

    /// The shell appears after the store has opened, so the scene is often active before it.
    @Test func launch_whileActive_withTheFileOfAnEarlierLaunch_reloadsOnce() async throws {
        defer { closeWindows() }
        try await showWindow(.active, makeService(file: file))
        closeWindows()
        #expect(reloader.reloads == 1)
        try await showWindow(.active, makeService(file: file))
        #expect(reloader.reloads == 2)
    }

    @Test func becomingActive_notOnboarded_orWithoutAnAppGroup_doesNotReload() async throws {
        defer { closeWindows() }
        let withoutFile = try await showWindow(.background, makeService(file: nil))
        try await set(withoutFile, .active)
        closeWindows()
        defaults.set(false, forKey: AppStorageKeys.onboardingDone)
        let notOnboarded = try await showWindow(.background, makeService(file: file))
        try await set(notOnboarded, .active)
        #expect(!hasFile)
        #expect(reloader.reloads == 0)
    }

    // MARK: - In the background

    @Test func goingToTheBackground_writesAnUnsavedDrink_withoutTheDelay() async throws {
        defer { closeWindows() }
        let phase = try await showWindow(.active, makeService(delay: Self.endless, file: file))
        #expect(!hasFile)
        context.insert(Self.drink(at: now))
        try await set(phase, .background)
        #expect(context.hasChanges)
        #expect(todayText == "20.0 g")
    }

    @Test func save_inTheBackground_writesWithoutTheDelay() async throws {
        defer { closeWindows() }
        try await showWindow(.background, makeService(delay: Self.endless, file: file))
        context.insert(Self.drink(at: now))
        try context.save()
        try await settle()
        #expect(todayText == "20.0 g")
    }

    /// The user goes Home while the delete waits for Apple Health. One reload: for `everything` a file with
    /// 0.0 g between the save and the reset of the onboarding flag would make it two.
    @Test(arguments: DeleteAllData.Scope.allCases)
    func deleteData_thatEndsInTheBackground_removesTheAmounts(_ scope: DeleteAllData.Scope) async throws {
        defer { closeWindows() }
        context.insert(Self.drink(at: now))
        try context.save()
        let phase = try await showWindow(.active, makeService(delay: Self.endless, file: file))
        var reloadsBefore = 0
        let outcome = await DeleteAllData.run(
            scope, in: context, healthService: nil, recoveryRoot: folder.appending(path: "recovered"),
            backupRoot: folder.appending(path: "backups"), tempRoot: folder, removeOldStore: { true },
            suspendRecovery: {
                phase.value = .background
                // `try?`: only a cancelled test ends the wait early.
                try? await self.settle()
                #expect(self.todayText == "20.0 g")
                reloadsBefore = self.reloader.reloads
            },
            resetOnboarding: { self.defaults.set(false, forKey: AppStorageKeys.onboardingDone) }
        )
        #expect(outcome == .deleted(healthRemovalIncomplete: false, copiesRemain: false))
        try await settle()
        switch scope {
        case .drinks: #expect(todayText == "0.0 g")
        case .everything: #expect(!hasFile)
        }
        #expect(reloader.reloads == reloadsBefore + 1)
    }
}
