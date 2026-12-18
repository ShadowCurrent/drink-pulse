import Foundation

extension AttributedString {
    /// `name` with its first match of the search `query` in bold.
    ///
    /// `localizedStandardRange(of:)` uses the same rules as the `localizedStandardContains` of the
    /// search filters (case, diacritics, locale). The intent bolds the font the `Text` already has,
    /// so Dynamic Type and the text style stay.
    nonisolated init(_ name: String, emphasizing query: String) {
        self.init(name)
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty,
              let match = name.localizedStandardRange(of: query),
              let range = Range(match, in: self) else { return }
        self[range].inlinePresentationIntent = .stronglyEmphasized
    }
}
