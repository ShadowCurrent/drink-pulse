import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct ShellTabBarControllerTests {

    private static let specs: [ShellTabBarController.TabSpec] = [
        ("home", "Today", "house"),
        ("insights", "Insights", "chart.bar"),
        ("history", "History", "clock"),
        ("settings", "Settings", "gearshape"),
    ].map { id, title, symbol in
        ShellTabBarController.TabSpec(
            identifier: id, title: title, symbol: symbol, viewController: { _ in UIViewController() }
        )
    }

    private func traits(_ category: UIContentSizeCategory, scale: CGFloat) -> UITraitCollection {
        UITraitCollection { mutable in
            mutable.preferredContentSizeCategory = category
            mutable.displayScale = scale
        }
    }

    private func makeController() -> ShellTabBarController {
        ShellTabBarController(specs: Self.specs)
    }

    @Test func test_tabs_keepSpecIdentifiersAndTitlesInOrder() {
        let controller = makeController()
        #expect(controller.tabs.map(\.identifier) == ["home", "insights", "history", "settings"])
        #expect(controller.tabs.map(\.title) == ["Today", "Insights", "History", "Settings"])
    }

    @Test func test_tabImages_areTemplateBitmaps_andSelectedImageIsFilled() throws {
        let controller = makeController()
        controller.refreshImages(for: traits(.large, scale: 3))
        for tab in controller.tabs {
            let image = try #require(tab.image)
            let selected = try #require(tab.selectedImage)
            #expect(image.renderingMode == .alwaysTemplate)
            #expect(image.isSymbolImage == false)
            #expect(selected.isSymbolImage == false)
            #expect(TabSymbolImageTests.alphaCoverage(of: selected) > TabSymbolImageTests.alphaCoverage(of: image))
        }
    }

    @Test func test_refreshImages_rendersLargerImages_atAccessibilitySizes() throws {
        let controller = makeController()
        controller.refreshImages(for: traits(.large, scale: 2))
        let large = try #require(controller.tabs.first?.image).size.height
        controller.refreshImages(for: traits(.accessibilityExtraExtraExtraLarge, scale: 2))
        let accessible = try #require(controller.tabs.first?.image).size.height
        #expect(accessible >= large)
    }

    @Test func test_refreshImages_followsDisplayScale() throws {
        let controller = makeController()
        controller.refreshImages(for: traits(.large, scale: 2))
        #expect(controller.tabs.first?.image?.scale == 2)
        controller.refreshImages(for: traits(.large, scale: 3))
        #expect(controller.tabs.first?.image?.scale == 3)
    }

    @Test func test_refreshImages_skipsWork_whenCategoryAndScaleAreUnchanged() throws {
        let controller = makeController()
        let same = traits(.large, scale: 2)
        controller.refreshImages(for: same)
        let before = controller.tabs.map { [$0.image, $0.selectedImage] }
        controller.refreshImages(for: same)
        let after = controller.tabs.map { [$0.image, $0.selectedImage] }
        for (old, new) in zip(before.flatMap { $0 }, after.flatMap { $0 }) {
            #expect(old === new)
        }
    }

    @Test func test_contentSizeOverride_inWindow_rendersImagesAgain() async throws {
        let controller = makeController()
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        let window = UIWindow(windowScene: scene)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.view.layoutIfNeeded()
        let before = try #require(controller.tabs.first?.image)
        controller.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        for _ in 0..<50 where controller.tabs.first?.image === before {
            controller.view.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(controller.tabs.first?.image !== before)
    }

    @Test func test_refreshImages_rendersAgain_whenCategoryChanges() throws {
        let controller = makeController()
        controller.refreshImages(for: traits(.large, scale: 2))
        let before = try #require(controller.tabs.first?.image)
        controller.refreshImages(for: traits(.accessibilityExtraExtraExtraLarge, scale: 2))
        let after = try #require(controller.tabs.first?.image)
        #expect(before !== after)
    }
}
