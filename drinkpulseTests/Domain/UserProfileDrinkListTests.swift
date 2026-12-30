import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct UserProfileDrinkListTests {

    private static let past = Date(timeIntervalSince1970: 1_000)

    private func makeProfile(hidden: String = "", layout: String = "ownSection") -> UserProfile {
        let profile = UserProfile()
        profile.hiddenTypesRaw = hidden
        profile.templateLayoutRaw = layout
        profile.modifiedDate = Self.past
        return profile
    }

    // MARK: - Reading hidden types

    @Test func newProfile_hidesNothing_andShowsRecentAndOwnSection() {
        let profile = UserProfile()
        #expect(profile.hiddenTypes.isEmpty)
        #expect(profile.templateLayout == .ownSection)
        #expect(profile.showsRecent)
    }

    @Test func hiddenTypes_ignoresUnknownValues() {
        #expect(makeProfile(hidden: "beer,absinthe").hiddenTypes == [.beer])
    }

    @Test func hiddenTypes_storedCognac_readsAsBrandy() {
        #expect(makeProfile(hidden: "cognac").hiddenTypes == [.brandy])
        #expect(makeProfile(hidden: "brandy,cognac").hiddenTypes == [.brandy])
    }

    @Test func hiddenTypes_ignoresBlankPartsAndDuplicates() {
        #expect(makeProfile(hidden: ",beer,, ,beer, wine ,").hiddenTypes == [.beer, .wine])
        #expect(makeProfile(hidden: " , ").hiddenTypes.isEmpty)
    }

    // MARK: - Writing hidden types

    @Test func setHidden_hidesAndShowsAType_andTouches() {
        let profile = makeProfile()
        profile.setHidden(true, type: .beer)
        #expect(profile.hiddenTypesRaw == "beer")
        #expect(profile.modifiedDate > Self.past)

        profile.modifiedDate = Self.past
        profile.setHidden(false, type: .beer)
        #expect(profile.hiddenTypesRaw == "")
        #expect(profile.modifiedDate > Self.past)
    }

    @Test func setHidden_keepsUnknownValues_andSorts() {
        let profile = makeProfile(hidden: "wine,absinthe")
        profile.setHidden(true, type: .beer)
        #expect(profile.hiddenTypesRaw == "absinthe,beer,wine")
        profile.setHidden(false, type: .wine)
        #expect(profile.hiddenTypesRaw == "absinthe,beer")
    }

    @Test func setHidden_cognac_isStoredAsBrandy() {
        let profile = makeProfile()
        profile.setHidden(true, type: .cognac)
        #expect(profile.hiddenTypesRaw == "brandy")
        profile.setHidden(false, type: .cognac)
        #expect(profile.hiddenTypesRaw == "")
    }

    @Test(arguments: ["cognac", "brandy,cognac"])
    func setHidden_showingBrandy_removesBrandyAndCognac(stored: String) {
        let profile = makeProfile(hidden: "beer," + stored)
        profile.setHidden(false, type: .brandy)
        #expect(profile.hiddenTypesRaw == "beer")
        #expect(profile.modifiedDate > Self.past)
    }

    @Test func setHidden_dropsBlankPartsAndDuplicates_onTheNextWrite() {
        let profile = makeProfile(hidden: ",wine,, ,wine,absinthe,absinthe, cider ")
        profile.setHidden(true, type: .beer)
        #expect(profile.hiddenTypesRaw == "absinthe,beer,cider,wine")
    }

    @Test(arguments: [
        ("wine,beer", true, DrinkCategory.beer), ("cognac", true, .brandy), ("cognac", true, .cognac),
        (",wine,wine", false, .beer), ("absinthe", false, .brandy),
    ])
    func setHidden_theSameValueAgain_doesNotTouch(stored: String, isHidden: Bool, type: DrinkCategory) {
        let profile = makeProfile(hidden: stored)
        profile.setHidden(isHidden, type: type)
        #expect(profile.hiddenTypesRaw == stored)
        #expect(profile.modifiedDate == Self.past)
    }

    // MARK: - All stored values

    @Test func hiddenTypeValues_holdsUnknownOnes() {
        #expect(makeProfile(hidden: ",beer, absinthe ,beer,cognac").hiddenTypeValues == ["absinthe", "beer", "cognac"])
    }

    /// The values of a backup file: they may hold anything, also the separator.
    @Test func hiddenTypeValues_set_storesCleanSortedValues_andDoesNotTouch() {
        let profile = makeProfile(hidden: "cider")
        profile.hiddenTypeValues = [" wine ", "wine", "", "  ", "absinthe", "gin,beer,"]
        #expect(profile.hiddenTypesRaw == "absinthe,beer,gin,wine")
        #expect(profile.modifiedDate == Self.past)
        profile.hiddenTypeValues = []
        #expect(profile.hiddenTypesRaw == "")
    }

    // MARK: - Template layout

    @Test func templateLayout_unknownValue_readsAsOwnSection() {
        #expect(makeProfile(layout: "grid").templateLayout == .ownSection)
        #expect(makeProfile(layout: "").templateLayout == .ownSection)
    }

    @Test(arguments: TemplateLayout.allCases)
    func templateLayout_set_storesTheRawValue(layout: TemplateLayout) {
        let profile = makeProfile(layout: "grid")
        profile.templateLayout = layout
        #expect(profile.templateLayoutRaw == layout.rawValue)
        #expect(profile.templateLayout == layout)
    }

    /// The raw values are stored: a renamed case would lose the choice of the user.
    @Test func templateLayout_rawValues_arePinned() {
        #expect(TemplateLayout.allCases.map(\.rawValue) == ["ownSection", "byCategory"])
    }
}
