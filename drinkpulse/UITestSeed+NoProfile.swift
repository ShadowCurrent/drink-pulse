import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_no_profile YES` seeds the drinks without a profile ("setup is done
    /// and there is no profile", 15 D-16). Honored only with `-dp_uitest`.
    static let noProfile: Bool = {
        guard isActive else { return false }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-dp_uitest_no_profile"),
              args.indices.contains(idx + 1)
        else { return false }
        return args[idx + 1].uppercased() == "YES"
    }()
}
#else
extension UITestSeed {
    static let noProfile = false
}
#endif
