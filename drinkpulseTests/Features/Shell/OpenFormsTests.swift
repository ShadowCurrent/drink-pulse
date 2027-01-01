import Testing
@testable import drinkpulse

@MainActor
struct OpenFormsTests {
    private let forms = OpenForms()

    @Test func test_isFormOpen_followsOpenedAndClosed() {
        #expect(!forms.isFormOpen)
        let form = OpenForms.Form()
        forms.opened(form)
        #expect(forms.isFormOpen)
        forms.closed(form)
        #expect(!forms.isFormOpen)
    }

    @Test func test_isFormOpen_isFalse_whenTheFormGoesAwayWithoutClosed() {
        var form: OpenForms.Form? = OpenForms.Form()
        if let form { forms.opened(form) }
        #expect(forms.isFormOpen)
        form = nil
        #expect(!forms.isFormOpen)
    }

    @Test func test_closedOfTheFirstForm_keepsTheSecondOneOpen() {
        let first = OpenForms.Form(), second = OpenForms.Form()
        forms.opened(first)
        forms.opened(second)
        forms.closed(first)
        #expect(forms.isFormOpen)
    }
}
