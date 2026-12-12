import SwiftUI
import SwiftData
import UserNotifications
import OSLog

private let startupLog = Logger(subsystem: "com.drinkpulse.app", category: "startup")

private extension Duration {
    var milliseconds: Int64 {
        let (seconds, attoseconds) = components
        return seconds * 1000 + attoseconds / 1_000_000_000_000_000
    }
}

@main
struct drinkpulseApp: App {
    @AppStorage(AppStorageKeys.colorScheme) private var colorSchemeRaw: String = "system"
    private let notificationHandler = NotificationActionHandler()
    @State private var healthService = HealthService()
    private let schema = Schema([
        DrinkTemplate.self,
        ConsumptionEvent.self,
        UserProfile.self,
    ])

    init() {
        UITestSeed.resetTransientDefaults()
        if UITestSeed.seedPendingOpenInsights {
            UserDefaults.standard.set(true, forKey: AppStorageKeys.pendingOpenInsights)
        }
        let clock = ContinuousClock()
        let start = clock.now
        Self.assignNotificationDelegate(notificationHandler)
        let assignMs = start.duration(to: clock.now).milliseconds
        startupLog.notice("Notification delegate assigned in \(assignMs, privacy: .public) ms")

        let protectedData = SystemProtectedData()
        var links = SupportLinks.production
        if let appStoreID = UITestSeed.appStoreIDOverride { links.appStoreID = appStoreID }
        _loader = State(initialValue: ContainerLoader(
            open: Self.makeOpen(schema: schema, protectedData: protectedData),
            protectedData: protectedData,
            links: links,
            app: AppInfo.current(),
            pasteboard: SystemPasteboard(),
            announce: { AccessibilityNotification.Announcement($0).post() }
        ))
    }

    static func assignNotificationDelegate(_ handler: NotificationActionHandler) {
        UNUserNotificationCenter.current().delegate = handler
    }
    @State private var loader: ContainerLoader
    @Environment(\.scenePhase) private var scenePhase

    private var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": .light
        case "dark":  .dark
        default:      nil
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch loader.state {
                case .loading:
                    Color(.systemBackground).ignoresSafeArea()
                case .ready(let container):
                    // Always the shell; first run presents onboarding as a cover over it (D0048-1).
                    RootShellView()
                        .modelContainer(container)
                case .failed(let error):
                    StartupErrorView(model: loader.screenModel(for: error), onEvent: loader.handle)
                        .uiTestOpenURLOverride()
                }
            }
            .preferredColorScheme(preferredColorScheme)
            .environment(\.healthService, healthService)
            .task { await loader.loadIfNeeded() }
            .onChange(of: scenePhase, initial: true) { _, phase in
                loader.scenePhaseDidChange(phase)
            }
        }
    }

    /// The store open the loader runs: the UI-test container under `-dp_uitest`, otherwise
    /// the production store through `StoreBootstrap` (one protected-data instance shared with
    /// the loader).
    private static func makeOpen(
        schema: Schema, protectedData: SystemProtectedData
    ) -> @MainActor () async throws -> ModelContainer {
        {
            let clock = ContinuousClock()
            let start = clock.now
            defer {
                let elapsedMs = start.duration(to: clock.now).milliseconds
                startupLog.notice("Container load finished in \(elapsedMs, privacy: .public) ms")
            }
            let container: ModelContainer
            if UITestSeed.isActive {
                container = try UITestSeed.makeContainer(schema: schema)
            } else {
                let configuration = StoreBootstrap.productionConfiguration(schema: schema)
                let storeExistedBefore = FileManager.default.fileExists(atPath: configuration.url.path)
                startupLog.notice("Container load starting — pre-existing store: \(storeExistedBefore, privacy: .public)")
                container = try StoreBootstrap.makeContainer(
                    schema: schema, configuration: configuration, protectedData: protectedData
                )
            }
            ViewLoadNavigation.markRequested()
            return container
        }
    }
}
