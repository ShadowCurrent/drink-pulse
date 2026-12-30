import Foundation
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct UserProfileShownBindingTests {
    private let past = Date(timeIntervalSince1970: 1_000)

    private func makeProfile() -> UserProfile {
        let profile = UserProfile(unitSystem: .metric)
        profile.modifiedDate = past
        return profile
    }

    @Test func on_meansShown() {
        let profile = makeProfile()
        let beer = profile.shownBinding(for: .beer)
        #expect(beer.wrappedValue)
        beer.wrappedValue = false
        #expect(!beer.wrappedValue)
        #expect(profile.hiddenTypes == [.beer])
        #expect(profile.modifiedDate > past)
        beer.wrappedValue = true
        #expect(profile.hiddenTypes.isEmpty)
    }

    @Test func theSameValue_doesNotTouch() {
        let profile = makeProfile()
        profile.shownBinding(for: .beer).wrappedValue = true
        #expect(profile.modifiedDate == past)
    }

    @Test func aRemovedProfile_isNeitherReadNorChanged() throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let profile = makeProfile()
        profile.setHidden(true, type: .wine)
        container.mainContext.insert(profile)
        try container.mainContext.save()
        let wine = profile.shownBinding(for: .wine)
        container.mainContext.delete(profile)
        try container.mainContext.save()
        try #require(profile.isRemoved)
        wine.wrappedValue = true
        #expect(!wine.wrappedValue)
    }
}
