import Foundation
import OSLog

@MainActor
final class HealthService {
    private let store: HealthWriting
    private let logger = Logger(subsystem: "com.drinkpulse.app", category: "HealthService")

    private var tails: [UUID: ChainBox] = [:]
    private var isSuspended = false
    /// Changes at every pause, so a write that was asked for before it never runs after it.
    private var writePeriod = 0

    private final class ChainBox {
        var task: Task<Void, Never>?
    }

    init(store: HealthWriting) {
        self.store = store
    }

    convenience init() {
        self.init(store: HealthService.defaultStore())
    }

    static func defaultStore() -> HealthWriting {
        UITestSeed.isActive ? UITestHealthStore() : HealthKitAdapter()
    }

    // MARK: - Authorization

    func requestAuthorization() async -> Bool {
        do {
            return try await store.requestAuthorization()
        } catch {
            logger.error("Health authorization request failed: \(error.localizedDescription)")
            return false
        }
    }

    func authorizationStatus() -> HealthAuthStatus {
        store.authorizationStatus()
    }

    // MARK: - Mutations (best-effort, serialized per event uuid)

    func write(_ event: ConsumptionEvent) async {
        guard !isSuspended, !event.isRemoved else { return }
        let period = writePeriod
        await runSerial(event.uuid) { [weak self] in
            guard self?.writePeriod == period else { return }
            await self?.performWrite(event)
        }
    }

    func update(_ event: ConsumptionEvent) async {
        guard !isSuspended, !event.isRemoved else { return }
        let period = writePeriod
        await runSerial(event.uuid) { [weak self] in
            guard self?.writePeriod == period else { return }
            await self?.performUpdate(event)
        }
    }

    func remove(_ event: ConsumptionEvent) async {
        await runSerial(event.uuid) { [weak self] in
            await self?.performRemove(event)
        }
    }

    func removeSample(healthKitUUID: UUID?, eventUUID: UUID) async {
        await runSerial(eventUUID) { [weak self] in
            await self?.performRemoveSample(healthKitUUID: healthKitUUID, eventUUID: eventUUID)
        }
    }

    /// Ends early when `suspendWrites()` is called.
    func backfill(_ events: [ConsumptionEvent]) async {
        let period = writePeriod
        for event in events where writePeriod == period {
            await write(event)
        }
    }

    // MARK: - Pause (Delete All Data)

    /// From now on no sample is written, whoever asks for it. A running backfill ends, and a write
    /// that waits is dropped. The one write that already talks to Apple Health finishes; a removal
    /// of the same drink comes after it, because operations on one drink are serialized.
    func suspendWrites() {
        isSuspended = true
        writePeriod += 1
    }

    func resumeWrites() { isSuspended = false }

    // MARK: - Implementations

    private func isAuthorizedForWrite() async -> Bool {
        guard store.isHealthDataAvailable else {
            logger.notice("Health op skipped: HealthKit unavailable")
            return false
        }
        if authorizationStatus() == .authorized { return true }
        if authorizationStatus() == .notDetermined {
            _ = await requestAuthorization()
            if authorizationStatus() == .authorized { return true }
        }
        logger.notice("Health op skipped: write not authorized")
        return false
    }

    /// A 0 % drink has no sample, so it returns before anything can ask for permission.
    private func performWrite(_ event: ConsumptionEvent) async {
        guard LowAlcoholChoice(abv: event.abv) != .zero else { return }
        guard await isAuthorizedForWrite() else { return }
        do {
            if let existing = try await store.sampleUUID(forEventUUID: event.uuid) {
                event.healthKitUUID = existing
                return
            }
            event.healthKitUUID = try await store.save(
                grams: event.pureAlcoholGrams,
                date: event.consumptionDate,
                eventUUID: event.uuid
            )
        } catch {
            logger.error("Health write failed: \(error.localizedDescription)")
        }
    }

    private func performUpdate(_ event: ConsumptionEvent) async {
        guard await isAuthorizedForWrite() else { return }
        do {
            // The cached UUID can be nil or stale (interrupted write, restored backup, synced
            // event), so resolve the current sample by dp_event_uuid first, as performRemoveSample
            // does; the cache is only a fallback. Writing fresh values is only safe once the
            // old sample is confirmed gone, otherwise performWrite would re-link it unchanged.
            var target = event.healthKitUUID
            if let current = try await store.sampleUUID(forEventUUID: event.uuid) {
                target = current
            }
            if let target {
                try await store.delete(uuid: target)
            }
            event.healthKitUUID = nil
        } catch {
            logger.error("Health update delete failed: \(error.localizedDescription)")
            return
        }
        // Writes nothing for a drink changed to 0 %: its old sample is gone by now.
        await performWrite(event)
    }

    private func performRemove(_ event: ConsumptionEvent) async {
        await performRemoveSample(healthKitUUID: event.healthKitUUID, eventUUID: event.uuid)
        event.healthKitUUID = nil
    }

    private func performRemoveSample(healthKitUUID: UUID?, eventUUID: UUID) async {
        guard await isAuthorizedForWrite() else { return }
        do {
            try await deleteSample(healthKitUUID: healthKitUUID, eventUUID: eventUUID)
        } catch {
            logger.error("Health remove failed: \(error.localizedDescription)")
        }
    }

    /// Resolve-then-delete shared by the best-effort remove and the bulk removal. The captured
    /// UUID can be stale: a queued update replaces the sample before this serialized remove runs
    /// (F2, 10-DECISION-F2.md), so the current sample is resolved by dp_event_uuid first and the
    /// captured UUID is only a fallback. A lookup failure with no fallback is rethrown so a bulk
    /// caller can count it; with a fallback it is logged and the fallback is deleted.
    private func deleteSample(healthKitUUID: UUID?, eventUUID: UUID) async throws {
        var target = healthKitUUID
        do {
            if let current = try await store.sampleUUID(forEventUUID: eventUUID) {
                target = current
            }
        } catch {
            logger.error("Health remove lookup failed: \(error.localizedDescription)")
            if target == nil { throw error }
        }
        if let target {
            try await store.delete(uuid: target)
        }
    }

    // MARK: - Bulk removal (Delete All Data)

    /// Removes the app's Health samples for every event. Never requests authorization and ignores
    /// the Write to Apple Health toggle: samples written while it was on are removed even if it is
    /// off now. Health unavailable or not determined means the app cannot have written anything,
    /// so nothing is attempted and no warning is due. Never mutates the events.
    func removeAllSamples(of events: [ConsumptionEvent]) async -> HealthBulkRemoval {
        guard store.isHealthDataAvailable else { return .nothingToRemove }
        switch authorizationStatus() {
        case .notDetermined:
            return .nothingToRemove
        case .denied:
            let linked = events.filter { $0.healthKitUUID != nil }.count
            guard linked > 0 else { return .nothingToRemove }
            logger.notice("Bulk Health removal skipped: write denied, \(linked) linked events")
            return HealthBulkRemoval(attempted: 0, failed: 0, samplesMayRemain: true)
        case .authorized:
            break
        }
        var failed = 0
        for event in events {
            let eventUUID = event.uuid
            let cached = event.healthKitUUID
            var didFail = false
            await runSerial(eventUUID) { [weak self] in
                guard let self else { return }
                do {
                    try await self.deleteSample(healthKitUUID: cached, eventUUID: eventUUID)
                } catch {
                    self.logger.error("Bulk Health removal: delete failed: \(String(describing: type(of: error)))")
                    didFail = true
                }
            }
            if didFail { failed += 1 }
        }
        logger.notice("Bulk Health removal finished: \(events.count) attempted, \(failed) failed")
        return HealthBulkRemoval(attempted: events.count, failed: failed, samplesMayRemain: false)
    }

    // MARK: - Per-event serialization

    private func runSerial(_ id: UUID, _ work: @MainActor @escaping () async -> Void) async {
        let previous = tails[id]?.task
        let box = ChainBox()
        let task = Task { @MainActor in
            await previous?.value
            await work()
        }
        box.task = task
        tails[id] = box
        await task.value
        if tails[id] === box {
            tails[id] = nil
        }
    }
}
