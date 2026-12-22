import SwiftUI
import SwiftData

/// Stands where a comparison with a limit would be when no profile exists (15 D-16, D-18): the
/// Guideline Limits card on Today, the Guideline Comparison card in Insights. The button is
/// bordered, not prominent, so it does not compete with the toolbar `+` (as `NoDrinksYetView`).
struct ProfilePromptCard: View {
    @State private var showsSetup = false

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                Text(String(localized: "profileSetup.prompt.message"))
                    .font(.subheadline)
                    .foregroundStyle(Color.dpSecondaryText)
                Button { showsSetup = true } label: {
                    Text(String(localized: "profileSetup.action")).font(.headline)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("profile.setUp")
            }
        } label: {
            CardTitle("profileSetup.prompt.title")
        }
        .sheet(isPresented: $showsSetup) { ProfileSetupSheet() }
    }
}

private struct ProfilePromptCardPreview: View {
    var body: some View {
        NavigationStack {
            ScrollView { ProfilePromptCard().padding() }
                .brandBackground()
        }
        .modelContainer(for: UserProfile.self, inMemory: true)
    }
}

#Preview("Light") { ProfilePromptCardPreview() }

#Preview("Dark") { ProfilePromptCardPreview().preferredColorScheme(.dark) }

#Preview("AX5") { ProfilePromptCardPreview().dynamicTypeSize(.accessibility5) }
