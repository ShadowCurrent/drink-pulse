import Testing
import Foundation
@testable import drinkpulse

@MainActor
struct StartupErrorScreenModelTests {

    static let app = AppInfo(version: "1.5", build: "42", osVersion: "27.2.0")
    static let withID = SupportLinks(supportEmail: "help@example.invalid", appStoreID: "123456789")
    static let withoutID = SupportLinks(supportEmail: "help@example.invalid", appStoreID: nil)
    static let exportItem = StoreFileCopyItem(
        sourceURL: URL(fileURLWithPath: "/tmp/x.store"),
        exportFolder: URL(fileURLWithPath: "/tmp/StoreCopyExport-test")
    )

    static func error(_ diagnosis: StoreDiagnosis) -> StartupError {
        StartupError(diagnosis: diagnosis, diagnostics: .empty, storeURL: nil)
    }

    static func model(
        _ diagnosis: StoreDiagnosis,
        links: SupportLinks = withID,
        state: StartupErrorScreenState = StartupErrorScreenState(),
        exportItems: [StoreFileCopyItem] = []
    ) -> StartupErrorScreenModel {
        StartupErrorScreenModel(error: error(diagnosis), links: links, state: state, app: app, exportItems: exportItems)
    }

    static func allActions(_ model: StartupErrorScreenModel) -> [StartupErrorAction] {
        (model.primaryAction.map { [$0] } ?? []) + model.secondaryActions
    }

    // MARK: - SupportLinks

    @Test func updateURL_withDigitsID_pointsAtAppStorePage() {
        #expect(Self.withID.updateURL == URL(string: "https://apps.apple.com/app/id123456789"))
    }

    @Test func updateURL_withoutID_isNil() {
        #expect(Self.withoutID.updateURL == nil)
    }

    @Test(arguments: ["12a45", "", "123/456", "../x"])
    func updateURL_withNonDigitID_isNil(id: String) {
        #expect(SupportLinks(supportEmail: "a@b.invalid", appStoreID: id).updateURL == nil)
    }

    @Test func mailURL_isMailtoWithAddressAndEncodedSubjectAndBody() throws {
        let url = try #require(Self.withID.mailURL(subject: "Data & help", body: "line one\nline: two"))
        let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(parts.scheme == "mailto")
        #expect(parts.path == "help@example.invalid")
        #expect(parts.queryItems?.first { $0.name == "subject" }?.value == "Data & help")
        #expect(parts.queryItems?.first { $0.name == "body" }?.value == "line one\nline: two")
        #expect(!url.absoluteString.contains(" "))
        #expect(!url.absoluteString.contains("\n"))
    }

    @Test func production_usesPlaceholderAddressAndNoAppStoreID() {
        #expect(SupportLinks.production.supportEmail == SupportLinks.placeholderSupportEmail)
        #expect(SupportLinks.production.appStoreID == nil)
    }

    // MARK: - D-09 action table

    @Test func lowSpace_retryThenShare() {
        let model = Self.model(.lowSpace(neededMB: 80))
        #expect(model.primaryAction == .retry)
        #expect(model.secondaryActions == [.shareDiagnostics])
    }

    @Test func lowSpace_messageShowsNeededMegabytes() {
        #expect(Self.model(.lowSpace(neededMB: 80)).message.contains("80"))
    }

    @Test func cannotOpen_withAppStoreID_updateFirstThenEmailShareRetry() {
        let model = Self.model(.cannotOpenWithThisVersion(.unknownDataStoreSchema))
        #expect(model.primaryAction == .checkForUpdate)
        #expect(model.secondaryActions == [.emailDeveloper, .shareDiagnostics, .retry])
    }

    @Test func cannotOpen_withoutAppStoreID_hasNoCheckForUpdate() {
        let model = Self.model(.cannotOpenWithThisVersion(.unknownDataStoreSchema), links: Self.withoutID)
        #expect(!Self.allActions(model).contains(.checkForUpdate))
        #expect(model.primaryAction == .emailDeveloper)
        #expect(model.updateURL == nil)
    }

    @Test func cannotOpen_migrationFailed_hasNoRetry() {
        let model = Self.model(.cannotOpenWithThisVersion(.migrationFailed))
        #expect(!Self.allActions(model).contains(.retry))
    }

    @Test func corrupt_withExportItems_saveCopyFirstThenEmailShareRetry() {
        let model = Self.model(.corrupt(.badHeader), exportItems: [Self.exportItem])
        #expect(model.primaryAction == .saveCopy)
        #expect(model.secondaryActions == [.emailDeveloper, .shareDiagnostics, .retry])
        #expect(model.exportItems == [Self.exportItem])
    }

    @Test func corrupt_withoutExportItems_hasNoSaveCopy() {
        let model = Self.model(.corrupt(.badHeader))
        #expect(!Self.allActions(model).contains(.saveCopy))
    }

    @Test func unknown_retryThenEmailUpdateShare() {
        let model = Self.model(.unknown)
        #expect(model.primaryAction == .retry)
        #expect(model.secondaryActions == [.emailDeveloper, .checkForUpdate, .shareDiagnostics])
    }

    @Test func unknown_withoutAppStoreID_hasNoCheckForUpdate() {
        let model = Self.model(.unknown, links: Self.withoutID)
        #expect(model.secondaryActions == [.emailDeveloper, .shareDiagnostics])
    }

    @Test func deviceLocked_retryOnly() {
        let model = Self.model(.locked)
        #expect(model.primaryAction == .retry)
        #expect(model.secondaryActions.isEmpty)
    }

    @Test func storeBusy_retryThenShare() {
        let model = Self.model(.storeBusy)
        #expect(model.primaryAction == .retry)
        #expect(model.secondaryActions == [.shareDiagnostics])
    }

    @Test func storeBusy_saysThatAWidgetIsReading() {
        let model = Self.model(.storeBusy)
        #expect(model.title == "Your history is in use")
        #expect(model.message == "A widget is reading it. Try again in a moment.")
    }

    @Test func unknown_keepsTheExistingTitle() {
        #expect(Self.model(.unknown).title == String(localized: "startup.error.title"))
    }

    @Test func eachVariant_hasItsOwnTitle() {
        let titles = [
            Self.model(.unknown).title, Self.model(.locked).title,
            Self.model(.lowSpace(neededMB: 1)).title, Self.model(.corrupt(.badHeader)).title,
            Self.model(.cannotOpenWithThisVersion(.backwardMigration)).title, Self.model(.storeBusy).title,
        ]
        #expect(Set(titles).count == 6)
    }

    // MARK: - URLs and diagnostics

    @Test func mailURL_bodyIsTheDiagnosticsText() throws {
        let model = Self.model(.unknown)
        let url = try #require(model.mailURL)
        let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(parts.queryItems?.first { $0.name == "body" }?.value == model.diagnosticsText)
        #expect(model.diagnosticsText == StartupDiagnosticsText.render(error: Self.error(.unknown), app: Self.app))
    }

    // MARK: - Screen state

    @Test func retryFailedAgain_showsStillCouldntOpen() {
        var state = StartupErrorScreenState()
        #expect(!Self.model(.unknown, state: state).showsStillCouldntOpen)
        state.retryFailedAgain = true
        #expect(Self.model(.unknown, state: state).showsStillCouldntOpen)
    }

    @Test func mailUnavailable_showsAddressAndCopyAddress() {
        var state = StartupErrorScreenState()
        state.mailUnavailable = true
        let model = Self.model(.unknown, state: state)
        #expect(model.supportAddressText?.contains("help@example.invalid") == true)
        #expect(model.secondaryActions.contains(.copyAddress))
    }

    @Test func mailAvailable_hasNoAddressOrCopyAddress() {
        let model = Self.model(.unknown)
        #expect(model.supportAddressText == nil)
        #expect(!Self.allActions(model).contains(.copyAddress))
    }

    @Test func isRetrying_isPassedThrough() {
        var state = StartupErrorScreenState()
        state.isRetrying = true
        #expect(Self.model(.unknown, state: state).isRetrying)
    }

    // MARK: - Idempotency (edge REC-15)

    @Test func equalInputs_buildEqualModels() {
        let first = Self.model(.corrupt(.malformed), exportItems: [Self.exportItem])
        let second = Self.model(.corrupt(.malformed), exportItems: [Self.exportItem])
        #expect(first == second)
        #expect(first.mailURL == second.mailURL)
        #expect(first.diagnosticsText == second.diagnosticsText)
    }

    @Test func exportFailed_isShownOnlyWhenTheStateSaysSo() {
        #expect(!Self.model(.corrupt(.badHeader)).showsExportFailed)
        #expect(Self.model(.corrupt(.badHeader), state: StartupErrorScreenState(exportFailed: true)).showsExportFailed)
    }

    @Test func exportEvent_finishedOnlyWhenEveryFileWasSaved() {
        let model = Self.model(.corrupt(.badHeader), exportItems: [Self.exportItem, Self.exportItem])
        let url = URL(fileURLWithPath: "/tmp/saved")
        #expect(model.exportEvent(for: .success([url, url])) == .exportFinished)
        #expect(model.exportEvent(for: .success([url])) == .exportFailed)
        #expect(model.exportEvent(for: .success([])) == .exportFailed)
        #expect(model.exportEvent(for: .failure(CocoaError(.fileWriteOutOfSpace))) == .exportFailed)
    }
}
