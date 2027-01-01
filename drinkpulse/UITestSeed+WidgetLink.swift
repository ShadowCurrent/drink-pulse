import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_warm_link <url>`, honored only with `-dp_uitest`. Hands the URL to the handler of
    /// `onOpenURL` when the app returns from the background, as after a tap on the widget.
    /// `XCUIApplication.open(_:)` cannot do this: it starts the app again.
    static func handOverLinkIfRequested(to open: (URL) -> Void) {
        let args = ProcessInfo.processInfo.arguments
        guard isActive,
              let idx = args.firstIndex(of: "-dp_uitest_warm_link"), args.indices.contains(idx + 1),
              let url = URL(string: args[idx + 1])
        else { return }
        open(url)
    }
}
#else
extension UITestSeed {
    static func handOverLinkIfRequested(to open: (URL) -> Void) {}
}
#endif
