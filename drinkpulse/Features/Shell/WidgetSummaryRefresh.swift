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

    /// Tests pass their own service and defaults.
    init(service: WidgetSummaryService = .shared, defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
        _onboardingDone = AppStorage(wrappedValue: false, AppStorageKeys.onboardingDone, store: defaults)
    }

    func body(content: Content) -> some View {
        content
            // Of every context, so that no save is missed. On the main queue, because a context can also
            // save on another thread.
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave).receive(on: DispatchQueue.main)) { _ in
                schedule()
            }
            // Also when the app becomes active.
            .onCurrentDateChange { _, _ in schedule() }
            .onChange(of: onboardingDone) { schedule() }
            .onChange(of: scenePhase) {
                switch scenePhase {
                case .active:
                    becameActive()
                case .background:
                    // At once: the system may suspend the app before a delay ends. A new or edited drink may
                    // also still wait for the autosave, which comes seconds after the change.
                    service.refresh(context: modelContext, onboardingDone: isOnboardingDone, dates: dateSource)
                default:
                    break
                }
            }
            // The store opens first, so the scene is often active before the shell appears.
            .onAppear { if scenePhase == .active { becameActive() } }
    }

    private func becameActive() {
        service.reloadWithNextRefresh()
        schedule()
    }

    private func schedule() {
        service.scheduleRefresh(context: modelContext, onboardingDone: { isOnboardingDone }, dates: dateSource,
                                isInBackground: scenePhase == .background)
    }

    private var isOnboardingDone: Bool { defaults.bool(forKey: AppStorageKeys.onboardingDone) }
}
