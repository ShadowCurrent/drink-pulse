import UIKit

/// What a tap on the already-selected tab does, as a SwiftUI `TabView` and a UIKit tab bar with
/// navigation-controller roots both do: pop a pushed screen back to the root first, and only on
/// the root scroll the page to the top.
///
/// The shell's tab roots are `UIHostingController`s, so UIKit's built-in reselect behavior (which
/// needs a `UINavigationController` root) never runs. The navigation controllers sit inside: the
/// one behind a SwiftUI `NavigationStack`, or History's own (ADR-0015). Popping goes through
/// `UINavigationController`, the same path as the back button and the swipe-back gesture.
enum TabReselect {
    enum Outcome: Equatable {
        case poppedToRoot
        case scrolledToTop
        case none
    }

    @discardableResult
    static func handle(in root: UIViewController, animated: Bool = true) -> Outcome {
        if let navigation = pushedNavigationController(in: root) {
            navigation.popToRootViewController(animated: animated)
            return .poppedToRoot
        }
        guard let view = root.viewIfLoaded else { return .none }
        return TabReselectScroller.scrollToTop(in: view, animated: animated) ? .scrolledToTop : .none
    }

    /// The innermost navigation controller under `root` with a screen pushed on its root. With
    /// `onScreenOnly`, controllers whose view is not in a window are skipped.
    static func pushedNavigationController(
        in root: UIViewController, onScreenOnly: Bool = true
    ) -> UINavigationController? {
        var found: UINavigationController?
        var queue: [UIViewController] = [root]
        while !queue.isEmpty {
            let controller = queue.removeFirst()
            guard controller.isViewLoaded, !onScreenOnly || controller.view.window != nil else { continue }
            if let navigation = controller as? UINavigationController, navigation.viewControllers.count > 1 {
                found = navigation
            }
            queue.append(contentsOf: controller.children)
        }
        return found
    }
}
