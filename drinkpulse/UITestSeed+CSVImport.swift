import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_sample_csv YES`, honored only with `-dp_uitest`. The DrinkControl
    /// import reads a synthetic file instead of opening the system file picker.
    private static let usesSampleCSVImport = isOn("-dp_uitest_sample_csv")

    /// Test hook: `-dp_uitest_sample_json YES`, honored only with `-dp_uitest`. The same for the
    /// import of a backup file.
    private static let usesSampleBackupImport = isOn("-dp_uitest_sample_json")

    private static func isOn(_ flag: String) -> Bool {
        guard isActive else { return false }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: flag), args.indices.contains(idx + 1) else { return false }
        return args[idx + 1].uppercased() == "YES"
    }

    /// Two valid rows, the second with more portions than the Amount wheel offers, and one from now
    /// with an infinite volume, which would crash Today if stored. Nil when the hook is off.
    static func sampleCSVImport() -> Result<URL, Error>? {
        guard usesSampleCSVImport else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let now = formatter.string(from: .now)
        let csv = """
        AccountedForDate;RegisteredDate;Name;Serving;DrinkSizeInMl;AlcoholVolumePercentage;NumberOfDrinks
        2020-01-01 18:00:00;2020-01-01 18:00:00;"beer";"Bottle";330;0.05;1
        2020-01-02 19:00:00;2020-01-02 19:00:00;"wine";"Glass";150;0.12;25
        \(now);\(now);"beer";"Bottle";inf;0.05;1
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("dp-uitest-sample.csv")
        return Result {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        }
    }

    /// One drink and one template. Nil when the hook is off.
    static func sampleBackupImport() -> Result<URL, Error>? {
        guard usesSampleBackupImport else { return nil }
        let json = """
        {
          "version" : 2, "exportedAt" : "2020-01-02T12:00:00Z",
          "events" : [ {
            "uuid" : "00000000-0000-4000-8000-000000000001", "timestamp" : "2020-01-01T18:00:00Z",
            "creationDate" : "2020-01-01T18:00:00Z", "modifiedDate" : "2020-01-01T18:00:00Z",
            "timeZone" : "Europe/Berlin", "category" : "beer", "icon" : "🍺", "volumeMl" : 330, "abv" : 0.05,
            "quantity" : 1
          } ],
          "templates" : [ {
            "uuid" : "00000000-0000-4000-9000-000000000001", "modifiedDate" : "2020-01-01T18:00:00Z",
            "name" : "Sample", "category" : "beer", "icon" : "🍺", "defaultVolumeMl" : 500, "abv" : 0.05,
            "isArchived" : false
          } ]
        }
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("dp-uitest-sample.json")
        return Result {
            try json.write(to: url, atomically: true, encoding: .utf8)
            return url
        }
    }
}
#else
extension UITestSeed {
    static func sampleCSVImport() -> Result<URL, Error>? { nil }
    static func sampleBackupImport() -> Result<URL, Error>? { nil }
}
#endif
