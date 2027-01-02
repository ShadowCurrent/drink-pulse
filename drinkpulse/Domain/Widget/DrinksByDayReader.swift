import Foundation
import OSLog
import SwiftData

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "widget")

/// Counts the drinks of the Drinks by Day widget in the store of the app (ADR 0025, decisions 9, 11 and 12).
/// It never writes, migrates or creates a file. Any doubt ends as `.openApp`, never as a number.
nonisolated struct DrinksByDayReader {
    nonisolated enum Outcome: Equatable, Sendable {
        case result(DrinksByDayResult)
        case openApp(Reason)
    }

    /// Why there is no number. The case name is the only detail that is logged.
    nonisolated enum Reason: String, Error {
        /// No marker: the app has not opened the store yet, or is changing its files.
        case notReady
        case otherSchema
        case lockBusy, lockFailed
        case filesMissing
        case cancelled
        case tooSlow
        /// The app saved during the read, twice in a row.
        case storeChanged
        case readFailed
    }

    let location: StoreLocation
    var batchSize = 500
    var lockTimeout = Duration.seconds(1)
    /// Includes the wait for the lock.
    var timeLimit = Duration.seconds(10)

    /// Blocks its thread: never call it on the main thread. `isCancelled` is asked before each step and has to
    /// stay true once it is.
    @available(*, noasync)
    func read(
        _ choice: DrinksByDayChoice, now: Date, calendar: Calendar, isCancelled: () -> Bool
    ) -> Outcome {
        let start = ContinuousClock.now
        var batches = 0
        let outcome: Outcome
        do throws(Reason) {
            outcome = .result(try readUnderLock { () throws(Reason) in
                try count(choice, now: now, calendar: calendar, batches: &batches) { () throws(Reason) in
                    guard !isCancelled() else { throw .cancelled }
                    guard ContinuousClock.now - start < timeLimit else { throw .tooSlow }
                }
            } isCancelled: { isCancelled() })
        } catch {
            outcome = .openApp(error)
        }
        let reason = if case .openApp(let reason) = outcome { reason.rawValue } else { "none" }
        let duration = ContinuousClock.now - start
        log.notice("Drinks by Day read: \(batches, privacy: .public) batches in \(duration, privacy: .public), problem: \(reason, privacy: .public)")
        return outcome
    }

    // MARK: - Access

    private func readUnderLock(
        _ body: () throws(Reason) -> DrinksByDayResult, isCancelled: () -> Bool
    ) throws(Reason) -> DrinksByDayResult {
        try checkMarker()
        let lock: StoreLock
        do {
            lock = try StoreLock.acquireBlocking(
                .shared, at: location.lockURL, creating: false, timeout: lockTimeout, isCancelled: isCancelled
            )
        } catch .busy {
            throw isCancelled() ? .cancelled : .lockBusy
        } catch {
            throw .lockFailed
        }
        defer { lock.release() }
        // The app removes the marker under its lock, so the first answer may be out of date by now.
        try checkMarker()
        try checkFiles()
        return try body()
    }

    private func checkMarker() throws(Reason) {
        guard let marker = StoreReadyMarker.read(at: location.markerURL) else { throw .notReady }
        guard marker.schema == StoreSchemaName.current else { throw .otherSchema }
    }

    /// Without the `-wal` SwiftData cannot open the store, and a missing `-shm` would be created with the
    /// protection class of the widget.
    private func checkFiles() throws(Reason) {
        for suffix in ["", "-wal", "-shm"]
        where !FileManager.default.fileExists(atPath: location.storeURL.path + suffix) {
            throw .filesMissing
        }
    }

    // MARK: - Counting

    /// Offsets are only right while nothing changes, so a count during which the app saved is thrown away. One
    /// more try, because a save is rare and short.
    private func count(
        _ choice: DrinksByDayChoice, now: Date, calendar: Calendar, batches: inout Int,
        checkStop: () throws(Reason) -> Void
    ) throws(Reason) -> DrinksByDayResult {
        for _ in 1...2 {
            // Before any file of the store is open: without time left, the widget must not open it (decision 15).
            try checkStop()
            do {
                // The pool ends the container, and with it the access to the files, before the lock is released.
                let result = try autoreleasepool {
                    try StoreChangeCheck.unchanged(storeURL: location.storeURL) {
                        try countOnce(choice, now: now, calendar: calendar, batches: &batches, checkStop: checkStop)
                    }
                }
                if let result {
                    try checkStop()
                    return result
                }
            } catch let reason as Reason {
                throw reason
            } catch {
                log.error("Drinks by Day read failed: \(String(describing: type(of: error)), privacy: .public)")
                throw .readFailed
            }
        }
        throw .storeChanged
    }

    /// With a container of its own, because a container remembers rows, and a second try must not see old ones.
    private func countOnce(
        _ choice: DrinksByDayChoice, now: Date, calendar: Calendar, batches: inout Int,
        checkStop: () throws(Reason) -> Void
    ) throws -> DrinksByDayResult {
        guard let firstDay = choice.period.firstDay(now: now, calendar: calendar) else { throw Reason.readFailed }
        let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
        let container = try ModelContainer(for: schema, configurations: [
            ModelConfiguration(schema: schema, url: location.storeURL, allowsSave: false, cloudKitDatabase: .none)
        ])
        var tally = DrinksByDayTally(choice: choice, now: now, calendar: calendar)
        var offset = 0
        var isLast = false
        while !isLast {
            try checkStop()
            batches += 1
            // A context keeps every drink it fetched, so each batch has its own.
            try autoreleasepool {
                let context = ModelContext(container)
                let drinks = try context.fetch(batch(from: firstDay - Calendar.zoneMargin, offset: offset))
                for drink in drinks { tally.add(drink) }
                isLast = drinks.count < batchSize
                withExtendedLifetime(context) {}
            }
            offset += batchSize
        }
        guard let result = tally.result else { throw Reason.readFailed }
        return result
    }

    /// No upper bound: the tally leaves out days after the window, and only a wrong date lies far behind it.
    func batch(from earliest: Date, offset: Int) -> FetchDescriptor<ConsumptionEvent> {
        var descriptor = FetchDescriptor<ConsumptionEvent>(
            predicate: #Predicate { $0.consumptionDate >= earliest },
            // The second key gives drinks of the same moment one order for all batches.
            sortBy: [SortDescriptor(\.consumptionDate), SortDescriptor(\.uuid)]
        )
        descriptor.fetchOffset = offset
        descriptor.fetchLimit = batchSize
        descriptor.propertiesToFetch = [
            \.consumptionDate, \.timeZoneIdentifier, \.category, \.abv, \.volumeMl, \.quantity
        ]
        return descriptor
    }
}
