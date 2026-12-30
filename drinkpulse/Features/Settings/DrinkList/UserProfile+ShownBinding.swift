import SwiftUI

@MainActor
extension UserProfile {
    /// The switch of a built-in type in Drink List: on means shown. `setHidden` touches on a real change.
    /// Like `touchingBinding`, it keeps its last value and writes nothing once the profile is removed.
    func shownBinding(for type: DrinkCategory) -> Binding<Bool> {
        let row = DrinkTypeGroup.pickerCategory(for: type)
        let last = !hiddenTypes.contains(row)
        return Binding(
            get: { self.isRemoved ? last : !self.hiddenTypes.contains(row) },
            set: { isShown in
                guard !self.isRemoved else { return }
                self.setHidden(!isShown, type: row)
            }
        )
    }
}
