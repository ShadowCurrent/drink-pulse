import Testing
@testable import drinkpulse

/// The text of the alert after an import (plan 0057).
@MainActor
struct ImportResultMessageTests {

    @Test func message_onlyTemplates() {
        let result = ImportResult(imported: 0, skipped: 0, failed: 0, errors: [], templatesImported: 2, templatesFailed: 1)
        #expect(result.message == "2 templates imported\n1 template failed")
    }

    @Test(arguments: [(1, "1 template"), (2, "2 templates")])
    func message_countsTemplatesInWords(count: Int, words: String) {
        let result = ImportResult(
            imported: 1, skipped: 0, failed: 0, errors: [],
            templatesImported: count, templatesSkipped: count, templatesFailed: count
        )
        #expect(result.message == "1 imported\n\(words) imported\n\(words) skipped\n\(words) failed")
    }

    /// Skipped or failed drinks still get their lines, only "0 imported" goes.
    @Test func message_noNewDrinks_startsWithTheNextCount() {
        let result = ImportResult(imported: 0, skipped: 3, failed: 0, errors: [], templatesSkipped: 2)
        #expect(result.message == "3 skipped (duplicates)\n2 templates skipped")
    }

    @Test func message_drinksAndTemplates() {
        let result = ImportResult(
            imported: 5, skipped: 4, failed: 3, errors: [], templatesImported: 2, templatesSkipped: 6, templatesFailed: 1
        )
        #expect(result.message == """
            5 imported
            4 skipped (duplicates)
            3 failed
            2 templates imported
            6 templates skipped
            1 template failed
            """)
    }

    @Test func message_csv_hasNoTemplateLines() {
        #expect(ImportResult(imported: 2, skipped: 0, failed: 1, errors: []).message == "2 imported\n1 failed")
        #expect(ImportResult(imported: 0, skipped: 0, failed: 0, errors: []).message == "0 imported")
    }
}
