import Testing
import UIKit
@testable import drinkpulse

/// Records whether each visibility change was requested with an animation.
private final class RecordingTabBarController: UITabBarController {
    private(set) var animatedChanges: [Bool] = []

    override func setTabBarHidden(_ hidden: Bool, animated: Bool) {
        animatedChanges.append(animated)
        super.setTabBarHidden(hidden, animated: animated)
    }
}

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

    private func makeTabBarController(pushed: Int) throws -> RecordingTabBarController {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        let tabRoot = makeTabRoot(pushed: pushed)
        let controller = RecordingTabBarController(tabs: [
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

    @Test func test_update_leavesVisibleBarUntouched_onRootScreen() throws {
        let controller = try makeTabBarController(pushed: 0)
        controller.tabBar.alpha = 0.5
        TabBarVisibility.update(controller, animated: false)
        #expect(!controller.isTabBarHidden)
        #expect(controller.tabBar.alpha == 0.5)
    }

    @Test func test_update_hidesBar_whenAnimatedWithoutCoordinator() throws {
        let controller = try makeTabBarController(pushed: 1)
        TabBarVisibility.update(controller, animated: true)
        #expect(controller.isTabBarHidden)
    }

    // MARK: Triggers on the shell's tab bar controller

    private func makeShell(pushed: Int) throws -> ShellTabBarController {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        let tabRoot = makeTabRoot(pushed: pushed)
        let shell = ShellTabBarController(specs: [
            ShellTabBarController.TabSpec(
                identifier: "one", title: "One", symbol: "house", viewController: { _ in tabRoot }
            ),
        ])
        let window = UIWindow(windowScene: scene)
        window.rootViewController = shell
        window.makeKeyAndVisible()
        shell.view.layoutIfNeeded()
        return shell
    }

    @Test func test_shell_hidesBar_whenItAppearsOverPushedScreen() throws {
        let shell = try makeShell(pushed: 1)
        #expect(shell.isTabBarHidden)
    }

    /// Back from the background the bar is recomputed, so a stale hidden bar never survives.
    @Test func test_shell_showsStaleHiddenBar_whenSceneEntersForeground() throws {
        let shell = try makeShell(pushed: 0)
        shell.setTabBarHidden(true, animated: false)
        NotificationCenter.default.post(name: UIScene.willEnterForegroundNotification, object: nil)
        #expect(!shell.isTabBarHidden)
    }

    // MARK: Reveal alongside a pop

    private func navigation(in controller: UITabBarController) throws -> UINavigationController {
        let root = try #require(controller.selectedTab?.viewController)
        return try #require(root.children.compactMap { $0 as? UINavigationController }.first)
    }

    /// A shell whose bar was hidden for a pushed screen and whose stack has just been popped.
    private func makePoppedController() throws -> (RecordingTabBarController, UINavigationController) {
        let controller = try makeTabBarController(pushed: 1)
        TabBarVisibility.update(controller, animated: false)
        let navigation = try navigation(in: controller)
        navigation.popToRootViewController(animated: false)
        return (controller, navigation)
    }

    @Test func test_update_showsBarAtOnce_whenAnimatedWithoutStartingCoordinator() throws {
        let (controller, _) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator(startsAnimation: false)
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: false)
        #expect(!controller.isTabBarHidden)
        #expect(controller.tabBar.alpha == 1)
        #expect(controller.tabBar.transform == .identity)
        #expect(controller.tabBar.isUserInteractionEnabled)
    }

    @Test func test_update_doesNotReveal_whenNotAnimated() throws {
        let (controller, _) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: false, coordinator: coordinator)
        #expect(coordinator.animateCallCount == 0)
        #expect(!controller.isTabBarHidden)
    }

    @Test func test_update_revealsBarTransparentAndInert_untilTransitionEnds() throws {
        let (controller, _) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: false)
        #expect(!controller.isTabBarHidden)
        #expect(controller.tabBar.alpha == 0)
        #expect(!controller.tabBar.isUserInteractionEnabled)

        coordinator.runAnimation()
        #expect(controller.tabBar.alpha == 1)
        #expect(controller.tabBar.transform == .identity)
        #expect(!controller.tabBar.isUserInteractionEnabled)

        coordinator.finish(cancelled: false)
        #expect(!controller.isTabBarHidden)
        #expect(controller.tabBar.alpha == 1)
        #expect(controller.tabBar.transform == .identity)
        #expect(controller.tabBar.isUserInteractionEnabled)
    }

    @Test func test_update_hidesBarAgain_whenRevealIsCancelledOverPushedScreen() throws {
        let (controller, navigation) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: false)
        // A cancelled swipe back leaves the screen on the stack.
        navigation.pushViewController(UIViewController(), animated: false)
        coordinator.finish(cancelled: true)
        #expect(controller.isTabBarHidden)
        #expect(controller.tabBar.alpha == 1)
        #expect(controller.tabBar.transform == .identity)
    }

    @Test func test_update_isIgnored_whileRevealIsInFlight_andWorksAfterwards() throws {
        let (controller, navigation) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: false)
        navigation.pushViewController(UIViewController(), animated: false)

        TabBarVisibility.update(controller, animated: false)
        #expect(!controller.isTabBarHidden, "A reveal in flight settles itself when it ends")

        coordinator.finish(cancelled: false)
        #expect(controller.isTabBarHidden, "The completion recomputes from the stack")

        navigation.popToRootViewController(animated: false)
        TabBarVisibility.update(controller, animated: false)
        #expect(!controller.isTabBarHidden, "Updates apply again once the reveal has ended")
    }

    // MARK: Vertical bar (iPhone Duo)

    @Test func test_update_keepsVerticalBarHidden_untilFingerLifts() throws {
        let (controller, _) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: true)
        #expect(controller.isTabBarHidden, "Nothing shows when the swipe back starts")

        coordinator.runAnimation()
        TabBarVisibility.update(controller, animated: false)
        #expect(controller.isTabBarHidden, "Nothing shows while the finger is down")

        coordinator.release(cancelled: false)
        #expect(!controller.isTabBarHidden, "The bar comes in with the rest of the pop")

        coordinator.finish(cancelled: false)
        #expect(!controller.isTabBarHidden)
    }

    /// The Back button: the pop cannot be cancelled, so the bar comes in with it.
    @Test func test_update_showsVerticalBarAtOnce_whenPopIsNotInteractive() throws {
        let (controller, _) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator(isInteractive: false)
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: true)
        #expect(!controller.isTabBarHidden)
    }

    @Test func test_update_animatesVerticalBarIn_whenFingerLifts() throws {
        let (controller, _) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: true)
        coordinator.release(cancelled: false)
        #expect(controller.animatedChanges.last == true)
    }

    @Test func test_update_neverShowsVerticalBar_whenSwipeBackIsCancelled() throws {
        let (controller, navigation) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: true)
        coordinator.release(cancelled: true)
        #expect(controller.isTabBarHidden, "The stack is still popped while the screen slides back")

        // A cancelled swipe back leaves the screen on the stack.
        navigation.pushViewController(UIViewController(), animated: false)
        coordinator.finish(cancelled: true)
        #expect(controller.isTabBarHidden)

        navigation.popToRootViewController(animated: false)
        TabBarVisibility.update(controller, animated: false)
        #expect(!controller.isTabBarHidden, "Updates apply again after a cancelled swipe")
    }

    /// The finger can catch the screen again after lifting and then cancel the pop.
    @Test func test_update_hidesVerticalBarAgain_whenPopIsCancelledAfterRelease() throws {
        let (controller, navigation) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator()
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: true)
        coordinator.release(cancelled: false)
        navigation.pushViewController(UIViewController(), animated: false)
        coordinator.finish(cancelled: true)
        #expect(controller.isTabBarHidden)
    }

    @Test func test_update_showsVerticalBarAtOnce_whenCoordinatorDoesNotStart() throws {
        let (controller, _) = try makePoppedController()
        let coordinator = FakeTransitionCoordinator(startsAnimation: false)
        TabBarVisibility.update(controller, animated: true, coordinator: coordinator, isBarVertical: true)
        #expect(!controller.isTabBarHidden)
    }
}
