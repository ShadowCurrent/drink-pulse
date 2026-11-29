import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct TabReselectScrollerTests {
    private let window: UIWindow

    init() throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        window.isHidden = false
    }

    private func makeRoot() -> UIView {
        let root = UIView(frame: window.bounds)
        window.addSubview(root)
        return root
    }

    private func scrollView(_ frame: CGRect, in parent: UIView) -> UIScrollView {
        let view = UIScrollView(frame: frame)
        view.contentSize = CGSize(width: frame.width, height: 5_000)
        parent.addSubview(view)
        return view
    }

    @Test func test_primaryScrollView_isNil_whenRootIsNotInWindow() {
        let root = UIView(frame: window.bounds)
        _ = scrollView(root.bounds, in: root)
        #expect(TabReselectScroller.primaryScrollView(in: root) == nil)
    }

    @Test func test_primaryScrollView_picksLargest_overNestedStrip() {
        let root = makeRoot()
        let page = scrollView(root.bounds, in: root)
        _ = scrollView(CGRect(x: 0, y: 100, width: 400, height: 60), in: page)
        #expect(TabReselectScroller.primaryScrollView(in: root) === page)
    }

    @Test func test_primaryScrollView_skipsHiddenOffscreenAndTextViews() {
        let root = makeRoot()
        let hidden = scrollView(root.bounds, in: root)
        hidden.isHidden = true
        _ = scrollView(CGRect(x: 1_000, y: 0, width: 400, height: 800), in: root)
        let text = UITextView(frame: root.bounds)
        root.addSubview(text)
        let noTop = scrollView(root.bounds, in: root)
        noTop.scrollsToTop = false
        let visible = scrollView(CGRect(x: 0, y: 0, width: 100, height: 100), in: root)
        #expect(TabReselectScroller.primaryScrollView(in: root) === visible)
    }

    @Test func test_scrollToTop_resetsOffsetToTopInset() {
        let root = makeRoot()
        let page = scrollView(root.bounds, in: root)
        page.contentInset.top = 50
        page.contentOffset = CGPoint(x: 0, y: 1_200)
        #expect(TabReselectScroller.scrollToTop(in: root, animated: false))
        #expect(page.contentOffset.y == -page.adjustedContentInset.top)
    }

    @Test func test_scrollToTop_returnsFalse_whenNoScrollView() {
        #expect(!TabReselectScroller.scrollToTop(in: makeRoot(), animated: false))
    }
}
