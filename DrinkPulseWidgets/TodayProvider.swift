import WidgetKit

struct TodayEntry: TimelineEntry {
    let date: Date
    let content: WidgetContent

    static func planned(_ entry: WidgetEntryPlan.Entry) -> TodayEntry {
        TodayEntry(date: entry.date, content: entry.content)
    }
}

/// Reads the summary that the app writes. What to show and when is decided in `WidgetEntryPlan`.
struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, content: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        let now = Date.now
        // The gallery shows made-up numbers, also when there is a summary.
        let plan = context.isPreview ? WidgetEntryPlan(.summary(.sample(now: now)), now: now) : plan(at: now)
        completion(plan.entries.first.map(TodayEntry.planned) ?? placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let plan = plan(at: .now)
        // Without a retry `.never`: the app reloads the widget when the summary changes.
        completion(Timeline(entries: plan.entries.map(TodayEntry.planned),
                            policy: plan.retryAfter.map { .after($0) } ?? .never))
    }

    private func plan(at now: Date) -> WidgetEntryPlan {
        WidgetEntryPlan(WidgetSummaryFile.shared()?.read() ?? .missing, now: now)
    }
}
