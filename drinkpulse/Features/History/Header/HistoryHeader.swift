import SwiftUI
import UIKit

/// The History tab: a `UINavigationController` whose root is `HistoryHostingController`
/// (ADR-0015). UIKit owns the bar items (segmented control, search); the SwiftUI page is the
/// hosting controller's own root view, so SwiftUI registers its scroll view with the bar and the
/// system default (soft) scroll edge effect applies.
struct HistoryHeader: UIViewControllerRepresentable {
    let environment: ShellEnvironment
    var initialSegment: HistorySegment = .list

    func makeUIViewController(context: Context) -> UINavigationController {
        UINavigationController(
            rootViewController: HistoryHostingController(
                environment: environment, initialSegment: initialSegment
            )
        )
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {
        (controller.viewControllers.first as? HistoryHostingController)?
            .update(environment: environment)
    }
}
