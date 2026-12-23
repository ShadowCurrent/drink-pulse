import Foundation
import SwiftData
import SwiftUI
import OSLog

/// The recovered copies and what happens to them, for every screen that shows them (REC-07 to
/// REC-10). It lives above the screens, so an operation goes on when its screen is left.
@MainActor @Observable
final class RecoveredDataModel {
    static let logger = Logger(subsystem: "com.drinkpulse.app", category: "RecoveredData")

    /// Newest first. Includes copies whose content is not known yet and empty ones.
    private(set) var copies: [RecoveredCopyState] = []

    @ObservationIgnored let catalog: RecoveredCopyCatalog?
    @ObservationIgnored let now: () -> Date
    @ObservationIgnored let announce: (AttributedString) -> Void
    /// The copies whose screen is visible now.
    var visibleScreens: Set<String> = []
    @ObservationIgnored private let loader: RecoveredCopyLoader?
    @ObservationIgnored let scratchRoot: URL
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var isReading = false
    /// True while Delete All Data runs, until the user has read what remains. The shell covers the app then.
    private(set) var isSuspended = false
    @ObservationIgnored private var runningWork = 0
    @ObservationIgnored private var idleWaiters: [CheckedContinuation<Void, Never>] = []

    /// Without a catalog there are no copies.
    init(
        catalog: RecoveredCopyCatalog?, loader: RecoveredCopyLoader?, scratchRoot: URL = .temporaryDirectory,
        now: @escaping () -> Date = { .now },
        announce: @escaping (AttributedString) -> Void = { AccessibilityNotification.Announcement($0).post() }
    ) {
        self.catalog = catalog
        self.loader = loader
        self.scratchRoot = scratchRoot
        self.now = now
        self.announce = announce
    }

    /// Copies the user has not restored, exported or dismissed yet.
    var unhandled: [RecoveredCopyState] { copies.filter { $0.isListed && $0.entry.handledAt == nil } }

    var handled: [RecoveredCopyState] { copies.filter { $0.isListed && $0.entry.handledAt != nil } }

    func state(_ id: String) -> RecoveredCopyState? { copies.first { $0.id == id } }

    func update(_ id: String, _ change: (inout RecoveredCopyState) -> Void) {
        guard let index = copies.firstIndex(where: { $0.id == id }) else { return }
        change(&copies[index])
    }

    func forget(_ id: String) { copies.removeAll { $0.id == id } }

    // MARK: - Delete All Data

    /// Every operation counts from its start to its end, also while it waits. So a delete can wait
    /// for a restore that was tapped and has not written yet.
    func beginWork() { runningWork += 1 }

    func endWork() {
        runningWork -= 1
        guard runningWork == 0 else { return }
        let waiters = idleWaiters
        idleWaiters = []
        waiters.forEach { $0.resume() }
    }

    /// Starts nothing any more and returns when nothing runs. The read of one copy, a restore and
    /// the current drink of a Health write end first; everything after them waits or is refused.
    func suspend() async {
        isSuspended = true
        guard runningWork > 0 else { return }
        await withCheckedContinuation { idleWaiters.append($0) }
    }

    /// Goes on after `suspend()`. When the data was deleted, nothing known about the copies is true
    /// any more: a copy that could not be removed is read again and offered as a new one.
    func resume(dataWasDeleted: Bool) async {
        isSuspended = false
        if dataWasDeleted { copies = [] }
        if hasStarted { await reload() } else { await start() }
    }

    // MARK: - Reading

    /// Lists and reads the copies, once per process. The sweep must come before the first read,
    /// because it removes every scratch folder.
    func start() async {
        guard !hasStarted, !isSuspended, catalog != nil else { return }
        hasStarted = true
        beginWork()
        defer { endWork() }
        let scratchRoot = scratchRoot
        // What cannot be removed now is logged, and the next launch tries again.
        _ = await Task.detached(priority: .utility) { RecoveredScratch.sweep(tempRoot: scratchRoot) }.value
        await reload()
    }

    /// Lists again: a missing copy goes away, and a new one is read.
    func reload() async {
        guard let catalog else { return }
        copies = catalog.entries().map { entry in
            guard var known = state(entry.id) else { return RecoveredCopyState(entry: entry) }
            known.entry = entry
            return known
        }
        await readPendingCopies()
    }

    /// Reads a copy that could not be read, also when its last read did not finish.
    func retry(_ id: String) async {
        guard begin(.reading, for: id) else { return }
        update(id) { $0.pendingRead = .retry }
        await readPendingCopies()
    }

    /// One read at a time, as `RecoveredCopyLoader` requires. A call during a read returns at once;
    /// the running loop finds the new work.
    func readPendingCopies() async {
        guard !isReading, !isSuspended, let loader else { return }
        isReading = true
        beginWork()
        defer {
            isReading = false
            endWork()
        }
        while !isSuspended, let next = copies.first(where: { $0.pendingRead != nil }) {
            let id = next.id
            let retrying = next.pendingRead == .retry
            update(id) { $0.activity = .reading }
            let content = await Task.detached(priority: .utility) { loader.load(id, retrying: retrying) }.value
            update(id) {
                $0.content = content
                $0.pendingRead = nil
                $0.activity = nil
            }
        }
    }
}

#if DEBUG
extension RecoveredDataModel {
    /// A model with known copies and without a folder, for previews.
    convenience init(previewCopies: [RecoveredCopyState]) {
        self.init(catalog: nil, loader: nil)
        copies = previewCopies
    }
}
#endif
