import SwiftUI

/// Starts onboarding again after Delete All Data, called like a function (`restartOnboarding?()`),
/// as `DismissAction` is. Nil outside the shell, so previews show an inert button.
///
/// A bare closure in `@Entry` cannot be compared, so every shell update would invalidate its
/// readers (compiler warning). Only the shell creates one, and its closure only writes the shell's
/// `@State`, so every instance is interchangeable: equality is always `true`.
struct OnboardingRestartAction: Equatable {
    let action: @MainActor () -> Void

    @MainActor
    func callAsFunction() { action() }

    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

extension EnvironmentValues {
    @Entry var restartOnboarding: OnboardingRestartAction?
}
