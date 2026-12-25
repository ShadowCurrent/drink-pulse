import Foundation
import SwiftUI

/// Chooses the haptic for one logged drink: `.warning` when that drink takes today over the
/// daily limit, `.success` otherwise (plan 0044 D0044-3).
///
/// "Over the limit" is `RiskLevel.isOverLimit(pct:)` applied to `DashboardViewModel.todayPct`, the
/// value the Today hero shows, so the haptic agrees with the hero status and no limit formula or
/// threshold is duplicated here. Without a profile there is no limit to cross: always `.success`
/// (15 D-16).
@MainActor
enum LogFeedback {

    /// Where the fetch of the drinks for `feedback` starts. Wider than today, because the own day of a drink
    /// (plan 0055) can be today while its instant lies before the midnight of the phone.
    static func fetchStart(now: Date, calendar: Calendar) -> Date {
        calendar.startOfDay(for: now) - Calendar.zoneMargin
    }

    /// - Parameter todayEvents: at least today's events, including `logged` when it is dated today. Events of
    ///   other days do not count.
    static func feedback(
        todayEvents: [ConsumptionEvent],
        logged: ConsumptionEvent,
        profile: UserProfile?,
        now: Date,
        calendar: Calendar
    ) -> SensoryFeedback {
        guard let profile else { return .success }
        let after = todayPct(todayEvents, profile: profile, now: now, calendar: calendar)
        let before = todayPct(
            todayEvents.filter { $0 !== logged }, profile: profile, now: now, calendar: calendar
        )
        guard let before, let after else { return .success }
        return !RiskLevel.isOverLimit(pct: before) && RiskLevel.isOverLimit(pct: after) ? .warning : .success
    }

    private static func todayPct(
        _ events: [ConsumptionEvent], profile: UserProfile, now: Date, calendar: Calendar
    ) -> Double? {
        let model = DashboardViewModel()
        model.events = events
        model.profile = profile
        model.now = now
        model.calendar = calendar
        return model.todayPct
    }
}
