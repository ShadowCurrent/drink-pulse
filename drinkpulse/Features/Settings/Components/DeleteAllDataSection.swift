import SwiftUI
import SwiftData

/// Text-only destructive button in its own section (FINDINGS trade-off 6); the version
/// footer closes the screen (D0043-5). The delete logic lives in `DeleteAllData`.
///
/// A finished delete leads to onboarding, after one alert when something remains (15 D-19).
struct DeleteAllDataSection: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.healthService) private var healthService
    @Environment(\.recoveredData) private var recoveredData
    @Environment(\.restartOnboarding) private var restartOnboarding

    @State private var showConfirm = false
    @State private var isDeleting = false
    @State private var showsFailure = false
    @State private var showsRemainder = false
    /// Kept while its alert closes, so the texts do not change on screen.
    @State private var remainder: DeleteAllRemainder?

    var body: some View {
        Section {
            Button(role: .destructive) {
                showConfirm = true
            } label: {
                DestructiveLabel(title: String(localized: "settings.data.deleteAll"))
            }
            .disabled(isDeleting)
            .alert(
                String(localized: "settings.data.deleteAll.title"),
                isPresented: $showConfirm
            ) {
                Button(String(localized: "action.deleteAll"), role: .destructive) { confirmDelete() }
                Button(String(localized: "action.cancel"), role: .cancel) { }
            } message: {
                Text(String(localized: "settings.data.deleteAll.message"))
            }
            .alert(
                String(localized: "settings.data.deleteAll.error.title"),
                isPresented: $showsFailure
            ) {
                Button(String(localized: "action.ok"), role: .cancel) { }
            } message: {
                Text(String(localized: "settings.data.deleteAll.error.message"))
            }
            .alert(remainder?.title ?? "", isPresented: $showsRemainder, presenting: remainder) { _ in
                Button(String(localized: "action.ok"), role: .cancel) { startAgain() }
            } message: { remainder in
                Text(remainder.message)
            }
        } footer: {
            AppVersionFooter()
                .padding(.top, 16)
        }
    }

    private func confirmDelete() {
        guard !isDeleting else { return }
        isDeleting = true
        Task {
            // A UI test always gets temporary folders, so it never reaches those of the app.
            let outcome = await DeleteAllData.run(
                .everything,
                in: modelContext,
                healthService: healthService,
                recoveryRoot: UITestSeed.isActive ? UITestSeed.recoveryRoot : StoreBootstrap.defaultRecoveryRoot(),
                backupRoot: UITestSeed.isActive ? UITestSeed.backupRoot : PreMigrationBackup.defaultRoot(),
                tempRoot: .temporaryDirectory,
                suspendRecovery: { await recoveredData?.suspend() },
                resetOnboarding: { UserDefaults.standard.set(false, forKey: AppStorageKeys.onboardingDone) },
                didSave: { UITestSeed.deleteAllDidSave() },
                save: { context in
                    // Debug-only UI-test hook (`-dp_uitest_deleteall_failure store`); nil in production.
                    if UITestSeed.deleteAllFailure == .store { throw UITestForcedDeleteAllFailure() }
                    try context.save()
                }
            )
            isDeleting = false
            show(outcome)
        }
    }

    /// Both steps in one turn of the main actor: `resume` forgets the copies before Today appears
    /// under the onboarding, so the open screen of a copy finds nothing and closes. Onboarding is
    /// first, because `resume` takes away the cover of the app.
    private func startAgain() {
        Task {
            restartOnboarding?()
            await recoveredData?.resume(dataWasDeleted: true)
        }
    }

    /// The recovery model stays suspended, and the app covered, until `resume`: also while the alert
    /// about a remainder waits for its answer.
    private func show(_ outcome: DeleteAllData.Outcome) {
        switch outcome {
        case .storeFailed:
            showsFailure = true
            Task { await recoveredData?.resume(dataWasDeleted: false) }
        case .deleted(let healthRemains, let copiesRemain):
            remainder = DeleteAllRemainder(healthRemains: healthRemains, copiesRemain: copiesRemain)
            if remainder == nil { startAgain() } else { showsRemainder = true }
        }
    }
}

/// What a finished Delete All Data could not remove. One value and so one alert, also when it is
/// both.
private enum DeleteAllRemainder {
    case health
    case copies
    case both

    init?(healthRemains: Bool, copiesRemain: Bool) {
        switch (healthRemains, copiesRemain) {
        case (true, true): self = .both
        case (true, false): self = .health
        case (false, true): self = .copies
        case (false, false): return nil
        }
    }

    var title: String {
        switch self {
        case .health: String(localized: "settings.data.deleteAll.healthWarning.title")
        case .copies: String(localized: "settings.data.deleteAll.copiesRemain.title")
        case .both: String(localized: "settings.data.deleteAll.bothRemain.title")
        }
    }

    var message: String {
        switch self {
        case .health: String(localized: "settings.data.deleteAll.healthWarning.message")
        case .copies: String(localized: "settings.data.deleteAll.copiesRemain.message")
        case .both: String(localized: "settings.data.deleteAll.bothRemain.message")
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(UserProfile.preview)
    return Form { DeleteAllDataSection() }
        .modelContainer(container)
}
