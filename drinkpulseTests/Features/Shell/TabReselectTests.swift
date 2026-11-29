import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct TabReselectTests {
    private let window: UIWindow

    init() throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
    }

    /// A container with an embedded navigation controller, like a hosting controller whose
    /// SwiftUI `NavigationStack` (or History's UIKit header) is a child.
    private func makeTab(pushed: Int) -> (root: UIViewController, navigation: UINavigationController) {
        let root = UIViewController()
        let navigation = UINavigationController(rootViewController: UIViewController())
        for _ in 0..<pushed { navigation.pushViewController(UIViewController(), animated: false) }
        root.addChild(navigation)
        root.view.addSubview(navigation.view)
        navigation.view.frame = root.view.bounds
        navigation.didMove(toParent: root)
        window.rootViewController = root
        window.makeKeyAndVisible()
        root.view.layoutIfNeeded()
        return (root, navigation)
    }

    @Test func test_handle_popsToRoot_whenScreenIsPushed() {
        let tab = makeTab(pushed: 2)
        #expect(TabReselect.handle(in: tab.root, animated: false) == .poppedToRoot)
        #expect(tab.navigation.viewControllers.count == 1)
    }

    @Test func test_handle_scrollsToTop_whenOnRoot() {
        let tab = makeTab(pushed: 0)
        let scrollView = UIScrollView(frame: tab.root.view.bounds)
        scrollView.contentSize = CGSize(width: 400, height: 5_000)
        scrollView.contentOffset = CGPoint(x: 0, y: 900)
        tab.navigation.topViewController?.view.addSubview(scrollView)
        #expect(TabReselect.handle(in: tab.root, animated: false) == .scrolledToTop)
        #expect(scrollView.contentOffset.y == -scrollView.adjustedContentInset.top)
    }

    @Test func test_handle_doesNothing_onRootWithoutScrollView() {
        let tab = makeTab(pushed: 0)
        #expect(TabReselect.handle(in: tab.root, animated: false) == .none)
    }

    @Test func test_handle_doesNothing_whenViewNotLoaded() {
        #expect(TabReselect.handle(in: UIViewController(), animated: false) == .none)
    }

    @Test func test_pushedNavigationController_prefersInnermost() {
        let tab = makeTab(pushed: 1)
        let top = tab.navigation.topViewController ?? UIViewController()
        let inner = UINavigationController(rootViewController: UIViewController())
        inner.pushViewController(UIViewController(), animated: false)
        top.addChild(inner)
        top.view.addSubview(inner.view)
        inner.didMove(toParent: top)
        #expect(TabReselect.pushedNavigationController(in: tab.root) === inner)
    }

    @Test func test_pushedNavigationController_ignoresOffscreenControllers() {
        let root = UIViewController()
        let navigation = UINavigationController(rootViewController: UIViewController())
        navigation.pushViewController(UIViewController(), animated: false)
        root.addChild(navigation)
        #expect(TabReselect.pushedNavigationController(in: root) == nil)
    }
}
