import Testing
import Foundation
@testable import drinkpulse

struct StartupErrorTests {

    static func error(_ diagnosis: StoreDiagnosis) -> StartupError {
        StartupError(diagnosis: diagnosis, diagnostics: .empty, storeURL: nil)
    }

    // MARK: - init(underlying:)

    @Test func initUnderlying_startupError_passesThroughUnchanged() {
        let original = StartupError(
            diagnosis: .corrupt(.badHeader),
            diagnostics: StartupDiagnostics(openError: .loadIssueModelContainer),
            storeURL: URL(fileURLWithPath: "/tmp/x.store")
        )
        #expect(StartupError(underlying: original) == original)
    }

    @Test func initUnderlying_plainError_mapsToUnknown_andKeepsOpenErrorCategory() {
        let mapped = StartupError(underlying: NSError(domain: "any.domain", code: 1))
        #expect(mapped.variant == .unknown)
        #expect(mapped.diagnostics.openError == .other)
        #expect(mapped.storeURL == nil)
    }

    @Test func initDiagnosis_setsVariantAndRecordsDiagnosis() {
        let made = Self.error(.cannotOpenWithThisVersion(.backwardMigration))
        #expect(made.variant == .cannotOpenWithThisVersion)
        #expect(made.diagnostics.diagnosis == .cannotOpenWithThisVersion(.backwardMigration))
    }

    // MARK: - diagnosticSummary

    @Test(arguments: [
        (StoreDiagnosis.locked, "startup-error-category: device-locked"),
        (.lowSpace(neededMB: 120), "startup-error-category: low-space"),
        (.cannotOpenWithThisVersion(.unknownDataStoreSchema), "startup-error-category: cannot-open-with-this-version"),
        (.corrupt(.malformed), "startup-error-category: corrupt-file"),
        (.storeBusy, "startup-error-category: store-busy"),
        (.unknown, "startup-error-category: unknown"),
    ])
    func diagnosticSummary_namesVariantOnly(diagnosis: StoreDiagnosis, expected: String) {
        #expect(Self.error(diagnosis).diagnosticSummary == expected)
    }

    // MARK: - D-06 retry policy

    @Test(arguments: [
        (StoreDiagnosis.locked, AutoRetryTrigger.protectedDataAvailable),
        (.lowSpace(neededMB: 50), .returnToForeground),
        (.storeBusy, .returnToForeground),
        (.cannotOpenWithThisVersion(.migrationFailed), .newBuild),
        (.cannotOpenWithThisVersion(.unknownDataStoreSchema), .none),
        (.corrupt(.truncated), .none),
        (.unknown, .none),
    ])
    func autoRetryTrigger_followsD06Table(diagnosis: StoreDiagnosis, expected: AutoRetryTrigger) {
        #expect(Self.error(diagnosis).autoRetryTrigger == expected)
    }

    @Test func allowsManualRetry_isFalse_onlyForMigrationFailed() {
        #expect(!Self.error(.cannotOpenWithThisVersion(.migrationFailed)).allowsManualRetry)
        let others: [StoreDiagnosis] = [
            .locked, .lowSpace(neededMB: 10), .corrupt(.emptyFile), .storeBusy, .unknown,
            .cannotOpenWithThisVersion(.unknownDataStoreSchema),
            .cannotOpenWithThisVersion(.backwardMigration),
            .cannotOpenWithThisVersion(.metadataUnreadable),
        ]
        for diagnosis in others {
            #expect(Self.error(diagnosis).allowsManualRetry)
        }
    }

    @Test func plainUnknownError_allowsManualRetry_withoutAutoTrigger() {
        let mapped = StartupError(underlying: NSError(domain: "any.domain", code: 2))
        #expect(mapped.allowsManualRetry)
        #expect(mapped.autoRetryTrigger == .none)
    }
}
