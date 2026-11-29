import SwiftUI

/// The root page of the History hosting controller. Gives the page the shell environment, the
/// navigator and the brand backdrop. Applied by hand: a `UIHostingController` root does not
/// inherit the environment of `RootShellView` (ADR-0014), and the navigation container
/// background used by the brand list helpers has no `NavigationStack` to fill.
struct HistoryRootView: View {
    let state: HistoryHeaderState
    let environment: ShellEnvironment
    let navigation: HistoryNavigation

    var body: some View {
        HistoryView(state: state)
            .modifier(environment)
            .environment(\.historyNavigation, navigation)
            .background { BrandBackdrop().ignoresSafeArea() }
    }
}

/// A screen pushed by the History navigator (Edit Drink, its type list): same environment,
/// navigator and backdrop as the root page, so a pushed Edit Drink can push its own type list.
struct HistoryPushedPage<Content: View>: View {
    let content: Content
    let environment: ShellEnvironment
    let navigation: HistoryNavigation

    var body: some View {
        content
            .modifier(environment)
            .environment(\.historyNavigation, navigation)
            .background { BrandBackdrop().ignoresSafeArea() }
    }
}
