import Foundation

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_sample_csv YES`, honored only with `-dp_uitest`. The DrinkControl
    /// import reads a synthetic file instead of opening the system file picker.
    private static let usesSampleCSVImport: Bool = {
        guard isActive else { return false }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-dp_uitest_sample_csv"),
              args.indices.contains(idx + 1)
        else { return false }
        return args[idx + 1].uppercased() == "YES"
    }()

    /// Two valid rows and one with an invalid volume. Nil when the hook is off.
    static func sampleCSVImport() -> Result<URL, Error>? {
        guard usesSampleCSVImport else { return nil }
        let csv = """
        AccountedForDate;RegisteredDate;Name;Serving;DrinkSizeInMl;AlcoholVolumePercentage;NumberOfDrinks
        2020-01-01 18:00:00;2020-01-01 18:00:00;"beer";"Bottle";330;0.05;1
        2020-01-02 19:00:00;2020-01-02 19:00:00;"wine";"Glass";150;0.12;1
        2020-01-03 20:00:00;2020-01-03 20:00:00;"beer";"Bottle";invalid;0.05;1
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("dp-uitest-sample.csv")
        return Result {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        }
    }
}
#else
extension UITestSeed {
    static func sampleCSVImport() -> Result<URL, Error>? { nil }
}
#endif
