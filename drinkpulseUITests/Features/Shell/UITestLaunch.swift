import XCTest

/// Language and region a UI test launches the app with (UIT-03, D-13).
///
/// `languages` is the `-AppleLanguages` value in property-list array form, for example `(en)`;
/// `region` is the `-AppleLocale` identifier, for example `en_US`.
struct UITestLocale: Sendable {
    let languages: String
    let region: String

    static let english = UITestLocale(languages: "(en)", region: "en_US")
    static let polish = UITestLocale(languages: "(pl)", region: "pl_PL")
}

extension XCUIApplication {
    /// Returns an unlaunched app pinned to `locale` (English US by default).
    ///
    /// UI tests must not depend on the simulator's system locale (UIT-03, D-13). Arguments set
    /// before `launch()` apply to that launch and enter the app's argument domain, which
    /// overrides the simulator's global language and region.
    ///
    /// The helper adds only the locale pair. It never adds an appearance argument: the argument
    /// domain would override the stored appearance that Settings tests toggle.
    @MainActor
    static func dpMake(locale: UITestLocale = .english) -> XCUIApplication {
        let app = XCUIApplication()
        app.dpSetLocale(locale)
        return app
    }

    /// Replaces the app's `-AppleLanguages` and `-AppleLocale` pairs with `locale`.
    ///
    /// The existing keys and their values are removed before the new pair is appended, so the
    /// arguments never hold two pairs: which of two repeated `-AppleLocale` values wins is not
    /// documented. Other arguments keep their relative order.
    @MainActor
    func dpSetLocale(_ locale: UITestLocale) {
        var args = launchArguments
        for key in ["-AppleLanguages", "-AppleLocale"] {
            while let index = args.firstIndex(of: key) {
                let end = min(index + 2, args.endIndex)
                args.removeSubrange(index..<end)
            }
        }
        args += ["-AppleLanguages", locale.languages, "-AppleLocale", locale.region]
        launchArguments = args
    }
}
