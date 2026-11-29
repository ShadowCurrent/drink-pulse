import SwiftUI
import UIKit

/// Native search for the History List (ADR-0015): a `UISearchController` with the All / Named /
/// Unnamed scope bar and a results controller. The search is attached only on List with at
/// least one event (`HistoryHeaderState.showsSearch`); the results controller covers the page
/// only while the filter is active.
extension HistoryHostingController {
    func makeResultsHost() -> UIHostingController<HistorySearchResultsRootView> {
        let host = UIHostingController(rootView: makeResultsRootView())
        host.view.accessibilityIdentifier = HistoryAccessibilityID.searchResultsHost
        return host
    }

    func makeResultsRootView() -> HistorySearchResultsRootView {
        HistorySearchResultsRootView(state: state, environment: environment, navigation: navigation)
    }

    func makeSearchController() -> UISearchController {
        let controller = UISearchController(searchResultsController: resultsHost)
        controller.searchResultsUpdater = self
        // The results controller is driven by the filter, not by "any text typed".
        controller.automaticallyShowsSearchResultsController = false
        controller.showsSearchResultsController = false
        controller.scopeBarActivation = .onSearchActivation

        let bar = controller.searchBar
        bar.delegate = self
        bar.placeholder = String(localized: "history.search.prompt")
        bar.scopeButtonTitles = HistorySearchScope.allCases.map(\.label)
        // UIKit exposes no public view for the scope bar, so it has no identifier; tests
        // address its buttons by their labels (All, Named, Unnamed).
        bar.accessibilityIdentifier = HistoryAccessibilityID.searchBar
        bar.searchTextField.accessibilityIdentifier = HistoryAccessibilityID.searchField
        return controller
    }

    /// Attaches the search controller when `state.showsSearch` turns true, detaches it (and
    /// clears the search) when it turns false.
    func applySearchAvailability() {
        let attached = navigationItem.searchController != nil
        if state.showsSearch {
            guard !attached else { return }
            // Set here, not in viewDidLoad: a placement set in viewDidLoad read back as
            // automatic once the controller was attached later (iOS 27.2 simulator; cause not
            // determined), and the search bar did not show. Stacked puts it under the title bar.
            navigationItem.preferredSearchBarPlacement = .stacked
            navigationItem.hidesSearchBarWhenScrolling = false
            navigationItem.searchController = searchController
        } else if attached {
            let controller = searchController
            controller.isActive = false
            controller.showsSearchResultsController = false
            view.accessibilityElementsHidden = false
            controller.searchBar.text = nil
            controller.searchBar.selectedScopeButtonIndex = 0
            navigationItem.searchController = nil
            state.resetSearch()
        }
    }

    /// The results controller is shown only while the filter is active. The page below stays in
    /// the view hierarchy, so it is hidden from accessibility while the results cover it: a
    /// covered list must not be readable by VoiceOver or found by UI queries.
    func syncResultsVisibility() {
        searchController.showsSearchResultsController = state.showsSearchResults
        view.accessibilityElementsHidden = state.showsSearchResults
    }
}

extension HistoryHostingController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        state.setSearchText(searchController.searchBar.text ?? "")
        syncResultsVisibility()
    }
}

extension HistoryHostingController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, selectedScopeButtonIndexDidChange selectedScope: Int) {
        state.setScope(index: selectedScope)
        syncResultsVisibility()
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.selectedScopeButtonIndex = 0
        state.resetSearch()
        syncResultsVisibility()
    }
}
