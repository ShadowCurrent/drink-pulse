import SwiftUI
import SwiftData

/// The page of the search results controller (ADR-0015): the filtered results while the filter
/// is active, clear otherwise. The controller itself is shown only while a filter is active, so
/// with nothing to filter the page's own list stays visible at its scroll position.
struct HistorySearchResultsPage: View {
    let state: HistoryHeaderState

    @Query private var profiles: [UserProfile]
    @State private var vm = HistoryViewModel()

    init(state: HistoryHeaderState) {
        self.state = state
        var descriptor = FetchDescriptor<UserProfile>()
        descriptor.fetchLimit = 1
        _profiles = Query(descriptor)
    }

    var body: some View {
        let filter = state.filter
        if filter.isActive {
            HistorySearchResultsQueryView(filter: filter, vm: vm, profile: profiles.first.ifNotRemoved)
        } else {
            Color.clear
        }
    }
}

/// Root view of the search results controller: same environment, navigator and backdrop as the
/// History root page. Rows push through the navigator of the root controller.
struct HistorySearchResultsRootView: View {
    let state: HistoryHeaderState
    let environment: ShellEnvironment
    let navigation: HistoryNavigation

    var body: some View {
        HistorySearchResultsPage(state: state)
            .modifier(environment)
            .environment(\.historyNavigation, navigation)
            .background { BrandBackdrop().ignoresSafeArea() }
    }
}

#if DEBUG
@MainActor
private func previewState(text: String, scopeIndex: Int = 0) -> HistoryHeaderState {
    let state = HistoryHeaderState()
    state.setHasEvents(true)
    state.setSearchText(text)
    state.setScope(index: scopeIndex)
    return state
}

#Preview("Text: guin") {
    let container = HistorySearchPreviewData.container()
    HistorySearchResultsRootView(
        state: previewState(text: "guin"),
        environment: .preview(container: container), navigation: HistoryNavigation()
    )
}

#Preview("Scope only: Named") {
    let container = HistorySearchPreviewData.container()
    HistorySearchResultsRootView(
        state: previewState(text: "", scopeIndex: 1),
        environment: .preview(container: container), navigation: HistoryNavigation()
    )
}

#Preview("No results") {
    let container = HistorySearchPreviewData.container()
    HistorySearchResultsRootView(
        state: previewState(text: "zzz"),
        environment: .preview(container: container), navigation: HistoryNavigation()
    )
}
#endif
