import SwiftUI
import UIKit

/// The shell's tab bar: a UIKit `UITabBarController` hosting the four SwiftUI tab pages.
///
/// UIKit is used so the selected tab can show a filled icon while the others stay outline, also
/// live under the dragged Liquid Glass pill (`ShellTabBarController`, `TabSymbolImage`). This is
/// a deliberate exception to the SwiftUI-only stack rule and a HIG Tab bars deviation; see
/// ADR-0014. Selection flows only through the `selection` binding, in both directions.
struct UIKitTabShell: UIViewControllerRepresentable {
    struct Page {
        let tab: AppTab
        let title: String
        /// Outline SF Symbol name; the selected icon is the `.fill` variant of it.
        let symbol: String
        let content: AnyView
    }

    @Binding var selection: AppTab
    let pages: [Page]

    func makeCoordinator() -> Coordinator { Coordinator(selection: $selection, pages: pages) }

    func makeUIViewController(context: Context) -> ShellTabBarController {
        let coordinator = context.coordinator
        let specs = pages.map { page in
            let tab = page.tab
            return ShellTabBarController.TabSpec(
                identifier: Coordinator.identifier(for: tab), title: page.title, symbol: page.symbol
            ) { [weak coordinator] _ in
                // A tab's host is created lazily: it starts from the latest content, not the
                // content captured when the controller was made.
                coordinator?.makeHost(for: tab) ?? UIViewController()
            }
        }
        let controller = ShellTabBarController(specs: specs)
        controller.delegate = coordinator
        coordinator.select(selection, in: controller)
        return controller
    }

    func updateUIViewController(_ controller: ShellTabBarController, context: Context) {
        let coordinator = context.coordinator
        coordinator.selection = $selection
        coordinator.update(pages: pages)
        coordinator.select(selection, in: controller)
    }

    @MainActor
    final class Coordinator: NSObject, UITabBarControllerDelegate {
        var selection: Binding<AppTab>
        private var pages: [Page]
        private var hosts: [AppTab: UIHostingController<AnyView>] = [:]

        init(selection: Binding<AppTab>, pages: [Page]) {
            self.selection = selection
            self.pages = pages
        }

        static func identifier(for tab: AppTab) -> String { "\(tab)" }

        func makeHost(for tab: AppTab) -> UIViewController {
            let content = pages.first { $0.tab == tab }?.content ?? AnyView(EmptyView())
            let host = UIHostingController(rootView: content)
            hosts[tab] = host
            return host
        }

        func update(pages: [Page]) {
            self.pages = pages
            for page in pages {
                hosts[page.tab]?.rootView = page.content
            }
        }

        /// Programmatic selection: only a different tab is assigned.
        func select(_ tab: AppTab, in controller: UITabBarController) {
            let identifier = Self.identifier(for: tab)
            guard let target = controller.tabs.first(where: { $0.identifier == identifier }),
                  controller.selectedTab !== target else { return }
            controller.selectedTab = target
            // A programmatic switch (a notification tap) can leave a tab with a pushed screen.
            TabBarVisibility.update(controller, animated: false)
        }

        /// A tap on the already-selected tab pops to its root, or on the root scrolls to the top.
        func tabBarController(_ tabBarController: UITabBarController, shouldSelectTab tab: UITab) -> Bool {
            if tab === tabBarController.selectedTab, let controller = tab.viewController {
                TabReselect.handle(in: controller)
            }
            return true
        }

        /// User selection: the binding is written only when the tab actually differs.
        func tabBarController(
            _ tabBarController: UITabBarController,
            didSelectTab selectedTab: UITab,
            previousTab: UITab?
        ) {
            TabBarVisibility.update(tabBarController, animated: false)
            guard let match = pages.first(where: { Self.identifier(for: $0.tab) == selectedTab.identifier })?.tab,
                  selection.wrappedValue != match else { return }
            selection.wrappedValue = match
        }
    }
}

#Preview {
    @Previewable @State var selection = AppTab.home
    let tabs: [(AppTab, String, String)] = [
        (.home, "Today", "house"), (.insights, "Insights", "chart.bar"),
        (.history, "History", "clock"), (.settings, "Settings", "gearshape"),
    ]
    UIKitTabShell(selection: $selection, pages: tabs.map { tab, title, symbol in
        UIKitTabShell.Page(
            tab: tab, title: title, symbol: symbol,
            content: AnyView(NavigationStack { Text(title).navigationTitle(title) })
        )
    })
    .ignoresSafeArea()
}
