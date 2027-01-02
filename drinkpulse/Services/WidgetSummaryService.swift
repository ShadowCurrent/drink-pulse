import Foundation
import OSLog
import SwiftData
import WidgetKit

@MainActor
protocol WidgetReloading {
    func reload()
}

struct SystemWidgetReloader: WidgetReloading {
    let kind: String

    func reload() {
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
    }
}

/// Keeps the summary file of the Home Screen widget equal to what the Today screen shows, and asks for
/// a reload of the widget only when the file changed, or when the app became active.
@MainActor
final class WidgetSummaryService {
    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "WidgetSummary")

    /// One for all windows of the app: a second one would write and reload again, and would not know what
    /// the first has written. Under `UITestSeed.isActive` without a file, so a UI test never changes the
    /// widget of the simulator.
    static let shared = WidgetSummaryService(file: UITestSeed.isActive ? nil : .shared(),
                                             reloader: SystemWidgetReloader(kind: WidgetSummary.widgetKind))

    /// Nil when there is nothing to keep up to date.
    private let file: WidgetSummaryFile?
    private let reloader: any WidgetReloading
    private let delay: Duration
    private let showsLockScreenAmounts: () -> Bool
    private var scheduled: Task<Void, Never>?
    /// The content of the file, as far as this service knows it.
    private var current = Current.unknown
    /// The next refresh reloads the widget also when the summary is unchanged.
    private var needsReload = false

    private enum Current {
        /// Before the first refresh: an earlier launch may have left a file.
        case unknown
        /// There is no usable file, or the last write failed. The next summary is written in any case.
        case outdated
        case summary(WidgetSummary)
    }

    /// `showsLockScreenAmounts` is read at each refresh.
    init(file: WidgetSummaryFile?, reloader: any WidgetReloading, delay: Duration = .milliseconds(300),
         showsLockScreenAmounts: @escaping () -> Bool = {
             UserDefaults.standard.bool(forKey: AppStorageKeys.lockScreenAmounts)
         }) {
        self.file = file
        self.reloader = reloader
        self.delay = delay
        self.showsLockScreenAmounts = showsLockScreenAmounts
    }

    /// Call it when the app becomes active, before the refresh. If WidgetKit found the file locked, the widget
    /// asks the user to open the app, and an unchanged summary would leave that text there.
    func reloadWithNextRefresh() { needsReload = true }

    /// Coalesces calls: one `refresh` after `delay`, which starts again with every call. The refresh reads
    /// the drinks, the flag and the date when it runs, so it never writes an older state over a newer one.
    ///
    /// `isInBackground`: without the delay, because the system may suspend the app before it ends. Still not
    /// at once: `DeleteAllData` resets the onboarding flag only after its save returned, and a refresh inside
    /// the save would write a file with 0.
    func scheduleRefresh(context: ModelContext, onboardingDone: @escaping () -> Bool, dates: DateSource,
                         isInBackground: Bool = false) {
        guard file != nil else { return }
        scheduled?.cancel()
        scheduled = Task { [delay] in
            // `try?`: the only error is the cancellation, which the next line checks.
            if !isInBackground { try? await Task.sleep(for: delay) }
            guard !Task.isCancelled else { return }
            refresh(context: context, onboardingDone: onboardingDone(), dates: dates)
        }
    }

    /// At once; cancels a scheduled one. Not onboarded: removes the file.
    func refresh(context: ModelContext, onboardingDone: Bool, dates: DateSource) {
        scheduled?.cancel()
        scheduled = nil
        guard let file else { return }
        guard onboardingDone else { return remove(file) }
        do {
            let summary = try summary(of: context, dates: dates)
            guard !isCurrent(summary, in: file) else {
                if needsReload { reload() }
                return
            }
            // Before the write: if it fails, the next call must not find this summary "unchanged".
            current = .outdated
            try file.write(summary)
            current = .summary(summary)
            reload()
        } catch {
            Self.logger.error("Widget summary not updated: \(String(describing: type(of: error)), privacy: .public)")
        }
    }

    /// The same fetches as on Today, in the same order. They include changes that are not saved yet.
    private func summary(of context: ModelContext, dates: DateSource) throws -> WidgetSummary {
        let events = try context.fetch(FetchDescriptor<ConsumptionEvent>(
            sortBy: [SortDescriptor(\.consumptionDate, order: .reverse)]
        ))
        let profile = try context.fetch(FetchDescriptor<UserProfile>()).first
        var summary = WidgetSummaryBuilder.summary(events: events, profile: profile,
                                                   now: dates.now(), calendar: dates.calendar())
        summary.showsLockScreenAmounts = showsLockScreenAmounts()
        return summary
    }

    private func isCurrent(_ summary: WidgetSummary, in file: WidgetSummaryFile) -> Bool {
        switch current {
        case .unknown: file.read() == .summary(summary)
        case .outdated: false
        case .summary(let written): written == summary
        }
    }

    private func reload() {
        needsReload = false
        reloader.reload()
    }

    private func remove(_ file: WidgetSummaryFile) {
        let hadContent = file.read() != .missing
        do {
            try file.remove()
            current = .outdated
            if hadContent { reload() }
        } catch {
            Self.logger.error("Widget summary not removed: \(String(describing: type(of: error)), privacy: .public)")
        }
    }
}
