import Foundation

nonisolated enum AppStorageKeys {
    static let onboardingDone = "dp_onboarding_done"
    static let colorScheme = "dp_color_scheme"

    static let reminderEnabled = "dp_reminder_enabled"
    static let reminderHour = "dp_reminder_hour"
    static let reminderMinute = "dp_reminder_minute"
    static let reminderWeekdays = "dp_reminder_weekdays"
    static let pendingAddDrink = "dp_pending_add_drink"

    static let healthWriteEnabled = "dp_health_write_enabled"

    static let lockScreenAmounts = "dp_lock_screen_amounts"

    static let weeklySummaryEnabled = "dp_weekly_summary_enabled"
    static let pendingOpenInsights = "dp_pending_open_insights"
}
