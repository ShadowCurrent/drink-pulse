import Foundation

extension AttributedString {
    /// `name` with its first match of the search `query` in bold.
    ///
    /// `SearchTextMatcher` is the match the search filters use too (case, diacritics, spelled-out
    /// umlauts, locale), so the bold part is always the reason the row is listed. The intent bolds
    /// the font the `Text` already has, so Dynamic Type and the text style stay.
    nonisolated init(_ name: String, emphasizing query: String) {
        self.init(name)
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty,
              let match = SearchTextMatcher.range(of: query, in: name),
              let range = Range(match, in: self) else { return }
        self[range].inlinePresentationIntent = .stronglyEmphasized
    }
}
