import Foundation

/// Which step of Delete All Data a UI test forces to fail (audit M1 alert tests).
enum UITestDeleteAllFailure: String, Sendable {
    /// The store save throws: nothing is deleted and the error alert shows.
    case store
    /// Every Health sample lookup throws: app data is deleted and the Health warning shows.
    case health
}

/// Error thrown by the forced Delete All Data failures. Carries no user data.
struct UITestForcedDeleteAllFailure: Error {}

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_deleteall_failure <store|health>`, honored only with `-dp_uitest`.
    nonisolated static let deleteAllFailure: UITestDeleteAllFailure? = {
        guard isActive else { return nil }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-dp_uitest_deleteall_failure"),
              args.indices.contains(idx + 1)
        else { return nil }
        return UITestDeleteAllFailure(rawValue: args[idx + 1].lowercased())
    }()
}
#else
extension UITestSeed {
    nonisolated static let deleteAllFailure: UITestDeleteAllFailure? = nil
}
#endif
