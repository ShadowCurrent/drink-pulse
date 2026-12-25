import SwiftUI

/// Where a screen reads the current date and the calendar of the phone from; tests replace it.
struct DateSource {
    var now: @MainActor () -> Date = { .now }
    var calendar: @MainActor () -> Calendar = { .current }
}

extension EnvironmentValues {
    @Entry var dateSource = DateSource()
}

extension View {
    /// Gives the current date and calendar when the app becomes active, and when the calendar day or
    /// the time zone changes while it is open. A screen that keeps them in its state would otherwise
    /// stay on the old day or in the old zone.
    func onCurrentDateChange(_ update: @escaping (Date, Calendar) -> Void) -> some View {
        modifier(CurrentDateRefresh(update: update))
    }
}

private struct CurrentDateRefresh: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dateSource) private var dateSource
    let update: (Date, Calendar) -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { if scenePhase == .active { refresh() } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                refresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                refresh()
            }
    }

    private func refresh() { update(dateSource.now(), dateSource.calendar()) }
}
