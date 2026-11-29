import SwiftUI
import UIKit

/// Hosts a screen pushed onto History's stack: Edit Drink and its type list. The tab bar hides
/// while it shows (owner decision 2026-11-29: an edit flow is not a place to switch tabs).
///
/// `hidesBottomBarWhenPushed` has no effect here: History's navigation controller is nested in
/// the tab's hosting controller instead of being the tab's root, so the tab bar controller is
/// told directly (UITabBarController.setTabBarHidden(_:animated:)). The History root shows it
/// again in its own `viewWillAppear`, which also covers a cancelled swipe back.
final class HistoryPushedHostingController<Content: View>: UIHostingController<Content> {
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        tabBarController?.setTabBarHidden(true, animated: animated)
    }
}
