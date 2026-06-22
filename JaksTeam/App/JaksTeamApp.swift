import SwiftUI
import SwiftData

@main
struct JaksTeamApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @StateObject private var router = AppRouter()
    @StateObject private var store = JaksTeamStore()
    @StateObject private var notificationService = NotificationService()
    @StateObject private var liveActivityManager = LiveActivityManager()
    @StateObject private var locationManager = LocationManager()
    @StateObject private var settingsStore = SettingsStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if hasSeenOnboarding {
                    ContentView()
                        .environmentObject(router)
                        .environmentObject(store)
                        .environmentObject(notificationService)
                        .environmentObject(liveActivityManager)
                        .environmentObject(locationManager)
                        .environmentObject(settingsStore)
                } else {
                    OnboardingScreen()
                }
            }
        }
        .modelContainer(JaksTeamModelContainer.shared)
    }
}
