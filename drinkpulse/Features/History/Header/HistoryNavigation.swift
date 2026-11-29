import SwiftUI

/// A screen the History header can push onto its UIKit navigation stack.
enum HistoryDestination {
    case editEvent(EditEventRoute)
    /// Edit Drink's type list. `onSelect` has the parameter type of `DrinkTypeSelectionView`.
    case typeList(current: DrinkCategory, onSelect: (DrinkCategory?) -> Void)
}

/// Pushes and pops History screens through the UIKit navigation controller (ADR-0015).
///
/// Under the UIKit header there is no `NavigationStack`: a `NavigationLink` renders dimmed and
/// the SwiftUI `dismiss` action does not pop the stack (it dismisses a presentation or pops a
/// `NavigationStack`). Rows and Edit Drink call this instead. The default value does nothing, so
/// previews and screens outside the header stay inert, as `AddDrinkAction` does.
struct HistoryNavigation {
    var push: @MainActor (HistoryDestination) -> Void = { _ in }
    var pop: @MainActor () -> Void = {}
}

extension EnvironmentValues {
    @Entry var historyNavigation = HistoryNavigation()
}
