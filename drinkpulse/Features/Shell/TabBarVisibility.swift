import OSLog
import SwiftUI
import UIKit

/// The tab bar shows on a tab's root screen and hides while a screen is pushed over it: Edit
/// Drink and its type list in History, the Settings guideline picker (it always pushes), and the
/// Preferences pickers at accessibility sizes (owner decision 2026-11-29, a HIG Tab bars
/// deviation: the HIG keeps the bar visible except under a modal).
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
    /// With a `coordinator` (a push or pop in progress), showing the bar follows the transition.
    static func update(
        _ controller: UITabBarController, animated: Bool,
        coordinator: (any UIViewControllerTransitionCoordinator)? = nil
    ) {
        // A reveal in flight settles itself when its transition ends (see `reveal`).
        guard !revealing.contains(ObjectIdentifier(controller)) else { return }
        let hidden = hidesTabBar(for: controller.selectedTab?.viewController)
        guard hidden != controller.isTabBarHidden else { return }
        logger.debug("Tab bar hidden: \(hidden)")
        if !hidden, animated, let coordinator {
            reveal(controller, alongside: coordinator)
        } else {
            controller.setTabBarHidden(hidden, animated: animated)
        }
    }

    /// Fades and slides the bar in over the whole pop, driven by the swipe-back
    /// progress when the pop is interactive, and makes it tappable only once the pop has finished
    /// (`UIViewControllerTransitionCoordinator.animateAlongsideTransition(in:animation:completion:)`:
    /// the bar is outside the transition's container view). A cancelled swipe hides it again.
    private static func reveal(
        _ controller: UITabBarController,
        alongside coordinator: any UIViewControllerTransitionCoordinator
    ) {
        let bar = controller.tabBar
        let key = ObjectIdentifier(controller)
        controller.setTabBarHidden(false, animated: false)
        bar.isUserInteractionEnabled = false
        bar.alpha = 0
        // Reduce Motion: fade only, no slide.
        let offset = UIAccessibility.isReduceMotionEnabled ? 0 : revealOffset
        bar.transform = CGAffineTransform(translationX: 0, y: offset)
        let settle = {
            bar.transform = .identity
            bar.alpha = 1
            bar.isUserInteractionEnabled = true
        }
        revealing.insert(key)
        let started = coordinator.animateAlongsideTransition(in: bar, animation: { _ in
            bar.alpha = 1
            bar.transform = .identity
        }, completion: { context in
            revealing.remove(key)
            if context.isCancelled {
                // Hide while still transparent and lay out, so the reset alpha is never drawn
                // on a visible bar: otherwise a cancelled swipe flashes the glass grey.
                controller.setTabBarHidden(true, animated: false)
                controller.view.layoutIfNeeded()
            }
            settle()
            update(controller, animated: false)
        })
        if !started {
            revealing.remove(key)
            settle()
        }
    }

    private static let revealOffset: CGFloat = 24

    /// Tab bar controllers whose bar is fading in alongside a transition.
    @MainActor private static var revealing: Set<ObjectIdentifier> = []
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
