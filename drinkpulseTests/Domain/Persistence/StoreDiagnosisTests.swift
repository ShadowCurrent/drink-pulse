import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// D-02 classifier (Phase 14, REC-01, REC-03). Fixture cases go through the production
/// `StoreBootstrap.makeContainer` with a scripted protected-data fake; synthetic cases build
/// `StoreProbeReport` values directly.
@MainActor
struct StoreDiagnosisTests {

    // MARK: - Fixtures through makeContainer

    static func open(_ storeURL: URL, protectedData: FakeProtectedData) -> StartupError? {
        let schema = MigrationFixtures.liveSchema()
        do {
            _ = try StoreBootstrap.makeTestContainer(
                schema: schema,
                configuration: ModelConfiguration(schema: schema, url: storeURL),
                protectedData: protectedData
            )
            return nil
        } catch {
            return error as? StartupError
        }
    }

    @Test(arguments: [
        (StoreFailureCategory.garbage, StartupErrorVariant.corruptFile),
        (.truncated, .corruptFile),
        (.unreadable, .unknown),
        (.readOnlyDirectory, .unknown),
        (.storeNewerThanApp, .cannotOpenWithThisVersion),
    ])
    func fixture_classifiesPerD02(category: StoreFailureCategory, expected: StartupErrorVariant) throws {
        try StoreFailureFixture.with(category) { fixture in
            let error = Self.open(fixture.storeURL, protectedData: FakeProtectedData(available: true))
            #expect(error?.variant == expected)
        }
    }

    @Test func newerStore_diagnosisCarriesUnknownDataStoreSchemaCause() throws {
        try StoreFailureFixture.with(.storeNewerThanApp) { fixture in
            let error = Self.open(fixture.storeURL, protectedData: FakeProtectedData(available: true))
            #expect(error?.diagnostics.diagnosis == .cannotOpenWithThisVersion(.unknownDataStoreSchema))
        }
    }

    @Test func garbage_protectedDataLostAfterProbes_isLocked_notCorrupt() throws {
        try StoreFailureFixture.with(.garbage) { fixture in
            let fake = FakeProtectedData(readings: [true, true, false])
            let error = Self.open(fixture.storeURL, protectedData: fake)
            #expect(error?.diagnostics.diagnosis == .locked)
            #expect(error?.variant == .deviceLocked)
            // 14-04: one reading at pipeline start, then before and after the probes.
            #expect(fake.readCount == 3)
        }
    }

    @Test func garbage_protectedDataUnavailableBeforeProbes_isLocked_andQuickCheckNotRun() throws {
        try StoreFailureFixture.with(.garbage) { fixture in
            let error = Self.open(fixture.storeURL, protectedData: FakeProtectedData(readings: [false, true]))
            #expect(error?.variant == .deviceLocked)
            #expect(error?.diagnostics.probe?.quickCheck == .notRun)
            #expect(error?.diagnostics.probe?.protectedDataAvailable == false)
        }
    }

    @Test func truncated_openedThreeTimes_sameVariant_filesUntouched_noRecoveryFolder() throws {
        try StoreFailureFixture.with(.truncated) { fixture in
            let before = try StoreOpenFailureTests.storeBytes(of: fixture.storeURL)
            let rootCount = StoreOpenFailureTests.recoveryRootEntryCount()
            for _ in 0..<3 {
                let error = Self.open(fixture.storeURL, protectedData: FakeProtectedData(available: true))
                #expect(error?.variant == .corruptFile)
                #expect(try StoreOpenFailureTests.storeBytes(of: fixture.storeURL) == before)
                #expect(StoreOpenFailureTests.recoveryRootEntryCount() == rootCount)
            }
        }
    }

    // MARK: - Synthetic reports

    nonisolated static func report(
        exists: Bool = true,
        readable: Bool = true,
        size: Int64 = 86_016,
        header: Bool? = true,
        pageSize: Int? = 4096,
        quickCheck: QuickCheckResult = .ok,
        metadata: MetadataProbe = .digest("d"),
        before: Bool = true,
        after: Bool = true
    ) -> StoreProbeReport {
        StoreProbeReport(
            fileExists: exists, readable: readable, sizeBytes: size, headerMagicOK: header,
            pageSize: pageSize, quickCheck: quickCheck, metadata: metadata,
            protectedDataBefore: before, protectedDataAfter: after
        )
    }

    @Test(arguments: [
        // 0-byte file (edge REC-01/empty).
        (report(size: 0, header: nil, pageSize: nil), StoreDiagnosis.corrupt(.emptyFile)),
        // Truncated main without sidecars: rc 14, size below one page (edge REC-01/adjacency).
        (report(size: 100, quickCheck: .cannotRun(rc: 14), metadata: .unreadable), .corrupt(.truncated)),
        // Healthy main without sidecars: rc 14 alone is never evidence.
        (report(size: 86_016, quickCheck: .cannotRun(rc: 14), metadata: .unreadable), .unknown),
        // Missing file fails the exists precondition (edge REC-01/empty).
        (report(exists: false, readable: false, size: 0, header: nil, pageSize: nil, quickCheck: .notRun, metadata: .notRun), .unknown),
        (report(readable: false, quickCheck: .notRun, metadata: .notRun), .unknown),
        (report(header: false), .corrupt(.badHeader)),
        (report(quickCheck: .malformed(rc: 11)), .corrupt(.malformed)),
        (report(quickCheck: .malformed(rc: 26)), .corrupt(.malformed)),
        (report(quickCheck: .failed), .corrupt(.quickCheckFailed)),
        (report(metadata: .unreadable), .cannotOpenWithThisVersion(.metadataUnreadable)),
        // Locked wins over evidence, before or after.
        (report(size: 0, before: false), .locked),
        (report(header: false, after: false), .locked),
        (report(), .unknown),
    ])
    func synthetic_loadIssue_classifiesPerD02(report: StoreProbeReport, expected: StoreDiagnosis) {
        #expect(StoreDiagnosis.classify(openError: .loadIssueModelContainer, report: report) == expected)
    }

    @Test func backwardMigration_isCannotOpenWithThisVersion_evenWhenLocked() {
        let diagnosis = StoreDiagnosis.classify(openError: .backwardMigration, report: Self.report(before: false))
        #expect(diagnosis == .cannotOpenWithThisVersion(.backwardMigration))
    }

    @Test func noReport_isUnknown() {
        #expect(StoreDiagnosis.classify(openError: .other, report: nil) == .unknown)
    }

    // MARK: - Diagnostics fill helpers

    @Test func probeSummary_reducesReportToFlags() {
        let summary = StartupDiagnostics.ProbeSummary(report: Self.report(quickCheck: .malformed(rc: 11), after: false))
        #expect(summary == StartupDiagnostics.ProbeSummary(headerOK: true, quickCheck: .failed, protectedDataAvailable: false))
    }

    @Test(arguments: [
        (MetadataProbe.unreadable, OpenErrorKind.loadIssueModelContainer, StartupDiagnostics.SchemaComparison?.some(.unreadable)),
        (.digest("d"), .unknownDataStoreSchema, .unknownToApp),
        (.digest("d"), .loadIssueModelContainer, .knownToApp),
        (.notRun, .loadIssueModelContainer, nil),
    ])
    func schemaComparison_followsMetadataAndOpenError(
        metadata: MetadataProbe, openError: OpenErrorKind, expected: StartupDiagnostics.SchemaComparison?
    ) {
        #expect(StartupDiagnostics.SchemaComparison(metadata: metadata, openError: openError) == expected)
    }
}
