import Foundation
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct DrinkListSettingsTests {

    @Test func noProfile_isDefault() {
        let settings = DrinkListSettings(profile: nil)
        #expect(settings == DrinkListSettings())
        #expect(settings.hiddenTypes.isEmpty)
        #expect(settings.layout == .ownSection)
        #expect(settings.showsRecent)
    }

    @Test func profile_isRead() {
        let profile = UserProfile()
        profile.hiddenTypesRaw = "wine,absinthe,beer"
        profile.templateLayout = .byCategory
        profile.showsRecent = false
        #expect(DrinkListSettings(profile: profile)
            == DrinkListSettings(hiddenTypes: [.beer, .wine], layout: .byCategory, showsRecent: false))
    }

    /// A view can be rendered again after Delete All Data with the old query result.
    @Test func removedProfile_isDefault() throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let profile = UserProfile()
        profile.showsRecent = false
        context.insert(profile)
        try context.save()
        context.delete(profile)
        try context.save()

        #expect(DrinkListSettings(profile: profile) == DrinkListSettings())
    }
}
