import SwiftUI
import SwiftData

/// Text-only destructive button in its own section (FINDINGS trade-off 6); the version
/// footer closes the screen (D0043-5). The delete logic lives in `DeleteAllData`.
///
/// The user chooses the scope in an alert. The HIG prefers an action sheet for such a choice, but on the
/// iPhone the system shows that one as a popover without a Cancel button, and nothing can be restored
/// after this delete (owner's decision, ADR-0020). After one alert when something remains, `everything` leads
/// to onboarding (15 D-19). `drinks` leaves the user here and confirms a complete delete.
struct DeleteAllDataSection: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.healthService) private var healthService
    @Environment(\.recoveredData) private var recoveredData
    @Environment(\.restartOnboarding) private var restartOnboarding

    @State private var showConfirm = false
    @State private var isDeleting = false
    @State private var showsFailure = false
    @State private var showsRemainder = false
    @State private var showsSuccess = false
    /// What the last delete removed. The alert about a remainder needs it for its OK button.
    @State private var scope = DeleteAllData.Scope.drinks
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
                Button(String(localized: "settings.data.deleteAll.drinks"), role: .destructive) {
                    confirmDelete(.drinks)
                }
                .accessibilityIdentifier("deleteAll.drinks")
                Button(String(localized: "settings.data.deleteAll.everything"), role: .destructive) {
                    confirmDelete(.everything)
                }
                .accessibilityIdentifier("deleteAll.everything")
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
            .alert(
                String(localized: "settings.data.deleteAll.success.title"),
                isPresented: $showsSuccess
            ) {
                Button(String(localized: "action.ok"), role: .cancel) { }
            } message: {
                Text(String(localized: "settings.data.deleteAll.success.message"))
            }
            .alert(remainder?.title ?? "", isPresented: $showsRemainder, presenting: remainder) { _ in
                Button(String(localized: "action.ok"), role: .cancel) { finish() }
            } message: { remainder in
                Text(remainder.message)
            }
        } footer: {
            AppVersionFooter()
                .padding(.top, 16)
        }
    }

    private func confirmDelete(_ scope: DeleteAllData.Scope) {
        guard !isDeleting else { return }
        isDeleting = true
        self.scope = scope
        Task {
            // A UI test always gets temporary folders and at most an old store of its own, so it never reaches those of the app.
            let outcome = await DeleteAllData.run(
                scope,
                in: modelContext,
                healthService: healthService,
                recoveryRoot: UITestSeed.isActive ? UITestSeed.recoveryRoot : StoreBootstrap.defaultRecoveryRoot(),
                backupRoot: UITestSeed.isActive ? UITestSeed.backupRoot : PreMigrationBackup.defaultRoot(),
                tempRoot: .temporaryDirectory,
                removeOldStore: {
                    let container = modelContext.container
                    if let storeMove = UITestSeed.storeMove {
                        return OldStoreRemoval.production(container: container, location: storeMove.location).run()
                    }
                    return UITestSeed.isActive || OldStoreRemoval.production(container: container).run()
                },
                suspendRecovery: { await recoveredData?.suspend() },
                resetOnboarding: { UserDefaults.standard.set(false, forKey: AppStorageKeys.onboardingDone) },
                didSave: { UITestSeed.deleteAllDidSave() },
                reloadWidgets: { StoreWidgetReloadService.shared.reload() },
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

    /// `resume` forgets the copies and takes away the cover of the app. With the profile gone,
    /// onboarding comes first and in the same turn of the main actor: the app is never uncovered in
    /// between, and the open screen of a copy finds nothing and closes before Today appears.
    private func finish() {
        Task {
            if scope == .everything { restartOnboarding?() }
            await recoveredData?.resume(dataWasDeleted: true)
            // Setup says enough after `everything`, and the alert about a remainder has said it already.
            if scope == .drinks, remainder == nil { showsSuccess = true }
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
            if remainder == nil { finish() } else { showsRemainder = true }
        }
    }
}

/// What a finished delete could not remove. One value and so one alert, also when it is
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
