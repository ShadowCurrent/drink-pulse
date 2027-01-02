import Foundation

/// Asks for a reload of the widget that counts drinks in the store itself (Drinks by Day, ADR 0025). Unlike Today
/// it has no file to compare, so every save counts as a change.
@MainActor
final class StoreWidgetReloadService {
    /// One for all windows. Under `UITestSeed.isActive` it never reaches the widgets of the simulator.
    static let shared = StoreWidgetReloadService(
        reloader: UITestSeed.isActive ? nil : SystemWidgetReloader(kind: DrinksByDayEntryPlan.widgetKind)
    )

    private let reloader: (any WidgetReloading)?
    private var scheduled: Task<Void, Never>?
    /// The widget has not read the store since the last save.
    private var hasChanged = false

    init(reloader: (any WidgetReloading)?) { self.reloader = reloader }

    /// While the app is open nobody sees the widget, so the reload waits for the background. A save that comes
    /// only there, as the automatic one, reloads too: the widget sees nothing that is not saved.
    func storeDidSave(isInBackground: Bool) {
        hasChanged = true
        if isInBackground { schedule() }
    }

    func didEnterBackground() {
        if hasChanged { schedule() }
    }

    /// At once. When the app becomes active, and after Delete Data.
    func reload() {
        scheduled?.cancel()
        scheduled = nil
        hasChanged = false
        reloader?.reload()
    }

    /// Without a delay, because the system may suspend the app before it ends. Still not at once: saves of the
    /// same turn give one reload (WidgetKit counts those from the background), and none comes inside the work that
    /// saved, as Delete Data.
    private func schedule() {
        scheduled?.cancel()
        scheduled = Task {
            guard !Task.isCancelled else { return }
            reload()
        }
    }
}
