import Foundation

/// Where the blocking screen hands the user off (Phase 14, D-11, D-12). Both URLs are
/// `openURL` hand-offs; the app makes no network request.
nonisolated struct SupportLinks: Equatable, Sendable {
    var supportEmail: String
    var appStoreID: String?

    /// Reserved `.invalid` TLD: never delivers. Replace with the App Store support address
    /// before release (D-12, owner input pending).
    static let placeholderSupportEmail = "support@example.invalid"

    static let production = SupportLinks(supportEmail: placeholderSupportEmail, appStoreID: nil)

    /// The App Store page, only for a non-empty digits-only ID (T-14-11).
    var updateURL: URL? {
        guard let appStoreID, !appStoreID.isEmpty, appStoreID.allSatisfy(\.isASCIIDigit) else { return nil }
        return URL(string: "https://apps.apple.com/app/id\(appStoreID)")
    }

    /// A `mailto:` URL; `URLComponents` percent-encodes the subject and body.
    func mailURL(subject: String, body: String) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = supportEmail
        components.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: body),
        ]
        return components.url
    }
}

private extension Character {
    nonisolated var isASCIIDigit: Bool { isASCII && isNumber }
}
