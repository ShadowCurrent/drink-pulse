import SwiftData
import SwiftUI

extension View {
    /// Keeps the file of the Home Screen widget up to date while the app runs. Used once, by the shell.
    func refreshesWidgetSummary() -> some View { modifier(WidgetSummaryRefresh()) }
}

/// One place for all changes, so that no screen has to know the widget.
private struct WidgetSummaryRefresh: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dateSource) private var dateSource
    /// Only tells that the flag changed; the refresh reads it itself.
    @AppStorage(AppStorageKeys.onboardingDone) private var onboardingDone = false
    @State private var service = WidgetSummaryService.live()

    func body(content: Content) -> some View {
        content
            .onAppear(perform: schedule)
            // Of every context, so that no save is missed.
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in schedule() }
            // Also when the app becomes active.
            .onCurrentDateChange { _, _ in schedule() }
            .onChange(of: onboardingDone) { schedule() }
            .onChange(of: scenePhase) {
                // At once: the system may suspend the app before a delay ends. A new or edited drink may
                // also still wait for the autosave, which comes seconds after the change.
                guard scenePhase == .background else { return }
                service.refresh(context: modelContext, onboardingDone: Self.isOnboardingDone, dates: dateSource)
            }
    }

    private func schedule() {
        service.scheduleRefresh(context: modelContext, onboardingDone: { Self.isOnboardingDone }, dates: dateSource)
    }

    private static var isOnboardingDone: Bool {
        UserDefaults.standard.bool(forKey: AppStorageKeys.onboardingDone)
    }
}
