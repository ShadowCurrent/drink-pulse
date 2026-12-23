import SwiftUI

/// The screens of recovered data as navigation values. A link pushes the value and the stack keeps
/// it, so the screen stays when the row that opened it goes away. `navigationDestination(for:)`
/// must stand outside of lazy rows (Apple: "Understanding the navigation stack").
enum RecoveredDataRoute: Hashable {
    /// The copy with this id of `RecoveredCopyEntry`.
    case copy(String)
    /// Every copy the user has not handled yet.
    case list

    @ViewBuilder var destination: some View {
        switch self {
        case .copy(let id): RecoveredDataView(id: id)
        case .list: RecoveredDataListView()
        }
    }
}
