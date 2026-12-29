import Foundation
import Testing
@testable import drinkpulse

/// The shared search match: case, diacritics, spelled-out umlauts (ö = oe) and letters without a
/// decomposition (ł, ø, æ). The range is in the text's own spelling.
@Suite struct SearchTextMatcherTests {

    private func matchedPart(_ text: String, query: String) -> String? {
        SearchTextMatcher.range(of: query, in: text).map { String(text[$0]) }
    }

    @Test(arguments: [
        ("Tyskie", "tys", "Tys"),                      // case
        ("Żywiec", "zyw", "Żyw"),                      // diacritics in the text
        ("Zywiec", "żyw", "Zyw"),                      // diacritics in the query
        ("Köstritzer", "kost", "Köst"),                // umlaut without its dots
        ("Köstritzer", "koest", "Köst"),               // umlaut spelled out
        ("Köstritzer", "koe", "Kö"),                   // the spelled-out umlaut ends the query
        ("Löwenbräu", "loewenbraeu", "Löwenbräu"),
        ("Löwenbräu", "loewenbra", "Löwenbrä"),        // typing stops halfway through "ae"
        ("Weißbier", "weiss", "Weiß"),
        ("Koestritzer", "köst", "Koest"),              // the text spells the umlaut out
        ("Łomża", "lomza", "Łomża"),                   // ł has no decomposition
        ("Lomza", "łomża", "Lomza"),
        ("Smørrebrød", "smor", "Smør"),
        ("Æblerød", "aeble", "Æble"),
        ("🍺 Köstritzer", "koest", "Köst"),             // multi-scalar characters before the match
        ("Köbräu Ebräu", "ebrae", "Ebrä"),             // the first folded hit starts inside "oe"
        ("Pils Pils", "pils", "Pils"),
        ("Ko\u{308}stritzer", "koest", "Ko\u{308}st"),       // decomposed umlaut in the text
        ("IPA\r\nLöwenbräu", "loewen", "Löwen"),            // CRLF before the folded hit
        ("👨‍👩‍👧 Weißbier", "weiss", "Weiß"),                 // ZWJ emoji before the match
    ])
    func range_isTheMatchInTheTextsOwnSpelling(text: String, query: String, expected: String) {
        #expect(matchedPart(text, query: query) == expected)
    }

    @Test func range_isTheFirstMatch() {
        let text = "Pils Pils"
        #expect(SearchTextMatcher.range(of: "pils", in: text)?.lowerBound == text.startIndex)
    }

    @Test(arguments: [
        ("Köln", "e"),                                 // "e" only inside the spelled-out "oe"
        ("Köstritzer", "estritz"),
        ("Tyskie", "zzz"),
        ("Tyskie", ""),
        ("", "tys"),
    ])
    func range_isNil_withoutARealMatch(text: String, query: String) {
        #expect(SearchTextMatcher.range(of: query, in: text) == nil)
    }

    /// More distinct non-ASCII characters than the fold cache keeps: it clears and stays correct.
    @Test func range_staysCorrect_pastTheFoldCacheLimit() {
        let letters = (0x0100..<0x0400).compactMap(UnicodeScalar.init).map { String(Character($0)) }
        let text = letters.joined() + "Köstritzer"
        #expect(SearchTextMatcher.range(of: "koestritzer", in: text).map { String(text[$0]) } == "Köstritzer")
        #expect(matchedPart("Löwenbräu", query: "loewen") == "Löwen")
    }

    @Test func matches_followsRange() {
        #expect(SearchTextMatcher.matches("Köstritzer", query: "koest"))
        #expect(!SearchTextMatcher.matches("Köln", query: "e"))
    }

    // MARK: - The whole name

    @Test(arguments: [
        ("Żywiec", "zywiec"),
        ("Zywiec", "ŻYWIEC"),
        ("Köstritzer", "koestritzer"),
        ("Köstritzer", "kostritzer"),
        ("Koestritzer", "köstritzer"),
        ("Weißbier", "weissbier"),
        ("Łomża", "lomza"),
        ("Ko\u{308}stritzer", "koestritzer"),          // decomposed umlaut in the text
    ])
    func isWholeMatch_isTrue_forTheSameName(text: String, query: String) {
        #expect(SearchTextMatcher.isWholeMatch(text, query: query))
        #expect(SearchTextMatcher.matches(text, query: query))
    }

    @Test(arguments: [
        ("Żywiec Porter", "Żywiec"),
        ("Żywiec", "Żywiec Porter"),
        ("Weiß", "Weis"),                              // the search matches half of the "ß"
        ("Löwenbräu", "loewenbra"),
        ("Tyskie", ""),
        ("", "tys"),
        ("", ""),
    ])
    func isWholeMatch_isFalse_forAPartOrNothing(text: String, query: String) {
        #expect(!SearchTextMatcher.isWholeMatch(text, query: query))
    }
}
