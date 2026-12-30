import Testing
@testable import drinkpulse

/// The text of the alert after an import (plan 0057).
@MainActor
struct ImportResultMessageTests {

    @Test func message_onlyTemplates() {
        let result = ImportResult(imported: 0, skipped: 0, failed: 0, errors: [], templatesImported: 2, templatesFailed: 1)
        #expect(result.message == "0 imported\n2 templates imported\n1 templates failed")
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
            1 templates failed
            """)
    }

    @Test func message_csv_hasNoTemplateLines() {
        #expect(ImportResult(imported: 2, skipped: 0, failed: 1, errors: []).message == "2 imported\n1 failed")
        #expect(ImportResult(imported: 0, skipped: 0, failed: 0, errors: []).message == "0 imported")
    }
}
