import Foundation

#if DEBUG
/// What the Developer part of Settings shows about the store and its move into the App Group (ADR 0025).
/// It reads files and counts records, so make one only when someone looks. It changes no record;
/// counting can touch the `-shm`, which holds no data.
struct StoreStatus: Equatable {
    struct Row: Equatable, Identifiable {
        let title: String
        let value: String
        var id: String { title }
    }

    let rows: [Row]

    /// `location` is nil without an App Group, `liveStoreURL` when nobody knows which store is open.
    /// `wrongClasses` is nil when no open of this process looked at the classes.
    init(
        location: StoreLocation?, liveStoreURL: URL?, lastLockWait: Duration?,
        wrongClasses: [FileProtection.WrongClass]? = nil
    ) {
        guard let location else {
            rows = [Row(title: "Place", value: "no App Group")]
            return
        }
        let loaded = StoreMoveReceipt.load(at: location.receiptURL)
        let receipt: StoreMoveReceipt? = if case .loaded(let receipt) = loaded { receipt } else { nil }
        let hasOldStore = !StoreFileSet(storeURL: location.oldStoreURL).presentFiles(using: .live).isEmpty
            || StoreFileOps.live.exists(StoreStateFile.url(forStore: location.oldStoreURL))
        let liveFiles = StoreFileSet(storeURL: liveStoreURL ?? location.storeURL)

        rows = [
            Row(title: "Place", value: Self.place(liveStoreURL, location)),
            Row(title: "Origin", value: Self.origin(loaded)),
            Row(title: "Confirmed", value: receipt?.confirmedAt == nil ? "no" : "yes"),
            Row(title: "Comparison", value: receipt?.comparison?.rawValue ?? "none"),
            Row(title: "Launches since", value: "\(receipt?.launchesSinceConfirmed ?? 0)"),
            Row(title: "Old store", value: hasOldStore ? "still there" : "gone"),
            Row(title: "Marker schema", value: StoreReadyMarker.read(at: location.markerURL)?.schema ?? "none"),
        ] + StoreFileSet.suffixes.map { suffix in
            Row(title: "Class of default.store\(suffix)", value: Self.protection(of: liveFiles.url(suffix: suffix)))
        } + [
            Row(title: "Wrong class at launch", value: Self.list(wrongClasses)),
            Row(title: "Records, old store", value: Self.records(at: location.oldStoreURL)),
            Row(title: "Records, new store", value: Self.records(at: location.storeURL)),
            Row(title: "Last lock wait", value: lastLockWait.map { "\(Int($0 / .milliseconds(1))) ms" } ?? "none"),
        ]
    }

    /// What the Drinks by Day widget gets from its reader.
    static func widgetCount(_ outcome: DrinksByDayReader.Outcome) -> String {
        switch outcome {
        case .result(let result): "\(result.drinks) drinks, \(result.days) days"
        case .openApp(let reason): "open the app (\(reason.rawValue))"
        }
    }

    private static func place(_ live: URL?, _ location: StoreLocation) -> String {
        switch live?.standardizedFileURL.path {
        case location.storeURL.standardizedFileURL.path: "App Group"
        case location.oldStoreURL.standardizedFileURL.path: "App container"
        default: "unknown"
        }
    }

    private static func origin(_ receipt: StoreMoveReceipt.LoadResult) -> String {
        switch receipt {
        case .missing: "no receipt"
        case .loaded(let receipt): receipt.origin.rawValue
        case .unreadable: "receipt unreadable"
        }
    }

    static func protection(
        of file: URL, readClass: (URL) -> FileProtectionType? = FileProtection.currentClass
    ) -> String {
        guard FileManager.default.fileExists(atPath: file.path) else { return "no file" }
        // The Simulator reports none.
        return readClass(file).map(name) ?? "not reported"
    }

    private static func list(_ wrong: [FileProtection.WrongClass]?) -> String {
        guard let wrong else { return "not checked" }
        return wrong.isEmpty ? "none" : wrong.map { "\($0.file): \(name(of: $0.type))" }.joined(separator: ", ")
    }

    private static func name(of type: FileProtectionType) -> String {
        type.rawValue.replacingOccurrences(of: "NSFileProtection", with: "")
    }

    private static func records(at store: URL) -> String {
        guard FileManager.default.fileExists(atPath: store.path) else { return "none" }
        guard let counts = StoreRecordCounts.read(at: store) else { return "unreadable" }
        return "\(counts.drinks) drinks, \(counts.templates) templates, \(counts.profiles) profiles"
    }
}
#endif
