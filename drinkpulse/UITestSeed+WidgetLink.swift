import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_warm_link <url>`, honored only with `-dp_uitest`. The shell hands the URL to the
    /// handler of `onOpenURL` once, when the app first returns from the background, as after a tap on the widget.
    /// `XCUIApplication.open(_:)` cannot do this: it starts the app again.
    static let warmLink: URL? = {
        let args = ProcessInfo.processInfo.arguments
        guard isActive,
              let idx = args.firstIndex(of: "-dp_uitest_warm_link"), args.indices.contains(idx + 1)
        else { return nil }
        return URL(string: args[idx + 1])
    }()
}
#else
extension UITestSeed {
    static let warmLink: URL? = nil
}
#endif
