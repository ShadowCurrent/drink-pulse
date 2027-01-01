import Testing
import Foundation
@testable import drinkpulse

struct StartupDiagnosticsTextTests {

    static let app = AppInfo(version: "1.5", build: "42", osVersion: "27.2.0")

    static func fullDiagnostics() -> StartupDiagnostics {
        StartupDiagnostics(
            openError: .loadIssueModelContainer,
            probe: .init(headerOK: false, quickCheck: .failed, protectedDataAvailable: true),
            schemaComparison: .knownToApp,
            marker: .init(kind: .migrationFailed, sameBuild: true),
            freeSpace: .from50To500MB,
            spaceVsBound: .belowBound,
            blockedStep: .storeLost
        )
    }

    static func error(_ diagnosis: StoreDiagnosis, diagnostics: StartupDiagnostics = fullDiagnostics()) -> StartupError {
        StartupError(
            diagnosis: diagnosis, diagnostics: diagnostics,
            storeURL: URL(fileURLWithPath: "/var/mobile/Containers/Data/default.store")
        )
    }

    @Test func render_lowSpace_neverContainsTheNeededMegabytes() {
        let text = StartupDiagnosticsText.render(error: Self.error(.lowSpace(neededMB: 123)), app: Self.app)
        #expect(!text.contains("123"))
    }

    @Test func render_namesABusyStore() {
        let text = StartupDiagnosticsText.render(error: Self.error(.storeBusy), app: Self.app)
        #expect(text.contains("variant: store-busy"))
        #expect(text.contains("diagnosis: store-busy"))
    }

    @Test func render_neverContainsPathOrStoreFileNameOrErrorDescription() {
        let text = StartupDiagnosticsText.render(error: Self.error(.corrupt(.badHeader)), app: Self.app)
        #expect(!text.contains("/"))
        #expect(!text.contains(".store"))
        #expect(!text.contains(".sqlite"))
        #expect(!text.contains("localizedDescription"))
        #expect(!text.contains("default"))
    }

    @Test func render_takesVersionBuildAndOSFromAppInfo() {
        let text = StartupDiagnosticsText.render(error: Self.error(.unknown), app: Self.app)
        #expect(text.contains("app-version: 1.5"))
        #expect(text.contains("app-build: 42"))
        #expect(text.contains("ios-version: 27.2.0"))
    }

    @Test func render_listsEveryD13FactAsCaseNamesAndBuckets() {
        let text = StartupDiagnosticsText.render(error: Self.error(.corrupt(.badHeader)), app: Self.app)
        let expected = [
            "variant: corrupt-file",
            "diagnosis: corrupt-bad-header",
            "open-error: load-issue-model-container",
            "probe: header=bad quick-check=failed protected-data=available",
            "schema: known-to-app",
            "marker: migration-failed same-build=yes",
            "free-space: 50-500MB",
            "space-vs-bound: below-bound",
            "blocked-step: store-lost",
        ]
        for line in expected { #expect(text.contains(line), "missing \(line)") }
    }

    @Test func render_missingFacts_readNone() {
        let error = StartupError(underlying: NSError(domain: "any", code: 7))
        let text = StartupDiagnosticsText.render(error: error, app: Self.app)
        #expect(text.contains("diagnosis: none"))
        #expect(text.contains("probe: none"))
        #expect(text.contains("marker: none"))
        #expect(text.contains("blocked-step: none"))
        #expect(text.contains("open-error: other"))
    }

    /// All of them give the variant `unknown`, so only this line tells them apart.
    @Test(arguments: [
        (StartupDiagnostics.BlockedStep.storeLost, "store-lost"), (.lockFailed, "lock-failed"),
        (.markerNotRemoved, "marker-not-removed"), (.storeFolderNotCreated, "store-folder-not-created"),
        (.emptyFolderNotRemoved, "empty-folder-not-removed"), (.stateWithoutStore, "state-without-store"),
    ])
    func render_namesTheBlockedStep(_ step: StartupDiagnostics.BlockedStep, _ name: String) {
        let error = Self.error(.unknown, diagnostics: StartupDiagnostics(blockedStep: step))
        let text = StartupDiagnosticsText.render(error: error, app: Self.app)
        #expect(text.contains("variant: unknown"))
        #expect(text.hasSuffix("\nblocked-step: \(name)"))
    }

    @Test func render_isDeterministic() {
        let error = Self.error(.cannotOpenWithThisVersion(.migrationFailed))
        #expect(StartupDiagnosticsText.render(error: error, app: Self.app)
                == StartupDiagnosticsText.render(error: error, app: Self.app))
    }

    @Test func appInfoCurrent_readsBundleAndOS() {
        let info = AppInfo.current()
        let os = ProcessInfo.processInfo.operatingSystemVersion
        #expect(info.osVersion == "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)")
        #expect(!info.version.isEmpty)
        #expect(!info.build.isEmpty)
    }
}
