import Foundation
import Testing
@testable import drinkpulse

/// The bold part of a search result's name.
@Suite struct AttributedStringSearchMatchTests {

    private func boldParts(_ name: String, query: String) -> [String] {
        let text = AttributedString(name, emphasizing: query)
        return text.runs
            .filter { $0.inlinePresentationIntent == .stronglyEmphasized }
            .map { String(text[$0.range].characters) }
    }

    @Test(arguments: [
        ("Tyskie", "Tys", "Tys"),
        ("Tyskie", "tys", "Tys"),          // case
        ("Żywiec", "zyw", "Żyw"),          // diacritics in the name
        ("Zywiec", "żyw", "Zyw"),          // diacritics in the query
        ("Hazy IPA", "ipa", "IPA"),        // end of the name
        ("Brandy & Cognac", "y & c", "y & C"),
        ("🍺 Pils 🍺", "pils", "Pils"),    // multi-scalar characters before the match
        ("Tyskie", "  tys ", "Tys"),       // the filters trim the query too
        ("Tyskie", "tyskie", "Tyskie"),
        ("Pils Pils", "pils", "Pils"),     // first match only
        ("Köstritzer", "koest", "Köst"),   // umlaut spelled out (SearchTextMatcher)
        ("Łomża", "lomza", "Łomża"),       // letter without a decomposition
    ])
    func matchIsBold_inTheNamesOwnSpelling(name: String, query: String, expected: String) {
        #expect(boldParts(name, query: query) == [expected])
    }

    @Test(arguments: ["", "   ", "zzz"])
    func nothingIsBold_withoutAMatch(query: String) {
        #expect(boldParts("Tyskie", query: query).isEmpty)
    }

    @Test(arguments: ["", "zyw", "zzz"])
    func textIsUnchanged(query: String) {
        let text = AttributedString("Żywiec Białe", emphasizing: query)
        #expect(String(text.characters) == "Żywiec Białe")
    }

    @Test func onlyTheFirstOfTwoMatchesIsBold() {
        let text = AttributedString("Pils Pils", emphasizing: "pils")
        #expect(text.runs.first?.inlinePresentationIntent == .stronglyEmphasized)
    }
}
