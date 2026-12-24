import SwiftUI
import UIKit

/// Root of the History navigation controller: hosts the SwiftUI page, owns the List / Calendar
/// control in the bar and pushes and pops pages (ADR-0015). Search is in
/// `HistoryHostingController+Search`.
///
/// The pages set the soft edge effect style themselves: the automatic style blurs only the status
/// bar while this bar holds nothing but glass controls. A hard style leaves a stuck band under the
/// bar (iOS 27.2 and 27.3).
@MainActor
final class HistoryHostingController: UIHostingController<HistoryRootView> {
    let state: HistoryHeaderState
    private(set) var environment: ShellEnvironment

    /// Created on first use. Members the search extension needs are internal, not private.
    lazy var resultsHost: UIHostingController<HistorySearchResultsRootView> = makeResultsHost()
    lazy var searchController: UISearchController = makeSearchController()

    init(environment: ShellEnvironment, initialSegment: HistorySegment) {
        let state = HistoryHeaderState(segment: initialSegment)
        self.state = state
        self.environment = environment
        super.init(rootView: HistoryRootView(
            state: state, environment: environment, navigation: HistoryNavigation()
        ))
        // `self` cannot be captured before `super.init`, so the real navigator comes now.
        rootView = makeRootView()
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "tab.history")
        definesPresentationContext = true
        navigationItem.titleView = makeSegmentedControl()

        state.onSearchAvailabilityChange = { [weak self] in self?.applySearchAvailability() }
        applySearchAvailability()
    }

    /// A push over this root hides the tab bar and the pop back shows it (`TabBarVisibility`).
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard let tabBarController else { return }
        TabBarVisibility.update(
            tabBarController, animated: animated, coordinator: transitionCoordinator
        )
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        guard let tabBarController else { return }
        TabBarVisibility.update(
            tabBarController, animated: animated, coordinator: transitionCoordinator
        )
    }

    func update(environment: ShellEnvironment) {
        self.environment = environment
        rootView = makeRootView()
        resultsHost.rootView = makeResultsRootView()
    }

    // MARK: - Bar

    private func makeSegmentedControl() -> UISegmentedControl {
        let actions = HistorySegment.allCases.map { segment in
            UIAction(title: segment.label) { [weak self] _ in self?.state.select(segment) }
        }
        let control = UISegmentedControl(frame: .zero, actions: actions)
        control.selectedSegmentIndex = state.segmentIndex
        control.accessibilityLabel = String(localized: "history.segment.picker")
        control.accessibilityIdentifier = HistoryAccessibilityID.segment
        // The default control is 48 pt tall and overhangs the 44 pt title row by 2 pt. An
        // interactive pop clips bar content to the bar, which cut the control's top edge while
        // swiping back from Edit Drink. 44 pt also matches the bar's Add button. Just below
        // required, so a shorter title row could never log an unsatisfiable constraint.
        let height = control.heightAnchor.constraint(equalToConstant: 44)
        height.priority = .required - 1
        height.isActive = true
        return control
    }

    // MARK: - Navigation

    /// Held weakly by the closures: rows in the root page, the search results controller and
    /// every pushed page share it, and none of them may keep this controller alive.
    var navigation: HistoryNavigation {
        HistoryNavigation(
            push: { [weak self] in self?.push($0) },
            pop: { [weak self] in self?.pop() }
        )
    }

    private func makeRootView() -> HistoryRootView {
        HistoryRootView(state: state, environment: environment, navigation: navigation)
    }

    /// Ignored while a transition runs: a rapid second tap must not start a nested push.
    private func push(_ destination: HistoryDestination) {
        guard let navigationController, navigationController.transitionCoordinator == nil else { return }
        let page: UIViewController
        switch destination {
        case .editEvent(let route):
            page = pushedHost(EditEventDestination(route: route))
        case .typeList(let current, let onSelect):
            page = pushedHost(DrinkTypeSelectionView(current: current, onSelect: onSelect))
        }
        navigationController.pushViewController(page, animated: true)
    }

    /// Does nothing on the root (UINavigationController.popViewController).
    private func pop() {
        navigationController?.popViewController(animated: true)
    }

    private func pushedHost(_ content: some View) -> UIViewController {
        UIHostingController(rootView: HistoryPushedPage(
            content: content, environment: environment, navigation: navigation
        ))
    }
}
