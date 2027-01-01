import Foundation
import SwiftData
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The store-open pipeline (plan 14-04; REC-03, REC-04, REC-05, REC-06, REC-16). Order:
/// protected-data check, state load, journal resume, block checks, pending check, preflight,
/// backup, journal write, open. The journal is on disk before the open runs, and a successful
/// open writes the schema marker and clears the journal in one save. Throws only `StartupError`.
struct StoreOpenCoordinator {
    let env: StoreOpenEnvironment

    func open() throws(StartupError) -> ModelContainer {
        guard env.isProtectedDataAvailable() else {
            // Nothing is read or written while protected data is unavailable (Pitfall 6).
            log.error("Store open deferred — protected data unavailable")
            var diagnostics = StartupDiagnostics.empty
            diagnostics.probe = StartupDiagnostics.ProbeSummary(
                report: .notProbed(protectedDataBefore: false, protectedDataAfter: false)
            )
            throw failure(.locked, diagnostics, state: nil)
        }
        let load = StoreStateFile.load(at: env.stateURL)
        guard !losesTrackOfCopies(load) else {
            log.error("Store open blocked — state unreadable, store absent, copies on disk")
            throw failure(.unknown, state: nil)
        }
        var state = if case .loaded(let loaded) = load { loaded } else { StoreState() }

        if let journal = state.journal, case .rollingBack = journal.phase {
            guard journal.processWasKilled == true else { throw resumeRollback(journal: journal, state: state) }
            state = try restoreAfterKill(journal, state: state)
        }
        let usesRetry = try checkBlocks(state)
        if let journal = state.journal, wasKilledDuringMigration(journal) {
            state = try restoreAfterKill(journal, state: state)
        }
        guard env.ops.exists(env.storeURL) || (state.journal == nil && state.failure == nil) else {
            // Both are written only for an existing store, so an open would create an empty one in its place.
            log.fault("Store open blocked — the state names a store, and there is none")
            throw failure(.unknown, StartupDiagnostics(blockedStep: .stateWithoutStore), state: state)
        }
        // The open goes on with the migration that a leftover journal names.
        if state.journal != nil { try requireExclusiveAccess(state: state) }
        var retryRecorded = false
        if state.journal == nil {
            retryRecorded = try prepareMigration(load: load, state: &state, recordingRetry: usesRetry)
        }
        if usesRetry, !retryRecorded {
            var next = state
            recordRetry(&next)
            try saveOrStop(next)
            state = next
        }
        let container: ModelContainer
        env.rollbackGate.didAttemptOpen = true
        do {
            container = try env.open()
        } catch {
            throw openFailed(error, state: state)
        }
        finishSuccess(state: state)
        return container
    }

    // MARK: - Success

    /// Writes the marker, clears the journal and any failure marker in one save, then prunes
    /// evidence from other builds (D-16). A failed save is logged only: the container is open,
    /// and the leftover journal is handled by the next launch.
    private func finishSuccess(state: StoreState) {
        var next = state
        next.schemaMarker = SchemaMarker(appSchema: env.currentAppSchema, fileDigest: env.readDigest(env.storeURL))
        next.journal = nil
        next.failure = nil
        if next != state {
            do {
                try save(next)
            } catch {
                log.error("Store state save after open failed")
            }
        }
        RecoveryRetention.prune(root: env.recoveryRoot, now: env.now(), currentBuild: env.build, ops: env.ops)
    }

    // MARK: - Failure

    /// Without a journal an open failure is classified from read-only probes (14-01 rules) and
    /// no file is touched; with one, `journalFailure` decides from the files.
    func openFailed(_ error: any Error, state: StoreState) -> StartupError {
        if let journal = state.journal {
            return journalFailure(error, journal: journal, state: state)
        }
        return classify(error, state: state)
    }

    /// 14-01 classification: protected data read before and after the probes.
    func classify(_ error: any Error, state: StoreState?) -> StartupError {
        classify(kind: OpenErrorKind(error), state: state)
    }

    func classify(kind: OpenErrorKind, state: StoreState?) -> StartupError {
        let before = env.isProtectedDataAvailable()
        var report = before ? env.probe(env.storeURL) : nil
        let after = env.isProtectedDataAvailable()
        if report != nil {
            report?.protectedDataBefore = before
            report?.protectedDataAfter = after
        } else {
            report = .notProbed(protectedDataBefore: before, protectedDataAfter: after)
        }
        let diagnosis = StoreDiagnosis.classify(openError: kind, report: report)
        var diagnostics = StartupDiagnostics(openError: kind)
        if let report {
            diagnostics.probe = StartupDiagnostics.ProbeSummary(report: report)
            diagnostics.schemaComparison = StartupDiagnostics.SchemaComparison(metadata: report.metadata, openError: kind)
        }
        // Constant case names only: no path, no size, no error description (C11, REC-15).
        log.error("Store open failed — open error: \(kind.caseName, privacy: .public), diagnosis: \(diagnosis.caseName, privacy: .public)")
        return failure(diagnosis, diagnostics, state: state)
    }

    /// A `StartupError` with the marker summary and the free-space bucket filled in.
    func failure(_ diagnosis: StoreDiagnosis, _ diagnostics: StartupDiagnostics = .empty, state: StoreState?) -> StartupError {
        var filled = diagnostics
        if let marker = state?.failure {
            filled.marker = StartupDiagnostics.MarkerSummary(failure: marker, currentBuild: env.build)
        }
        if filled.freeSpace == nil, let available = availableBytes() {
            filled.freeSpace = StartupDiagnostics.FreeSpaceBucket(availableBytes: available)
        }
        return StartupError(diagnosis: diagnosis, diagnostics: filled, storeURL: env.storeURL)
    }

    // MARK: - State file

    func save(_ state: StoreState) throws(StoreStateFile.SaveError) {
        let live = env.ops.exists(env.storeURL) ? env.storeURL : nil
        try StoreStateFile.save(state, at: env.stateURL, protectionFrom: live, write: env.writeState)
    }

    /// Saves, or stops the pipeline before any file action (Pitfall 6): `locked` when protected
    /// data is now unavailable, otherwise `unknown`.
    func saveOrStop(_ state: StoreState) throws(StartupError) {
        do {
            try save(state)
        } catch {
            let locked = !env.isProtectedDataAvailable()
            log.error("Store state save failed — locked: \(locked, privacy: .public)")
            throw failure(locked ? .locked : .unknown, state: state)
        }
    }

    func availableBytes() -> Int64? {
        env.capacity.availableForImportantUsage(at: env.storeURL.deletingLastPathComponent())
    }
}
