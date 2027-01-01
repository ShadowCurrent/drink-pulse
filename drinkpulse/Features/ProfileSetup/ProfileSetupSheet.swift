import SwiftUI
import SwiftData

/// The short profile sheet (15 D-18), opened by the prompts on Today, in Insights and in Settings.
/// One page with sex, guideline and units, built from the onboarding parts.
struct ProfileSetupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var vm: ProfileSetupViewModel
    @State private var position = ScrollPosition(edge: .top)

    init(vm: ProfileSetupViewModel = ProfileSetupViewModel()) {
        _vm = State(initialValue: vm)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if vm.saveFailed { failure }
                    ProfileSetupChoices(vm: vm)
                }
                .padding()
            }
            .scrollPosition($position)
            .brandBackground()
            .navigationTitle(String(localized: "profileSetup.action"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { save() }
                        .tint(Brand.accentFill)
                        .disabled(!vm.canSave)
                        .accessibilityLabel(String(localized: "profileSetup.save"))
                        .accessibilityIdentifier("profileSetup.confirm")
                }
            }
            // On the content inside the stack, as in `AddDrinkView`.
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .countsAsOpenForm()
    }

    private var failure: some View {
        Label(String(localized: "profileSetup.saveFailed"), systemImage: "exclamationmark.circle")
            .font(.subheadline)
            .foregroundStyle(Color.dpDeniedText)
            .accessibilityIdentifier("profileSetup.failure")
    }

    private func save() {
        // The prompts behind the sheet turn into the normal cards in the same animation.
        var result = ProfileSetupViewModel.SaveResult.failed
        withMotion(reduceMotion: reduceMotion) { result = vm.save(in: context) }
        switch result {
        case .saved, .alreadyExists:
            dismiss()
        case .failed:
            position.scrollTo(edge: .top)
            AccessibilityNotification.Announcement(String(localized: "profileSetup.saveFailed")).post()
        }
    }
}

private struct ProfileSetupPreview: View {
    let vm: ProfileSetupViewModel

    init(sex: BiologicalSex? = nil, saveFails: Bool = false) {
        vm = ProfileSetupViewModel()
        vm.sex = sex
        if saveFails, let container = try? ModelContainer(
            for: UserProfile.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        ) {
            _ = vm.save(in: container.mainContext) { _ in throw CancellationError() }
        }
    }

    var body: some View {
        ProfileSetupSheet(vm: vm).modelContainer(for: UserProfile.self, inMemory: true)
    }
}

#Preview("Nothing chosen") { ProfileSetupPreview() }

#Preview("Chosen, Dark") { ProfileSetupPreview(sex: .female).preferredColorScheme(.dark) }

#Preview("Save failed") { ProfileSetupPreview(sex: .female, saveFails: true) }

#Preview("AX5") { ProfileSetupPreview(sex: .female).dynamicTypeSize(.accessibility5) }
