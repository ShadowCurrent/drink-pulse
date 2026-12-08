import XCTest

/// Locale pair a UI test launches the app with (UIT-03, D-13).
struct UITestLocale: Sendable {
    let languages: String
    let region: String

    static let english = UITestLocale(languages: "(en)", region: "en_US")
    static let polish = UITestLocale(languages: "(pl)", region: "pl_PL")
}

extension XCUIApplication {
    /// Skeleton for the RED step: returns the app without any locale arguments.
    @MainActor
    static func dpMake(locale: UITestLocale = .english) -> XCUIApplication {
        let app = XCUIApplication()
        app.dpSetLocale(locale)
        return app
    }

    /// Skeleton for the RED step: does nothing yet.
    @MainActor
    func dpSetLocale(_ locale: UITestLocale) {}
}
