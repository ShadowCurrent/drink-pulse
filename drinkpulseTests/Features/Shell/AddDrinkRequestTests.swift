import Testing
@testable import drinkpulse

struct AddDrinkRequestTests {
    @Test func test_request_opensAddDrink_andIsUsedUp() {
        var isPending = true
        #expect(AddDrinkRequest.opensNow(isPending: &isPending, isCovered: false, isFormOpen: false))
        #expect(!isPending)
    }

    @Test func test_request_isIgnoredAndUsedUp_whileAFormIsOpen() {
        var isPending = true
        #expect(!AddDrinkRequest.opensNow(isPending: &isPending, isCovered: false, isFormOpen: true))
        #expect(!isPending, "Otherwise Add Drink would open after a cover or at the next start")
    }

    @Test(arguments: [false, true])
    func test_request_waits_underACover(isFormOpen: Bool) {
        var isPending = true
        #expect(!AddDrinkRequest.opensNow(isPending: &isPending, isCovered: true, isFormOpen: isFormOpen))
        #expect(isPending)
    }

    @Test func test_withoutARequest_nothingOpens() {
        var isPending = false
        #expect(!AddDrinkRequest.opensNow(isPending: &isPending, isCovered: false, isFormOpen: false))
        #expect(!isPending)
    }
}
