import Combine
import SwiftData
import SwiftUI

extension View {
    /// Keeps the file of the Home Screen widget up to date while the app runs. Used once, by the shell.
    func refreshesWidgetSummary() -> some View { modifier(WidgetSummaryRefresh()) }
}

/// One place for all changes, so that no screen has to know the widget.
///
/// Every window has its own modifier with the phase of that window, and all share the service. A window in
/// the background beside an active one does no harm: the same data gives the same summary. It can only make
/// a refresh come without the delay.
struct WidgetSummaryRefresh: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dateSource) private var dateSource
    /// Only tells that the flag changed; the refresh reads it itself.
    @AppStorage private var onboardingDone: Bool
    let service: WidgetSummaryService
    private let defaults: UserDefaults
    /// An app that is suspended while it writes or reads the store in the App Group is ended (ADR 0025).
    @State private var backgroundTask: SceneBackgroundTask

    /// Tests pass their own service, defaults and background tasks.
    init(service: WidgetSummaryService = .shared, defaults: UserDefaults = .standard,
         backgroundTasks: any BackgroundTaskProviding = SystemBackgroundTasks.shared) {
        self.service = service
        self.defaults = defaults
        _backgroundTask = State(initialValue: SceneBackgroundTask(provider: backgroundTasks))
        _onboardingDone = AppStorage(wrappedValue: false, AppStorageKeys.onboardingDone, store: defaults)
    }

    func body(content: Content) -> some View {
        content
            .onReceive(Self.saves) { schedule(isInBackground: scenePhase == .background) }
            // Also when the app becomes active. In the background with the delay: nothing was deleted, and
            // the next activation refreshes and reloads anyway.
            .onCurrentDateChange { _, _ in schedule() }
            .onChange(of: onboardingDone) { schedule(isInBackground: scenePhase == .background) }
            .onChange(of: scenePhase) {
                switch scenePhase {
                case .active:
                    backgroundTask.didReturn()
                    becameActive()
                case .inactive:
                    backgroundTask.willLeave()
                case .background:
                    backgroundTask.willLeave()
                    // At once: the system may suspend the app before a delay ends. A new or edited drink may
                    // also still wait for the autosave, which comes seconds after the change.
                    service.refresh(context: modelContext, onboardingDone: isOnboardingDone, dates: dateSource)
                    backgroundTask.didLeave()
                @unknown default:
                    break
                }
            }
            // The store opens first, so the scene is often active before the shell appears.
            .onAppear {
                if scenePhase == .active { becameActive() }
                // No change of the phase comes then. Only the time: the first work of the shell can save.
                if scenePhase == .background { backgroundTask.didLeave() }
            }
    }

    /// The saves of every context, so that none is missed. On the main queue, because a context can also save
    /// on another thread.
    ///
    /// Only the signal, never the notification: it holds the context, and the queue and SwiftUI would keep
    /// that. A store that is opened for a moment, as for a recovered copy, would then stay open while its
    /// files are moved or deleted.
    ///
    /// `nonisolated`, because `map` runs on the thread of the save. A closure of the main actor would trap there.
    nonisolated private static var saves: some Publisher<Void, Never> {
        NotificationCenter.default.publisher(for: ModelContext.didSave)
            .map { _ in () }
            .receive(on: DispatchQueue.main)
    }

    private func becameActive() {
        service.reloadWithNextRefresh()
        schedule()
    }

    private func schedule(isInBackground: Bool = false) {
        service.scheduleRefresh(context: modelContext, onboardingDone: { isOnboardingDone }, dates: dateSource,
                                isInBackground: isInBackground)
    }

    private var isOnboardingDone: Bool { defaults.bool(forKey: AppStorageKeys.onboardingDone) }
}
