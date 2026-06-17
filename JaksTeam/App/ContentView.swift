import SwiftUI
import SwiftData

struct ContentView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var store: JaksTeamStore
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var settingsStore: SettingsStore
    @EnvironmentObject private var notificationService: NotificationService
    @EnvironmentObject private var liveActivityManager: LiveActivityManager

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TabView(selection: $router.selectedTab) {
            NavigationStack(path: $router.activePath) {
                ActiveCasesScreen()
            }
            .tabItem { Label("Active", systemImage: "mappin.and.ellipse") }
            .tag(AppRouter.Tab.active)

            NavigationStack(path: $router.archivePath) {
                HistoryArchiveScreen()
            }
            .tabItem { Label("Archive", systemImage: "list.bullet") }
            .tag(AppRouter.Tab.archive)

            NavigationStack(path: $router.statsPath) {
                StatsDashboardScreen()
            }
            .tabItem { Label("Stats", systemImage: "chart.bar") }
            .tag(AppRouter.Tab.stats)

            NavigationStack(path: $router.profilePath) {
                ProfileScreen()
            }
            .tabItem { Label("Profile", systemImage: "person.circle") }
            .tag(AppRouter.Tab.profile)
        }
        .task {
            store.bind(context: modelContext)
            bindLocationCallbacks()
            locationManager.requestAuthorization()
            locationManager.startMonitoring()
            _ = await notificationService.requestAuthorization()
            if store.crumbs.isEmpty {
                try? store.loadScreenshotDemoData(replaceExisting: false)
            }
            await syncSideEffects()
        }
        .onChange(of: store.crumbs.count) { _, _ in
            Task { await syncSideEffects() }
        }
        .onChange(of: settingsStore.notificationsEnabled) { _, _ in
            Task { await syncSideEffects() }
        }
        .onChange(of: settingsStore.autoReturnDetection) { _, _ in
            Task { await syncSideEffects() }
        }
        .onChange(of: settingsStore.geofenceRadius) { _, _ in
            Task { await syncSideEffects() }
        }
        .onChange(of: settingsStore.liveActivitiesEnabled) { _, _ in
            Task { await syncSideEffects() }
        }
        .onChange(of: locationManager.lastEnteredCrumbID) { _, crumbID in
            guard let crumbID else { return }
            handleGeofenceEntry(crumbID)
        }
    }

    private func bindLocationCallbacks() {
        locationManager.onEnteredBreadcrumb = { crumbID in
            Task { @MainActor in
                locationManager.lastEnteredCrumbID = crumbID
            }
        }
    }

    private func syncSideEffects() async {
        if settingsStore.autoReturnDetection {
            switch locationManager.authorizationStatus {
            case .notDetermined:
                locationManager.requestAuthorization()
            case .authorizedWhenInUse:
                locationManager.requestAlwaysAuthorization()
            case .authorizedAlways:
                locationManager.configureBackgroundUpdates(enabled: true)
            default:
                break
            }
        } else {
            locationManager.configureBackgroundUpdates(enabled: false)
        }

        locationManager.updateGeofences(
            for: store.activeCrumbs,
            radius: settingsStore.geofenceRadius,
            enabled: settingsStore.autoReturnDetection
        )
        notificationService.syncNotifications(
            for: store.crumbs,
            enabled: settingsStore.notificationsEnabled
        )
        await liveActivityManager.sync(
            with: store.crumbs,
            enabled: settingsStore.liveActivitiesEnabled
        )
    }

    private func handleGeofenceEntry(_ crumbID: UUID) {
        guard settingsStore.autoReturnDetection,
              settingsStore.notificationsEnabled,
              let crumb = store.activeCrumbs.first(where: { $0.id == crumbID }) else {
            return
        }
        notificationService.notifyGeofenceArrival(for: crumb)
    }
}
