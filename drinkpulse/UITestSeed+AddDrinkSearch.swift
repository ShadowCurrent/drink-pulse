import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_add_drink_search <phrase>`, honored only with `-dp_uitest`. Add Drink opens with the phrase
    /// in its search field, without an active search: `performAccessibilityAudit` does not check the list during one.
    static let addDrinkSearch: String = {
        let args = ProcessInfo.processInfo.arguments
        guard isActive,
              let idx = args.firstIndex(of: "-dp_uitest_add_drink_search"), args.indices.contains(idx + 1)
        else { return "" }
        return args[idx + 1]
    }()
}
#else
extension UITestSeed {
    static let addDrinkSearch = ""
}
#endif
