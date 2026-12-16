import Foundation
import OSLog
import UserNotifications

@MainActor
final class ReminderService {
    /// One instance for the whole app: the race check below compares counters of one instance, so
    /// the shell and Settings must share it.
    static let shared = ReminderService()

    /// The request for all 7 days. Earlier app versions used only this identifier.
    nonisolated static let reminderIdentifier = "dp.daily.log.reminder"

    /// Every identifier a reminder request can have: the daily one and one per weekday.
    nonisolated static let allIdentifiers = [reminderIdentifier] + (1...7).map(identifier(forWeekday:))

    nonisolated static func identifier(forWeekday weekday: Int) -> String {
        "\(reminderIdentifier).\(weekday)"
    }

    static let defaultHour = 21
    static let defaultMinute = 0

    private let centerProvider: () -> NotificationScheduling
    private lazy var center: NotificationScheduling = centerProvider()
    private let defaults: UserDefaults
    private let logger = Logger(subsystem: "com.drinkpulse.app", category: "ReminderService")

    // F3 (10-DECISION-F3.md): lifecycleEpoch advances on every schedule and cancel, and
    // wantedIdentifiers holds what the latest of them wants pending (nothing after a cancel).
    // Both mutate synchronously on the main actor, so the checks after an add cannot race.
    private var lifecycleEpoch = 0
    private var wantedIdentifiers: Set<String> = []

    init(
        center: @autoclosure @escaping () -> NotificationScheduling = ReminderService.defaultCenter(),
        defaults: UserDefaults = .standard
    ) {
        self.centerProvider = center
        self.defaults = defaults
    }

    nonisolated static func defaultCenter() -> NotificationScheduling {
        UITestSeed.isActive ? UITestNotificationCenter() : UNUserNotificationCenter.current()
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    /// A calendar trigger takes one weekday, so `nil` means a daily request.
    func makeRequest(hour: Int, minute: Int, weekday: Int? = nil) -> UNNotificationRequest {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        components.weekday = weekday
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        let content = UNMutableNotificationContent()
        content.title = String(localized: "reminder.notification.title")
        content.body = String(localized: "reminder.notification.body")
        content.sound = .default

        return UNNotificationRequest(
            identifier: weekday.map(Self.identifier(forWeekday:)) ?? Self.reminderIdentifier,
            content: content,
            trigger: trigger
        )
    }

    /// Replaces all pending reminders: one daily request for 7 days, otherwise one per weekday.
    func schedule(hour: Int, minute: Int, weekdays: ReminderWeekdays = .everyDay) async throws {
        let requests = makeRequests(hour: hour, minute: minute, weekdays: weekdays.normalized)
        let myEpoch = beginLifecycleEvent(wanting: requests.map(\.identifier))
        do {
            for request in requests {
                try await center.add(request)
                // Actor reentrancy lets a cancel or a newer schedule run while suspended in add.
                // It has already removed the earlier requests of this call, so only the one just
                // added can be left over.
                guard myEpoch == lifecycleEpoch else {
                    if !wantedIdentifiers.contains(request.identifier) {
                        center.removePendingRequests(withIdentifiers: [request.identifier])
                    }
                    return
                }
            }
        } catch {
            // No partial week. A newer call owns the identifiers, so leave them to it.
            if myEpoch == lifecycleEpoch {
                wantedIdentifiers = []
                center.removePendingRequests(withIdentifiers: requests.map(\.identifier))
            }
            throw error
        }
    }

    func cancel() async {
        beginLifecycleEvent(wanting: [])
    }

    private func makeRequests(hour: Int, minute: Int, weekdays: ReminderWeekdays) -> [UNNotificationRequest] {
        if weekdays == .everyDay { return [makeRequest(hour: hour, minute: minute)] }
        return (1...7).filter(weekdays.contains(weekday:)).map {
            makeRequest(hour: hour, minute: minute, weekday: $0)
        }
    }

    /// Supersedes every earlier schedule or cancel and clears all pending reminders.
    @discardableResult
    private func beginLifecycleEvent(wanting identifiers: [String]) -> Int {
        lifecycleEpoch += 1
        wantedIdentifiers = Set(identifiers)
        center.removePendingRequests(withIdentifiers: Self.allIdentifiers)
        return lifecycleEpoch
    }

    func scheduleIfEnabled() async {
        guard defaults.bool(forKey: AppStorageKeys.reminderEnabled) else { return }
        let hour = (defaults.object(forKey: AppStorageKeys.reminderHour) as? Int) ?? Self.defaultHour
        let minute = (defaults.object(forKey: AppStorageKeys.reminderMinute) as? Int) ?? Self.defaultMinute
        do {
            try await schedule(hour: hour, minute: minute, weekdays: .stored(in: defaults))
        } catch {
            logger.error("Failed to reschedule reminder: \(error.localizedDescription)")
        }
    }
}
