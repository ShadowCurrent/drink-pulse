import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// One made-up drink as it is stored.
struct StoredDrink {
    var date: Date
    var zone: String? = "Europe/Warsaw"
    var category = DrinkCategory.beer
    var volumeMl = 500.0
    var abv = 0.05
    var quantity = 1

    /// Texts are set, so that a read which takes them along has something to take.
    var event: ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: date, volumeMl: volumeMl, abv: abv, quantity: quantity, category: category, icon: "🍺",
            customName: "Made up", notes: "Made up", timeZoneIdentifier: zone
        )
    }
}

/// An App Group in a temporary folder as the app leaves it: a closed store, the lock file and the marker.
struct WidgetStoreFixture {
    /// Friday, 18 December 2026, 20:00.
    static let calendar = DrinkStatisticsFixture.calendar
    static let now = DrinkStatisticsFixture.now

    let root: URL
    let location: StoreLocation

    var reader: DrinksByDayReader { DrinksByDayReader(location: location) }

    static func with(_ drinks: [StoredDrink], _ body: (WidgetStoreFixture) throws -> Void) throws {
        let fixture = try make(drinks)
        // Best effort: a folder left behind in tmp does not affect another test.
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        try body(fixture)
    }

    /// What the widget would get, through the loader.
    static func loaded(_ drinks: [StoredDrink], _ choice: DrinksByDayChoice) async throws -> DrinksByDayReader.Outcome {
        let fixture = try make(drinks)
        // Best effort, as above.
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        return await DrinksByDayLoader.load(choice, from: fixture.location, now: now, calendar: calendar)
    }

    private static func make(_ drinks: [StoredDrink]) throws -> WidgetStoreFixture {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "widget-store-\(UUID().uuidString)", directoryHint: .isDirectory)
        let fixture = WidgetStoreFixture(
            root: root, location: StoreLocation(groupRoot: root, appSupport: root.appending(path: "App"))
        )
        try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
        try autoreleasepool {
            let context = ModelContext(try fixture.openAsApp())
            for drink in drinks { context.insert(drink.event) }
            try context.save()
        }
        try fixture.finishAsApp()
        return fixture
    }

    /// A container that can write, as the app has one.
    func openAsApp() throws -> ModelContainer {
        let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
        return try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, url: location.storeURL)]
        )
    }

    func finishAsApp(schema: String = StoreSchemaName.current) throws {
        #expect(StoreHandles.waitUntilClosed(under: root))
        try StoreLock.tryAcquire(.exclusive, at: location.lockURL, creating: true).release()
        try StoreReadyMarker(schema: schema).write(to: location.markerURL)
    }

    func file(_ suffix: String) -> URL { location.storeFolder.appending(path: "default.store\(suffix)") }

    /// Every file and folder of the group with its bytes.
    struct Snapshot {
        fileprivate var contents: [String: Data] = [:]
    }

    func snapshot() throws -> Snapshot {
        var result = Snapshot()
        for path in try FileManager.default.subpathsOfDirectory(atPath: root.path) {
            result.contents[path] = path == "Store" ? Data() : try Data(contentsOf: root.appending(path: path))
        }
        return result
    }

    /// The names of files that are new, gone or changed. After an open, the bytes of the `-shm` do not count:
    /// it is shared memory, which SQLite also writes to for a read.
    func changes(since old: Snapshot, afterOpen: Bool = false) throws -> [String] {
        let new = try snapshot()
        return Set(old.contents.keys).union(new.contents.keys).sorted().filter { path in
            guard let before = old.contents[path], let after = new.contents[path] else { return true }
            return before != after && !(afterOpen && path.hasSuffix("-shm"))
        }
    }

    func read(
        _ choice: DrinksByDayChoice = .everything, using reader: DrinksByDayReader? = nil,
        isCancelled: () -> Bool = { false }
    ) -> DrinksByDayReader.Outcome {
        (reader ?? self.reader).read(choice, now: Self.now, calendar: Self.calendar, isCancelled: isCancelled)
    }
}

extension DrinksByDayChoice {
    /// All types on every day of the last 90 days.
    static let everything = DrinksByDayChoice.standard
}

extension DrinksByDayReader.Outcome {
    static func count(_ drinks: Int, on days: Int) -> Self { .result(DrinksByDayResult(drinks: drinks, days: days)) }
}
