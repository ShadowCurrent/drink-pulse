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
    private let delay: Duration
    private var scheduled: Task<Void, Never>?
    /// The widget has not read the store since the last save.
    private var hasChanged = false

    init(reloader: (any WidgetReloading)?, delay: Duration = .milliseconds(300)) {
        self.reloader = reloader
        self.delay = delay
    }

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

    /// One reload for saves that come close together, because WidgetKit counts those from the background. The
    /// delay has to fit in the background time of the shell (`SceneBackgroundTask`).
    private func schedule() {
        scheduled?.cancel()
        scheduled = Task { [delay] in
            // `try?`: the only error is the cancellation, which the next line checks.
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            reload()
        }
    }
}
