import SwiftUI
import SwiftData

/// Drives the logging haptic: a new value per logged drink.
private struct LogPulse: Equatable {
    let id: UUID
    let feedback: SensoryFeedback
}

struct RootShellView: View {
    @State private var selectedTab: AppTab = .home
    @State private var showAddDrink = false
    @State private var logPulse: LogPulse?
    @State private var warmTapArmed = UITestSeed.armWarmWeeklySummaryTap
    @State private var warmReminderTapArmed = UITestSeed.armWarmReminderTap
    @State private var warmLink = UITestSeed.warmLink
    @State private var hasEnteredBackground = false
    /// Recovered copies, above every screen that shows them. Read after the first frame.
    @State private var recoveredData = RecoveredDataModel.live()
    @State private var openForms = OpenForms()
    /// First run: onboarding is a full-screen cover over the shell (D0048-1).
    @State private var showsOnboarding = Self.startsWithOnboarding
    /// False while the first-run cover is up; Today's entrance plays when it turns true (D0048-12).
    @State private var firstRunRevealed = !Self.startsWithOnboarding
    #if DEBUG
    /// True while the Debug-only replay is up: Done saves nothing (plan 0052, D0052-1).
    @State private var onboardingRehearsal = false
    #endif
    @AppStorage(AppStorageKeys.onboardingDone) private var onboardingDone = false
    @AppStorage(AppStorageKeys.pendingAddDrink) private var pendingAddDrink = false
    @AppStorage(AppStorageKeys.pendingOpenInsights) private var pendingOpenInsights = false
    @AppStorage(UITestHealthStore.sampleCountKey) private var healthSampleCount = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @Environment(\.healthService) private var healthService

    private let reminderService = ReminderService.shared
    private let weeklySummaryService = WeeklySummaryService()

    var body: some View {
        UIKitTabShell(selection: $selectedTab, pages: [
            tabPage(.home, "tab.home", "house") { DashboardView() },
            tabPage(.insights, "tab.insights", "chart.bar") { InsightsView() },
            historyPage,
            tabPage(.settings, "tab.settings", "gearshape") { SettingsView() },
        ])
        .ignoresSafeArea()
        .accessibilityHidden(recoveredData.isSuspended)
        .overlay { if recoveredData.isSuspended { DeletingDataCover() } }
        // When no onboarding follows the delete, the actions that waited run now.
        .onChange(of: recoveredData.isSuspended) { _, isSuspended in
            openPendingScreens()
            // Without earlier drinks this cancels the weekly summary, which would come every week.
            if !isSuspended { Task { await weeklySummaryService.scheduleIfEnabled(context: modelContext) } }
        }
        .sensoryFeedback(trigger: logPulse) { _, new in new?.feedback }
        // One success haptic when onboarding's Done sets `onboardingDone` (D0048-14).
        .sensoryFeedback(trigger: onboardingDone) { old, new in !old && new ? .success : nil }
        .sheet(isPresented: $showAddDrink) {
            AddDrinkView()
        }
        .fullScreenCover(isPresented: $showsOnboarding, onDismiss: revealFirstRun) {
            OnboardingView(persistsProfile: !isRehearsal, onFinish: {
                if !isRehearsal { onboardingDone = true }
                showsOnboarding = false
            })
            .overlay(alignment: .topLeading) {
                if UITestSeed.isActive {
                    // UI-test probe inside the cover (the shell under it is not queryable): the
                    // shell's tab and Add Drink sheet state, so a test can pin D0048-3.
                    let shellState: String = "tab=\(selectedTab) sheet=\(showAddDrink)"
                    UITestProbe(identifier: "dp_shell_state", label: shellState)
                }
            }
        }
        .overlay(alignment: .topLeading) {
            if UITestSeed.isActive {
                UITestProbe(identifier: "dp_health_sample_count", label: "\(healthSampleCount)")
            }
        }
        .onOpenURL(perform: openLink)
        .onAppear {
            ShellStartup.run(context: modelContext)
            openPendingScreens()
            deleteProfileMidSessionIfUITest()
        }
        .refreshesWidgetSummary()
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                hasEnteredBackground = true
            }
            if phase == .active {
                if hasEnteredBackground { UITestSeed.switchZoneIfRequested() }
                deliverWarmLinkIfNeeded()
                deliverArmedWarmTapIfNeeded()
                deliverArmedReminderTapIfNeeded()
                Task { await reminderService.scheduleIfEnabled() }
                Task { await weeklySummaryService.scheduleIfEnabled(context: modelContext) }
            }
        }
        .onChange(of: selectedTab) { _, _ in
            ViewLoadNavigation.markRequested()
        }
        .task {
            for await _ in NotificationCenter.default.notifications(
                named: NotificationActionHandler.didTapReminder
            ) {
                requestAddDrink()
            }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(
                named: NotificationActionHandler.didTapWeeklySummary
            ) {
                guard !isCovered else { continue }
                pendingOpenInsights = false
                selectedTab = .insights
            }
        }
        .task { await recoveredData.start() }
        .modifier(shellEnvironment)
    }

    /// The environment the screens read. The root applies it for the Add Drink sheet and the
    /// onboarding cover; each tab page gets it again, as a `UIHostingController` root does not
    /// inherit this view's environment (ADR-0014).
    private var shellEnvironment: ShellEnvironment {
        #if DEBUG
        ShellEnvironment(
            modelContext: modelContext, healthService: healthService,
            firstRunRevealed: firstRunRevealed,
            addDrink: AddDrinkAction { showAddDrink = true },
            drinkLogged: DrinkLoggedAction { playLogFeedback(for: $0) },
            recoveredData: recoveredData,
            openForms: openForms,
            restartOnboarding: OnboardingRestartAction(action: restartOnboarding),
            replayOnboarding: OnboardingReplayAction(action: replayOnboarding)
        )
        #else
        ShellEnvironment(
            modelContext: modelContext, healthService: healthService,
            firstRunRevealed: firstRunRevealed,
            addDrink: AddDrinkAction { showAddDrink = true },
            drinkLogged: DrinkLoggedAction { playLogFeedback(for: $0) },
            recoveredData: recoveredData,
            openForms: openForms,
            restartOnboarding: OnboardingRestartAction(action: restartOnboarding)
        )
        #endif
    }

    /// History is the exception (ADR-0015): its navigation controller is owned by UIKit, and the
    /// shell environment is passed to it directly.
    private var historyPage: UIKitTabShell.Page {
        UIKitTabShell.Page(
            tab: .history, title: String(localized: "tab.history"), symbol: "clock",
            content: AnyView(HistoryHeader(environment: shellEnvironment).ignoresSafeArea())
        )
    }

    /// One tab page: its own navigation stack, with the shell environment injected.
    private func tabPage(
        _ tab: AppTab, _ titleKey: String.LocalizationValue, _ symbol: String,
        @ViewBuilder content: () -> some View
    ) -> UIKitTabShell.Page {
        UIKitTabShell.Page(
            tab: tab, title: String(localized: titleKey), symbol: symbol,
            content: AnyView(NavigationStack { content().syncsTabBarVisibility() }.modifier(shellEnvironment))
        )
    }

    private func playLogFeedback(for event: ConsumptionEvent) {
        logPulse = LogPulse(id: UUID(), feedback: LogFeedback.feedback(for: event, in: modelContext))
    }

    /// Onboarding shows at launch on a fresh install, or when a UI test forces it.
    private static var startsWithOnboarding: Bool {
        !UserDefaults.standard.bool(forKey: AppStorageKeys.onboardingDone) || UITestSeed.forceShowOnboarding
    }

    /// After the cover is dismissed: start Today's entrance, then run the actions that waited.
    private func revealFirstRun() {
        #if DEBUG
        onboardingRehearsal = false
        #endif
        firstRunRevealed = true
        openPendingScreens()
    }

    /// The cover is the Debug-only rehearsal (always false in Release).
    private var isRehearsal: Bool {
        #if DEBUG
        onboardingRehearsal
        #else
        false
        #endif
    }

    /// The first run again, after Delete All Data: Home under the cover and the entrance reset, so
    /// the reveal plays when the cover is dismissed. The cover follows `showsOnboarding` and not the
    /// stored flag, because a launch argument for the flag wins over the stored value.
    private func restartOnboarding() {
        selectedTab = .home
        firstRunRevealed = false
        showsOnboarding = true
    }

    #if DEBUG
    /// Debug-only replay (plan 0052, D0052-3): the same, but Done saves nothing.
    private func replayOnboarding() {
        onboardingRehearsal = true
        restartOnboarding()
    }
    #endif

    /// Onboarding or Delete All Data covers the app. Pending notification actions wait then
    /// (D0048-3): no sheet or tab change happens under a cover.
    private var isCovered: Bool { showsOnboarding || recoveredData.isSuspended }

    private func openPendingScreens() {
        openAddDrinkIfPending()
        openInsightsIfPending()
    }

    private func openLink(_ url: URL) {
        guard WidgetLink.isAddDrink(url) else { return }
        requestAddDrink()
    }

    /// The widget's link and the reminder both end here; `AddDrinkRequest` has the rule.
    private func requestAddDrink() {
        pendingAddDrink = true
        openAddDrinkIfPending()
    }

    private func openAddDrinkIfPending() {
        guard AddDrinkRequest.opensNow(
            isPending: &pendingAddDrink, isCovered: isCovered, isFormOpen: openForms.isFormOpen
        ) else { return }
        showAddDrink = true
    }

    private func openInsightsIfPending() {
        guard pendingOpenInsights, !isCovered else { return }
        pendingOpenInsights = false
        selectedTab = .insights
    }

    /// UI-test only: once the app returns from background, hands one weekly-summary tap to the
    /// UI-test notification center, which routes it like the system center would.
    private func deliverArmedWarmTapIfNeeded() {
        guard warmTapArmed, hasEnteredBackground else { return }
        warmTapArmed = false
        let center = UITestNotificationCenter()
        Task { await center.deliverTap(identifier: WeeklySummaryService.weeklySummaryIdentifier) }
    }

    /// UI-test only: the same for one tap on the daily reminder.
    private func deliverArmedReminderTapIfNeeded() {
        guard warmReminderTapArmed, hasEnteredBackground else { return }
        warmReminderTapArmed = false
        let center = UITestNotificationCenter()
        Task { await center.deliverTap(identifier: ReminderService.reminderIdentifier) }
    }

    /// UI-test only: the widget's link, as the system would deliver it to the running app.
    private func deliverWarmLinkIfNeeded() {
        guard hasEnteredBackground, let url = warmLink else { return }
        warmLink = nil
        openLink(url)
    }

    private func deleteProfileMidSessionIfUITest() {
        guard UITestSeed.isActive, UITestSeed.deleteProfileMidSession else { return }
        let existing = (try? modelContext.fetch(FetchDescriptor<UserProfile>())) ?? []
        for profile in existing {
            modelContext.delete(profile)
        }
        try? modelContext.save()
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(UserProfile.preview)
    return RootShellView().modelContainer(container)
}
