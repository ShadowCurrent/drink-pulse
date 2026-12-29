import Foundation
import Synchronization

/// The one search match every name search uses (Add Drink, History, custom-name suggestions) and
/// the bold part of a result row.
///
/// Two passes, first hit wins:
/// 1. `localizedStandardRange(of:)`: case- and diacritic-insensitive, locale-aware ("kost" finds
///    "Köstritzer").
/// 2. Text and query both folded to ASCII by the ICU `de-ASCII` transform (via
///    `NSMutableString.applyTransform`, which accepts any valid ICU transform ID): German umlauts spelled
///    out (ö = oe, ß = ss) and letters with no decomposition (ł = l, ø = o, æ = ae), so "koest" finds
///    "Köstritzer" and "lomza" finds "Łomża".
///
/// The text is folded one character at a time, so a folded hit maps back to the characters it
/// came from: the returned range is always in the text's own spelling. A folded hit must start at
/// the start of a character ("e" alone does not match the "oe" of "ö"); it may end inside one
/// (typing "loewenbra" on the way to "loewenbraeu" still matches, and the whole "ä" is covered).
nonisolated enum SearchTextMatcher {
    /// The range in `text` of the first match of `query`, or `nil`. The query is used as given:
    /// callers trim it.
    static func range(of query: String, in text: String) -> Range<String.Index>? {
        guard !query.isEmpty, !text.isEmpty else { return nil }
        if let match = text.localizedStandardRange(of: query) { return match }
        let foldedQuery = fold(query)
        // ASCII text folds to itself: with an unchanged query the first pass already decided.
        if foldedQuery == query, text.allSatisfy(\.isASCII) { return nil }
        return foldedRange(of: foldedQuery, in: text)
    }

    /// Whether `text` contains `query` by the rules of `range(of:in:)`.
    static func matches(_ text: String, query: String) -> Bool {
        range(of: query, in: text) != nil
    }

    /// Whether `text` as a whole is `query` by the rules of `range(of:in:)`. Used as given: callers
    /// trim both. Not "the range covers the text": a range may end inside a folded character, so
    /// "Weis" would cover "Weiß".
    static func isWholeMatch(_ text: String, query: String) -> Bool {
        guard !query.isEmpty, !text.isEmpty else { return false }
        return isSame(text, query) || isSame(fold(text), fold(query))
    }

    private static func isSame(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: [.caseInsensitive, .diacriticInsensitive], locale: .current) == .orderedSame
    }

    private static let transform = StringTransform("de-ASCII")

    /// ASCII needs no transform; anything else goes through ICU. `applyTransform` leaves the
    /// string unchanged if the transform cannot be applied (Apple docs), so that is the fallback.
    private static func fold(_ string: String) -> String {
        guard !string.allSatisfy(\.isASCII) else { return string }
        let folded = NSMutableString(string: string)
        _ = folded.applyTransform(
            transform, reverse: false, range: NSRange(location: 0, length: folded.length), updatedRange: nil
        )
        return folded as String
    }

    /// Folded characters, so a search does not call ICU again for each name with the same letters.
    /// Small: names use few distinct non-ASCII characters; cleared if it ever grows past the limit.
    private static let characterCache = Mutex<[Character: String]>([:])
    private static let characterCacheLimit = 512

    private static func fold(_ character: Character) -> String {
        guard !character.isASCII else { return String(character) }
        if let cached = characterCache.withLock({ $0[character] }) { return cached }
        let folded = fold(String(character))
        characterCache.withLock { cache in
            if cache.count >= characterCacheLimit { cache.removeAll() }
            cache[character] = folded
        }
        return folded
    }

    private static func foldedRange(of query: String, in text: String) -> Range<String.Index>? {
        guard !query.isEmpty else { return nil }
        let folded = FoldedText(text)
        let haystack = folded.text
        var searchStart = haystack.startIndex
        while searchStart < haystack.endIndex,
              let hit = haystack.range(
                of: query, options: [.caseInsensitive, .diacriticInsensitive],
                range: searchStart..<haystack.endIndex, locale: .current
              ) {
            let lower = haystack.utf16.distance(from: haystack.startIndex, to: hit.lowerBound)
            let upper = haystack.utf16.distance(from: haystack.startIndex, to: hit.upperBound)
            if folded.startsCharacter[lower], upper > lower {
                return folded.origin[lower]..<text.index(after: folded.origin[upper - 1])
            }
            searchStart = haystack.index(after: hit.lowerBound)
        }
        return nil
    }

    /// `text` folded one character at a time, with each UTF-16 unit of the result mapped back to
    /// the start of the character it came from.
    private struct FoldedText {
        var text = ""
        /// The original character's index, per UTF-16 unit of `text`.
        var origin: [String.Index] = []
        /// Whether the UTF-16 unit is the first of its character's folded form.
        var startsCharacter: [Bool] = []

        init(_ source: String) {
            for index in source.indices {
                let character = source[index]
                let piece = SearchTextMatcher.fold(character)
                text += piece
                for offset in 0..<piece.utf16.count {
                    origin.append(index)
                    startsCharacter.append(offset == 0)
                }
            }
        }
    }
}
