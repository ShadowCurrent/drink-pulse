import SwiftData
import SwiftUI

// Debug only and verbatim, like `DeveloperSection`.
#if DEBUG
/// Where the store is and how far its move into the App Group is (ADR 0025).
struct StoreStatusSection: View {
    @Environment(\.modelContext) private var modelContext
    @State private var status: StoreStatus?
    @State private var widgetCount = "not read"
    @State private var counting: Task<Void, Never>?
    @State private var lockedCheck = "not run"
    @State private var isChecking = false

    var body: some View {
        Section {
            ForEach(status?.rows ?? []) { row in
                LabeledContent {
                    Text(verbatim: row.value)
                } label: {
                    Text(verbatim: row.title)
                }
            }
            LabeledContent {
                Text(verbatim: widgetCount)
            } label: {
                Text(verbatim: "Widget count, last 90 days")
            }
            .accessibilityIdentifier("dp_dev_widget_count")
            LabeledContent {
                Text(verbatim: lockedCheck)
            } label: {
                Text(verbatim: "Locked check")
            }
            .accessibilityIdentifier("dp_dev_locked_check")
            Button {
                checkLocked()
            } label: {
                Label {
                    Text(verbatim: "Check on Locked iPhone")
                } icon: {
                    Image(systemName: "lock")
                }
            }
            .disabled(isChecking || location == nil)
            .accessibilityIdentifier("dp_dev_check_locked")
            Button {
                refresh()
            } label: {
                Label {
                    Text(verbatim: "Refresh Store Status")
                } icon: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .accessibilityIdentifier("dp_dev_refresh_store_status")
            .onAppear(perform: refresh)
        } header: {
            Text(verbatim: "Store")
        } footer: {
            Text(verbatim: "Debug builds only. Read when this part appears and with Refresh. The check waits 20 seconds: tap it, then lock the iPhone. On a locked iPhone it saves one drink template and deletes it again.")
        }
    }

    /// A UI test has its store in memory or in folders of its own, so the real places say nothing about it.
    private var location: StoreLocation? { UITestSeed.isActive ? UITestSeed.storeMove?.location : .production() }

    private func checkLocked() {
        guard let location else { return }
        isChecking = true
        lockedCheck = "waiting"
        Task {
            lockedCheck = await StoreLockedCheck(location: location, context: modelContext).run()
            isChecking = false
            refresh()
        }
    }

    private func refresh() {
        status = StoreStatus(
            location: location,
            liveStoreURL: modelContext.container.onlyStoreURL,
            lastLockWait: ExclusiveStoreAccess.lastWait,
            wrongClasses: RollbackGate.shared.wrongClasses
        )
        counting?.cancel()
        counting = Task {
            let outcome = await DrinksByDayLoader.load(.standard, from: location, now: .now, calendar: .current)
            // A later refresh has begun, and its count is newer also when it ends first.
            guard !Task.isCancelled else { return }
            widgetCount = StoreStatus.widgetCount(outcome)
        }
    }
}

#Preview {
    Form { StoreStatusSection() }
        .modelContainer(for: UserProfile.self, inMemory: true)
}
#endif
