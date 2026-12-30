import Foundation

/// What the user chose for the Add Drink list. The defaults apply without a profile.
struct DrinkListSettings: Equatable {
    var hiddenTypes: Set<DrinkCategory> = []
    var layout = TemplateLayout.ownSection
    var showsRecent = true
}

extension DrinkListSettings {
    init(profile: UserProfile?) {
        guard let profile = profile.ifNotRemoved else {
            self.init()
            return
        }
        self.init(
            hiddenTypes: profile.hiddenTypes, layout: profile.templateLayout, showsRecent: profile.showsRecent)
    }
}
