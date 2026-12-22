import Testing
import Foundation
@testable import drinkpulse

struct UserProfileTests {

    // MARK: - touch

    @Test func touch_advancesModifiedDate() {
        let past = Date(timeIntervalSince1970: 1_000)
        let profile = UserProfile()
        profile.modifiedDate = past
        profile.touch()
        #expect(profile.modifiedDate > past)
    }

    // MARK: - abvStepPermille

    @Test(arguments: [(1, 1), (5, 5), (0, 5), (10, 5), (-1, 5)])
    func abvStepPermille_unknownStoredPrecision_isTheDefault(stored: Int, step: Int) {
        #expect(UserProfile(abvPrecisionPermille: stored).abvStepPermille == step)
    }

    @Test func abvStepPermille_set_storesThePrecision() {
        let profile = UserProfile(abvPrecisionPermille: 0)
        profile.abvStepPermille = 1
        #expect(profile.abvPrecisionPermille == 1)
    }

    @MainActor
    @Test func backup_unknownStoredPrecision_holdsTheDefault() {
        #expect(ProfileRecord(from: UserProfile(abvPrecisionPermille: 10)).abvPrecisionPermille == 5)
    }
}
