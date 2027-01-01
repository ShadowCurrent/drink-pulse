import SwiftData
import SwiftUI

/// The environment values the shell's screens read (ADR-0014).
///
/// Each tab page is the root of its own `UIHostingController`, which does not inherit the
/// environment of `RootShellView`, so the shell injects these into every page. A new `@Entry`
/// that tab content reads must be added here. `numbersCountDown` is set inside Insights and
/// needs no passthrough; `healthService` is app-level state that History rows, the edit screen
/// and the Settings Health section read.
struct ShellEnvironment: ViewModifier {
    let modelContext: ModelContext
    let healthService: HealthService?
    let firstRunRevealed: Bool
    let addDrink: AddDrinkAction
    let drinkLogged: DrinkLoggedAction
    let recoveredData: RecoveredDataModel?
    let openForms: OpenForms?
    let restartOnboarding: OnboardingRestartAction
    #if DEBUG
    let replayOnboarding: OnboardingReplayAction
    #endif

    func body(content: Content) -> some View {
        let injected = content
            .environment(\.modelContext, modelContext)
            .environment(\.healthService, healthService)
            .environment(\.firstRunRevealed, firstRunRevealed)
            .environment(\.addDrink, addDrink)
            .environment(\.drinkLogged, drinkLogged)
            .environment(\.recoveredData, recoveredData)
            .environment(\.openForms, openForms)
            .environment(\.restartOnboarding, restartOnboarding)
        #if DEBUG
        injected.environment(\.replayOnboarding, replayOnboarding)
        #else
        injected
        #endif
    }
}
