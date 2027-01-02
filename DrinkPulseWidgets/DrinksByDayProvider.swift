import OSLog
import WidgetKit

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "widget")

struct DrinksByDayEntry: TimelineEntry {
    let date: Date
    let choice: DrinksByDayChoice
    let content: DrinksByDayContent
}

/// Counts in the store of the app. What to show and when is decided in `DrinksByDayEntryPlan`.
struct DrinksByDayProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DrinksByDayEntry {
        DrinksByDayEntry(date: .now, choice: .standard, content: .placeholder)
    }

    func snapshot(for configuration: DrinksByDayIntent, in context: Context) async -> DrinksByDayEntry {
        let now = Date.now
        // The gallery shows made-up numbers, also when there is a store.
        let content = context.isPreview ? .result(DrinksByDayEntryPlan.sample) : await plan(configuration, now: now).content
        return DrinksByDayEntry(date: now, choice: configuration.choice, content: content)
    }

    /// One entry: nobody can tell the number of another day before that day.
    func timeline(for configuration: DrinksByDayIntent, in context: Context) async -> Timeline<DrinksByDayEntry> {
        let now = Date.now
        let plan = await plan(configuration, now: now)
        return Timeline(entries: [DrinksByDayEntry(date: now, choice: configuration.choice, content: plan.content)],
                        policy: .after(plan.reloadDate))
    }

    private func plan(_ configuration: DrinksByDayIntent, now: Date) async -> DrinksByDayEntryPlan {
        let start = ContinuousClock.now
        let calendar = Calendar.current
        let outcome = await DrinksByDayLoader.load(configuration.choice, from: .production(), now: now, calendar: calendar)
        let duration = ContinuousClock.now - start
        // `DrinksByDayReader` logs the batches and the problem.
        log.notice("Drinks by Day widget: \(duration, privacy: .public), peak memory \(ProcessMemory.peakMegabytes, privacy: .public) MB")
        return DrinksByDayEntryPlan(outcome, now: now, calendar: calendar)
    }
}
