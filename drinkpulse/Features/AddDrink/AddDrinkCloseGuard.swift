import SwiftUI

extension View {
    /// A swipe down does not close the Add Drink sheet while the draft has changes; the close
    /// button on the list asks instead. SwiftUI reports no blocked swipe, so the swipe itself
    /// cannot ask.
    func blocksSwipeToClose(_ draft: AddDrinkDraft?) -> some View {
        interactiveDismissDisabled(draft?.hasChanges ?? false)
    }
}
