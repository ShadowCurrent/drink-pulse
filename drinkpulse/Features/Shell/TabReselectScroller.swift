import UIKit

/// Scrolls a tab's visible content to the top when the user taps its already-selected tab.
///
/// UIKit gives this for free only when a tab's root view controller is a `UINavigationController`.
/// The shell's tab roots are `UIHostingController`s (SwiftUI `NavigationStack` inside), so the
/// reselect gesture is handled here instead; SwiftUI's `TabView` did this on its own before the
/// UIKit tab bar (ADR-0014).
enum TabReselectScroller {
    /// Scrolls the main on-screen scroll view under `root` to its top. Returns whether one was found.
    @discardableResult
    static func scrollToTop(in root: UIView, animated: Bool = true) -> Bool {
        guard let scrollView = primaryScrollView(in: root) else { return false }
        let top = expandedTopInset(of: scrollView, layoutRoot: root)
        scrollView.setContentOffset(CGPoint(x: scrollView.contentOffset.x, y: -top), animated: animated)
        return true
    }

    /// The top inset shrinks while a large title is collapsed, so `-adjustedContentInset.top` alone
    /// would leave the title collapsed. This pulls past the top so the navigation bar expands and
    /// reports its expanded inset, then restores the offset. It all runs before the next frame, so
    /// nothing is drawn in between; the animated scroll then expands the title as it arrives.
    private static func expandedTopInset(of scrollView: UIScrollView, layoutRoot: UIView) -> CGFloat {
        let original = scrollView.contentOffset
        let collapsedTop = scrollView.adjustedContentInset.top
        scrollView.contentOffset = CGPoint(x: original.x, y: -collapsedTop - overscroll)
        layoutRoot.layoutIfNeeded()
        let expandedTop = scrollView.adjustedContentInset.top
        scrollView.contentOffset = original
        layoutRoot.layoutIfNeeded()
        return max(collapsedTop, expandedTop)
    }

    /// Enough to fully expand a large title, including at the largest accessibility sizes.
    private static let overscroll: CGFloat = 400

    /// The largest visible, vertically scrolling scroll view in the window under `root`.
    /// The largest one is the page itself, not a nested horizontal strip or a text view.
    static func primaryScrollView(in root: UIView) -> UIScrollView? {
        guard let window = root.window else { return nil }
        var best: (view: UIScrollView, area: CGFloat)?
        var queue: [UIView] = [root]
        while !queue.isEmpty {
            let view = queue.removeFirst()
            guard !view.isHidden, view.alpha > 0.01 else { continue }
            if let scrollView = view as? UIScrollView, isCandidate(scrollView, in: window) {
                let frame = scrollView.convert(scrollView.bounds, to: window).intersection(window.bounds)
                let area = frame.width * frame.height
                if area > (best?.area ?? 0) { best = (scrollView, area) }
            }
            queue.append(contentsOf: view.subviews)
        }
        return best?.view
    }

    private static func isCandidate(_ scrollView: UIScrollView, in window: UIWindow) -> Bool {
        guard scrollView.scrollsToTop, scrollView.isScrollEnabled,
              !(scrollView is UITextView) else { return false }
        let frame = scrollView.convert(scrollView.bounds, to: window)
        return frame.intersects(window.bounds)
    }
}
