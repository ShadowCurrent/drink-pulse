import XCTest

/// Behavior checks of the shared launch helper's locale arguments (UIT-03, D-13).
///
/// These tests only build an `XCUIApplication` proxy and read its `launchArguments`; they never
/// call `launch()`, so they check argument handling, not app UI.
///
/// XCTest, not Swift Testing: Xcode builds UI test targets with
/// `-module-alias Testing=_Testing_Unavailable` (`TESTING_FRAMEWORK_MODULE_ALIAS_FLAGS`), and
/// Apple's XCTest overview says to continue using XCTest for user interface tests.
@MainActor
final class UITestLaunchTests: XCTestCase {

    func test_dpMake_defaultsToEnglishUS_withOnePairEach() {
        let args = XCUIApplication.dpMake().launchArguments

        XCTAssertEqual(count("-AppleLanguages", in: args), 1)
        XCTAssertEqual(value(after: "-AppleLanguages", in: args), "(en)")
        XCTAssertEqual(count("-AppleLocale", in: args), 1)
        XCTAssertEqual(value(after: "-AppleLocale", in: args), "en_US")
    }

    func test_dpSetLocale_polish_replacesThePair() {
        let app = XCUIApplication.dpMake()
        app.dpSetLocale(.polish)
        let args = app.launchArguments

        XCTAssertEqual(count("-AppleLanguages", in: args), 1)
        XCTAssertEqual(value(after: "-AppleLanguages", in: args), "(pl)")
        XCTAssertEqual(count("-AppleLocale", in: args), 1)
        XCTAssertEqual(value(after: "-AppleLocale", in: args), "pl_PL")
    }

    func test_dpSetLocale_customRegion_replacesRegionAndKeepsOtherArguments() {
        let app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_uitest", "YES"]
        app.dpSetLocale(UITestLocale(languages: "(en)", region: "de_DE"))
        let args = app.launchArguments

        XCTAssertEqual(count("-AppleLocale", in: args), 1)
        XCTAssertEqual(value(after: "-AppleLocale", in: args), "de_DE")
        XCTAssertEqual(count("-AppleLanguages", in: args), 1)
        XCTAssertEqual(value(after: "-dp_uitest", in: args), "YES")
    }

    // MARK: - Helpers

    private func count(_ key: String, in args: [String]) -> Int {
        args.filter { $0 == key }.count
    }

    private func value(after key: String, in args: [String]) -> String? {
        guard let index = args.firstIndex(of: key), args.indices.contains(index + 1) else {
            return nil
        }
        return args[index + 1]
    }
}
