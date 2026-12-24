import SwiftUI

/// Where a screen reads the current date from; tests replace it.
struct DateSource {
    var now: @MainActor () -> Date = { .now }
}

extension EnvironmentValues {
    @Entry var dateSource = DateSource()
}

extension View {
    /// Gives the current date when the app becomes active and when the calendar day changes while it
    /// is open. A screen that keeps "now" in its state would otherwise stay on the old day.
    func onCurrentDateChange(_ update: @escaping (Date) -> Void) -> some View {
        modifier(CurrentDateRefresh(update: update))
    }
}

private struct CurrentDateRefresh: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dateSource) private var dateSource
    let update: (Date) -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { if scenePhase == .active { update(dateSource.now()) } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                update(dateSource.now())
            }
    }
}
