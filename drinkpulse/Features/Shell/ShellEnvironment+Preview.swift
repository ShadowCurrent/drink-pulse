import SwiftData

#if DEBUG
extension ShellEnvironment {
    /// A shell environment for previews: the given store, no Health service, inert actions.
    @MainActor
    static func preview(container: ModelContainer) -> ShellEnvironment {
        ShellEnvironment(
            modelContext: container.mainContext,
            healthService: nil,
            firstRunRevealed: true,
            addDrink: AddDrinkAction(),
            drinkLogged: DrinkLoggedAction(),
            recoveredData: nil,
            openForms: nil,
            restartOnboarding: OnboardingRestartAction(action: {}),
            replayOnboarding: OnboardingReplayAction(action: {})
        )
    }
}
#endif
