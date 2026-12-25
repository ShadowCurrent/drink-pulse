import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_switch_zone <identifier>`, honored only with `-dp_uitest`. Changes the time zone of the
    /// running app, as the system does when the phone travels.
    static func switchZoneIfRequested() {
        let args = ProcessInfo.processInfo.arguments
        guard isActive,
              let idx = args.firstIndex(of: "-dp_uitest_switch_zone"), args.indices.contains(idx + 1),
              TimeZone(identifier: args[idx + 1]) != nil
        else { return }
        setenv("TZ", args[idx + 1], 1)
        NSTimeZone.resetSystemTimeZone()
        NotificationCenter.default.post(name: .NSSystemTimeZoneDidChange, object: nil)
    }
}
#else
extension UITestSeed {
    static func switchZoneIfRequested() {}
}
#endif
