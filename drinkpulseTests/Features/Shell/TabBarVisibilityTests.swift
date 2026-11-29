import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct TabBarVisibilityTests {
    /// A tab root like the shell's: a container with an embedded navigation controller.
    private func makeTabRoot(pushed: Int) -> UIViewController {
        let root = UIViewController()
        let navigation = UINavigationController(rootViewController: UIViewController())
        for _ in 0..<pushed { navigation.pushViewController(UIViewController(), animated: false) }
        root.addChild(navigation)
        root.view.addSubview(navigation.view)
        navigation.didMove(toParent: root)
        return root
    }

    private func makeTabBarController(pushed: Int) throws -> UITabBarController {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        let tabRoot = makeTabRoot(pushed: pushed)
        let controller = UITabBarController(tabs: [
            UITab(title: "One", image: nil, identifier: "one") { _ in tabRoot },
        ])
        let window = UIWindow(windowScene: scene)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.view.layoutIfNeeded()
        return controller
    }

    @Test func test_hidesTabBar_isFalse_onRootScreen() {
        #expect(!TabBarVisibility.hidesTabBar(for: makeTabRoot(pushed: 0)))
    }

    @Test func test_hidesTabBar_isTrue_withPushedScreen_evenOutsideWindow() {
        #expect(TabBarVisibility.hidesTabBar(for: makeTabRoot(pushed: 1)))
    }

    @Test func test_hidesTabBar_isFalse_withoutTab() {
        #expect(!TabBarVisibility.hidesTabBar(for: nil))
    }

    @Test func test_update_hidesBar_whileSelectedTabShowsPushedScreen() throws {
        let controller = try makeTabBarController(pushed: 1)
        TabBarVisibility.update(controller, animated: false)
        #expect(controller.isTabBarHidden)
    }

    /// Regression: the bar was found hidden on a root screen; any update must show it again.
    @Test func test_update_showsStaleHiddenBar_onRootScreen() throws {
        let controller = try makeTabBarController(pushed: 0)
        controller.setTabBarHidden(true, animated: false)
        TabBarVisibility.update(controller, animated: false)
        #expect(!controller.isTabBarHidden)
    }
}
