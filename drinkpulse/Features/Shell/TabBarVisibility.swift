import OSLog
import SwiftUI
import UIKit

/// The tab bar shows on a tab's root screen and hides while a screen is pushed over it: Edit
/// Drink and its type list in History, the Settings pickers at accessibility sizes (owner
/// decision 2026-11-29, a HIG Tab bars deviation: the HIG keeps the bar visible except under a
/// modal).
///
/// `hidesBottomBarWhenPushed` has no effect here: each tab's navigation controller is nested in
/// the tab's hosting controller instead of being the tab's root. So the shell derives the state
/// from the selected tab's navigation stack and applies it with
/// `UITabBarController.setTabBarHidden(_:animated:)`. Nothing sets it one way and relies on a
/// later call to undo it: every update recomputes it from the stack, so a missed event cannot
/// leave the bar hidden on a root screen.
enum TabBarVisibility {
    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "Shell")

    /// Whether the bar should hide: the tab shows a screen pushed on a navigation root. The
    /// window is not checked, as a tab that is being selected may not be in the window yet.
    static func hidesTabBar(for tabRoot: UIViewController?) -> Bool {
        guard let tabRoot else { return false }
        return TabReselect.pushedNavigationController(in: tabRoot, onScreenOnly: false) != nil
    }

    /// Applies the state for the selected tab. Called when a tab or a root screen appears or
    /// disappears, and when the app returns to the foreground.
    static func update(_ controller: UITabBarController, animated: Bool) {
        let hidden = hidesTabBar(for: controller.selectedTab?.viewController)
        guard hidden != controller.isTabBarHidden else { return }
        logger.debug("Tab bar hidden: \(hidden)")
        controller.setTabBarHidden(hidden, animated: animated)
    }
}

/// Updates the shell's tab bar when a tab's SwiftUI root screen appears or disappears, which is
/// when a screen is pushed over it or popped back to it. Its controller is a child of the root
/// screen's hosting controller, so UIKit forwards the root's appearance calls to it.
struct TabBarVisibilitySync: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            if let tabBarController { TabBarVisibility.update(tabBarController, animated: animated) }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if let tabBarController { TabBarVisibility.update(tabBarController, animated: animated) }
        }
    }
}

extension View {
    /// Keeps the tab bar in step with pushes over this tab root screen (`TabBarVisibility`).
    func syncsTabBarVisibility() -> some View {
        background {
            TabBarVisibilitySync()
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
    }
}
