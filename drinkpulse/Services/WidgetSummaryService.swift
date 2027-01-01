import Foundation
import OSLog
import SwiftData
import WidgetKit

@MainActor
protocol WidgetReloading {
    func reload()
}

struct SystemWidgetReloader: WidgetReloading {
    func reload() {
        // The `kind` of the widget in the extension.
        WidgetCenter.shared.reloadTimelines(ofKind: "TodayWidget")
    }
}

/// Keeps the summary file of the Home Screen widget equal to what the Today screen shows, and asks for
/// a reload of the widget only when the file changed.
@MainActor
final class WidgetSummaryService {
    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "WidgetSummary")

    /// Nil when there is nothing to keep up to date.
    private let file: WidgetSummaryFile?
    private let reloader: any WidgetReloading
    private let delay: Duration
    private var scheduled: Task<Void, Never>?
    /// The content of the file, as far as this service knows it.
    private var current = Current.unknown

    private enum Current {
        /// Before the first refresh: an earlier launch may have left a file.
        case unknown
        /// There is no usable file, or the last write failed. The next summary is written in any case.
        case outdated
        case summary(WidgetSummary)
    }

    init(file: WidgetSummaryFile?, reloader: any WidgetReloading, delay: Duration = .milliseconds(300)) {
        self.file = file
        self.reloader = reloader
        self.delay = delay
    }

    /// Under `UITestSeed.isActive` without a file, so a UI test never changes the widget of the simulator.
    static func live() -> WidgetSummaryService {
        WidgetSummaryService(file: UITestSeed.isActive ? nil : .shared(), reloader: SystemWidgetReloader())
    }

    /// Coalesces calls: one `refresh` after `delay`, which starts again with every call. The refresh reads
    /// the drinks, the flag and the date when it runs, so it never writes an older state over a newer one.
    func scheduleRefresh(context: ModelContext, onboardingDone: @escaping () -> Bool, dates: DateSource) {
        guard file != nil else { return }
        scheduled?.cancel()
        scheduled = Task { [delay] in
            // `try?`: the only error is the cancellation, which the next line checks.
            try? await Task.sleep(for: delay)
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
            guard !isCurrent(summary, in: file) else { return }
            // Before the write: if it fails, the next call must not find this summary "unchanged".
            current = .outdated
            try file.write(summary)
            current = .summary(summary)
            reloader.reload()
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
        return WidgetSummaryBuilder.summary(events: events, profile: profile,
                                            now: dates.now(), calendar: dates.calendar())
    }

    private func isCurrent(_ summary: WidgetSummary, in file: WidgetSummaryFile) -> Bool {
        switch current {
        case .unknown: file.read() == .summary(summary)
        case .outdated: false
        case .summary(let written): written == summary
        }
    }

    private func remove(_ file: WidgetSummaryFile) {
        let hadContent = file.read() != .missing
        do {
            try file.remove()
            current = .outdated
            if hadContent { reloader.reload() }
        } catch {
            Self.logger.error("Widget summary not removed: \(String(describing: type(of: error)), privacy: .public)")
        }
    }
}
