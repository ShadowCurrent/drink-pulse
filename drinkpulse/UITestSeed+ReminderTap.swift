import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_warm_reminder_tap YES`, honored only with `-dp_uitest`. The shell hands one tap on
    /// the daily reminder to `UITestNotificationCenter`, when the app first returns from the background.
    static let armWarmReminderTap: Bool = {
        let args = ProcessInfo.processInfo.arguments
        guard isActive,
              let idx = args.firstIndex(of: "-dp_uitest_warm_reminder_tap"), args.indices.contains(idx + 1)
        else { return false }
        return args[idx + 1].uppercased() == "YES"
    }()
}
#else
extension UITestSeed {
    static let armWarmReminderTap = false
}
#endif
