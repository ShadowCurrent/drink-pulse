import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct DataSection: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.recoveredData) private var recoveredData
    @Query private var profiles: [UserProfile]

    @State private var showDPImporter = false
    @State private var showDCImporter = false
    @State private var pendingDC: (csv: String, count: Int)?
    @State private var importResult: ImportResult?
    @State private var importError: String?
    @State private var pendingExport: BackupExport?
    @State private var showExporter = false
    @State private var exportError: String?
    @State private var showExportSuccess = false
    @State private var leftOutCount = 0

    var body: some View {
        Section {
            Button { startExport() } label: {
                Label(String(localized: "settings.data.export"), systemImage: "square.and.arrow.up")
            }
            Button { showDPImporter = true } label: {
                Label(String(localized: "settings.data.importDP"), systemImage: "square.and.arrow.down")
            }
            Button {
                if UITestSeed.forceUnreadableCSVImport {
                    // Test hook: run the real read path against a file that does not exist.
                    let missing = FileManager.default.temporaryDirectory
                        .appendingPathComponent("dp-uitest-missing.csv")
                    prepareDCImport(.success(missing))
                } else if let sample = UITestSeed.sampleCSVImport() {
                    prepareDCImport(sample)
                } else {
                    showDCImporter = true
                }
            } label: {
                Label(String(localized: "settings.data.importDC"), systemImage: "square.and.arrow.down.fill")
            }
            // Handled copies, until they are deleted (D-07).
            ForEach(recoveredData?.handled ?? []) { copy in
                RecoveredCopyRow(copy).accessibilityIdentifier("settings.recoveredData.handled")
            }
        } header: {
            Text(String(localized: "settings.section.data"))
                .foregroundStyle(Color.dpSecondaryText)
        } footer: {
            Text(String(localized: "settings.data.export.privacyNote"))
                .foregroundStyle(Color.dpSecondaryText)
        }
        .background {
            Color.clear.fileImporter(
                isPresented: $showDPImporter,
                allowedContentTypes: [.json]
            ) { result in handleDPImport(result) }
        }
        .background {
            Color.clear.fileImporter(
                isPresented: $showDCImporter,
                allowedContentTypes: [.commaSeparatedText, .plainText]
            ) { result in prepareDCImport(result) }
        }
        .alert(
            String(localized: "settings.data.confirmDC.title"),
            item: $pendingDC
        ) { pending in
            Button(String(localized: "action.import")) { executeDCImport(pending.csv) }
            Button(String(localized: "action.cancel"), role: .cancel) { }
        } message: { pending in
            Text(String(
                format: String(localized: "settings.data.confirmDC.message"),
                pending.count
            ))
        }
        .alert(
            String(localized: "settings.data.result.title"),
            item: $importResult
        ) { _ in
            Button(String(localized: "action.ok"), role: .cancel) { }
        } message: { result in
            Text(resultMessage(result))
        }
        .alert(
            String(localized: "settings.data.importError.title"),
            item: $importError
        ) { _ in
            Button(String(localized: "action.ok"), role: .cancel) { }
        } message: { message in
            Text(message)
        }
        .background {
            Color.clear.fileExporter(
                isPresented: $showExporter,
                document: pendingExport.map(BackupDocument.init),
                contentType: .json,
                defaultFilename: pendingExport.map { ($0.fileName as NSString).deletingPathExtension }
            ) { result in
                pendingExport = nil
                handleExportResult(result)
            }
        }
        .alert(
            String(localized: "settings.data.export.success.title"),
            isPresented: $showExportSuccess
        ) {
            Button(String(localized: "action.ok"), role: .cancel) { }
        } message: {
            Text(exportSuccessMessage)
        }
        .alert(
            String(localized: "settings.data.export.error.title"),
            item: $exportError
        ) { _ in
            Button(String(localized: "action.ok"), role: .cancel) { }
        } message: { message in
            Text(message)
        }

        DeleteAllDataSection()
    }

    // MARK: - Export

    private func startExport() {
        // A failed fetch must never produce an empty backup: present the exporter only
        // when both fetches succeeded (audit S1).
        do {
            if UITestSeed.forceExportFetchFailure { throw CocoaError(.fileReadUnknown) }
            let descriptor = FetchDescriptor<ConsumptionEvent>(
                sortBy: [SortDescriptor(\.consumptionDate)]
            )
            let events = try modelContext.fetch(descriptor)
            let templates = try modelContext.fetch(FetchDescriptor<DrinkTemplate>())
            pendingExport = BackupExport(events: events, templates: templates, profile: profiles.first)
            leftOutCount = pendingExport?.leftOutCount ?? 0
            showExporter = true
        } catch {
            exportError = String(localized: "settings.data.export.error.message")
        }
    }

    private var exportSuccessMessage: String {
        let saved = String(localized: "settings.data.export.success.message")
        guard leftOutCount > 0 else { return saved }
        return saved + "\n" + String(format: String(localized: "settings.data.export.success.leftOut"), leftOutCount)
    }

    private func handleExportResult(_ result: Result<URL, Error>) {
        switch result {
        case .success:
            showExportSuccess = true
        case .failure(let error):
            if (error as? CocoaError)?.code == .userCancelled { return }
            exportError = String(localized: "settings.data.export.error.message")
        }
    }

    // MARK: - Import handlers

    private func handleDPImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            importError = String(localized: "import.error.decodeFailure")
            return
        }
        do {
            importResult = try DataImporter().importData(data, into: modelContext)
        } catch {
            importError = (error as? ImportError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func prepareDCImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let csv = try? String(contentsOf: url, encoding: .utf8) else {
            importError = String(localized: "import.error.decodeFailure")
            return
        }
        let count = DrinkControlImporter().previewCount(csv)
        pendingDC = (csv, count)
    }

    private func executeDCImport(_ csv: String) {
        // Cleared before the result is set, so the two alerts never compete.
        pendingDC = nil
        importResult = DrinkControlImporter().importCSV(csv, into: modelContext)
    }

    // MARK: - Result message

    private func resultMessage(_ r: ImportResult) -> String {
        var parts = [String(format: String(localized: "settings.data.result.imported"), r.imported)]
        if r.skipped > 0 {
            parts.append(String(format: String(localized: "settings.data.result.skipped"), r.skipped))
        }
        if r.failed > 0 {
            parts.append(String(format: String(localized: "settings.data.result.failed"), r.failed))
        }
        return parts.joined(separator: "\n")
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(UserProfile.preview)
    return Form { DataSection() }
        .modelContainer(container)
}
