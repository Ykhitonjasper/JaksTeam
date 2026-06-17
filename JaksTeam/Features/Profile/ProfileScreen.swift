import SwiftUI

struct ProfileScreen: View {
    @EnvironmentObject private var store: JaksTeamStore
    @EnvironmentObject private var settingsStore: SettingsStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var notificationService: NotificationService
    @EnvironmentObject private var liveActivityManager: LiveActivityManager

    @State private var showDeleteConfirmation = false
    @State private var showExporter = false
    @State private var exportURL: URL?
    @State private var showPurchaseAlert = false
    @State private var showExportError = false
    @State private var isPurchasing = false

    private var stats: UserStats { store.userStats }

    var body: some View {
        ZStack {
            ScreenBackdrop()

            List {
                profileHeaderSection
                subscriptionSection
                settingsSection
                permissionsSection
                aboutSection
                dataSection
            }
            .scrollContentBackground(.hidden)
            .refreshable {
                store.load()
            }
        }
        .navigationTitle("Profile")
        .confirmationDialog("Delete All Data", isPresented: $showDeleteConfirmation) {
            Button("Delete Everything", role: .destructive) {
                try? store.deleteAllData()
                Haptics.warning()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone. All breadcrumbs and bets will be permanently deleted.")
        }
        .sheet(isPresented: $showExporter) {
            if let url = exportURL {
                ShareSheet(items: [url])
            }
        }
        .alert(storeManager.isProUnlocked ? "Pro unlocked" : "Purchase", isPresented: $showPurchaseAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(storeManager.purchaseError ?? (storeManager.isProUnlocked ? "Unlimited active drops." : ""))
        }
        .alert("Couldn't export", isPresented: $showExportError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try again in a moment.")
        }
        .onChange(of: storeManager.purchaseError) { _, error in
            if error != nil { showPurchaseAlert = true }
        }
        .onChange(of: settingsStore.autoReturnDetection) { _, enabled in
            if enabled, locationManager.authorizationStatus == .authorizedWhenInUse {
                locationManager.requestAlwaysAuthorization()
            }
        }
    }

    private var profileHeaderSection: some View {
        Section {
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 36))
                            .foregroundStyle(.tint)
                            .frame(width: 56, height: 56)
                            .background(Color.accentColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("JaksTeam")
                                .font(.title2.bold())
                            Text("Drop. Return. Repeat.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 10) {
                        profileStatPill(title: "Accuracy", value: "\(Int(stats.accuracyPercentage))%", color: AppTheme.success)
                        profileStatPill(title: "Streak", value: "\(stats.currentStreak)", color: AppTheme.warning)
                        profileStatPill(title: "Crumbs", value: "\(stats.totalCreated)", color: .accentColor)
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private var subscriptionSection: some View {
        Section("Pro") {
            if storeManager.isProUnlocked {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.success)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pro unlocked")
                            .font(.headline)
                        Text("Unlimited active drops")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("Free plan", systemImage: "leaf")
                            .font(.headline)
                        Spacer()
                        Text("\(store.activeCrumbs.count)/\(storeManager.activeBreadcrumbsLimit)")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                    Text("\(store.activeCrumbs.count)/\(storeManager.activeBreadcrumbsLimit) active drops on the free plan")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    NavigationLink {
                        ProUpgradeScreen()
                    } label: {
                        Label("View Pro options", systemImage: "star.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .simultaneousGesture(TapGesture().onEnded { Haptics.tap() })
                }
            }

            Button {
                restorePurchases()
            } label: {
                Label("Restore purchases", systemImage: "arrow.clockwise")
            }
            .disabled(isPurchasing)
        }
    }

    private var settingsSection: some View {
        Section("Settings") {
            Toggle(isOn: $settingsStore.notificationsEnabled) {
                Label("Notifications", systemImage: "bell")
            }
            .onChange(of: settingsStore.notificationsEnabled) { _, _ in Haptics.tap() }

            Toggle(isOn: $settingsStore.liveActivitiesEnabled) {
                Label("Live Activities", systemImage: "livephoto")
            }
            .onChange(of: settingsStore.liveActivitiesEnabled) { _, _ in Haptics.tap() }

            if !liveActivityManager.areActivitiesEnabled {
                Text("Enable Live Activities in iOS Settings → JaksTeam")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Toggle(isOn: $settingsStore.autoReturnDetection) {
                Label("Auto-Return Detection", systemImage: "location.circle")
            }
            .onChange(of: settingsStore.autoReturnDetection) { _, _ in Haptics.tap() }

            VStack(alignment: .leading, spacing: 10) {
                Label("Default deadline: \(deadlineLabel)", systemImage: "clock")
                    .font(.subheadline)

                HStack(spacing: 8) {
                    ForEach(DeadlinePreset.allCases, id: \.self) { preset in
                        Button {
                            Haptics.tap()
                            settingsStore.defaultDeadlineHours = preset.hours
                        } label: {
                            Text(preset.title)
                                .font(.caption)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Int(settingsStore.defaultDeadlineHours) == Int(preset.hours)
                                        ? Color.accentColor
                                        : Color.secondary.opacity(0.15)
                                )
                                .foregroundStyle(
                                    Int(settingsStore.defaultDeadlineHours) == Int(preset.hours)
                                        ? Color.white
                                        : Color.primary
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Slider(value: $settingsStore.defaultDeadlineHours, in: 1...168, step: 1)
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("Geofence radius: \(Int(settingsStore.geofenceRadius))m", systemImage: "scope")
                    .font(.subheadline)
                Slider(value: $settingsStore.geofenceRadius, in: 50...500, step: 10)
            }
        }
    }

    private var permissionsSection: some View {
        Section("Overview") {
            permissionRow(
                title: "Background location",
                value: locationStatusText,
                icon: "location.fill",
                status: locationPermissionStatus
            )
            permissionRow(
                title: "Notifications",
                value: notificationService.isAuthorized ? "Enabled" : "Disabled",
                icon: "bell.fill",
                status: notificationService.isAuthorized ? .granted : .denied
            )
            LabeledContent {
                Text("\(locationManager.monitoredRegionsCount)")
                    .font(.caption.bold())
            } label: {
                Label("Monitored places", systemImage: "mappin.circle")
            }
            LabeledContent {
                Text("r: \(Int(settingsStore.geofenceRadius))m")
                    .font(.caption)
            } label: {
                Label("Geofence", systemImage: "circle.dashed")
            }

            if locationManager.authorizationStatus == .denied {
                Button {
                    openSystemSettings()
                } label: {
                    Label("Open Settings", systemImage: "gear")
                }
            } else if locationManager.authorizationStatus == .notDetermined {
                Button {
                    locationManager.requestAuthorization()
                    Haptics.tap()
                } label: {
                    Label("Grant permission", systemImage: "location")
                }
            }

            if !notificationService.isAuthorized {
                Button {
                    Task {
                        _ = await notificationService.requestAuthorization()
                        Haptics.tap()
                    }
                } label: {
                    Label("Enable notifications", systemImage: "bell.badge")
                }
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            SafariLegalLink(
                title: "Privacy Policy",
                icon: "hand.raised",
                url: LegalDocuments.privacyURL
            )
            SafariLegalLink(
                title: "Terms of Service",
                icon: "doc.text",
                url: LegalDocuments.termsURL
            )
            LabeledContent {
                Text("1.0")
                    .foregroundStyle(.secondary)
            } label: {
                Label("Version", systemImage: "info.circle")
            }
        }
    }

    private var dataSection: some View {
        Section("Data") {
            Button {
                loadScreenshotDemo()
            } label: {
                Label("Load demo data for screenshots", systemImage: "photo.on.rectangle.angled")
            }

            Button {
                exportData()
            } label: {
                Label("Export Data (\(store.crumbs.count) crumbs)", systemImage: "square.and.arrow.up")
            }
            .disabled(store.crumbs.isEmpty)

            Button(role: .destructive) {
                showDeleteConfirmation = true
            } label: {
                Label("Delete All Data", systemImage: "trash")
            }
        }
    }

    private func profileStatPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func permissionRow(title: String, value: String, icon: String, status: PermissionStatus) -> some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Text(value)
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(status.color.opacity(0.15))
                .foregroundStyle(status.color)
                .clipShape(Capsule())
        }
    }

    private var deadlineLabel: String {
        let hours = Int(settingsStore.defaultDeadlineHours)
        if hours < 24 { return "\(hours)h" }
        if hours % 24 == 0 { return "\(hours / 24)d" }
        return "\(hours)h"
    }

    private var locationStatusText: String {
        switch locationManager.authorizationStatus {
        case .authorizedAlways: "Always"
        case .authorizedWhenInUse: "When in use"
        case .denied: "Denied"
        case .restricted: "Restricted"
        case .notDetermined: "Not determined"
        @unknown default: "Unknown"
        }
    }

    private var locationPermissionStatus: PermissionStatus {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: .granted
        case .notDetermined: .pending
        default: .denied
        }
    }

    private func restorePurchases() {
        isPurchasing = true
        Task {
            await storeManager.restorePurchases()
            isPurchasing = false
            if storeManager.isProUnlocked {
                Haptics.success()
            } else if storeManager.purchaseError != nil {
                showPurchaseAlert = true
            }
        }
    }

    private func loadScreenshotDemo() {
        do {
            try store.loadScreenshotDemoData(replaceExisting: true)
            Haptics.success()
        } catch {
            Haptics.error()
        }
    }

    private func exportData() {
        Haptics.tap()
        guard let url = JaksTeamExporter.exportPDF(crumbs: store.crumbs) else {
            showExportError = true
            Haptics.error()
            return
        }
        exportURL = url
        showExporter = true
    }

    private func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

private enum PermissionStatus {
    case granted
    case pending
    case denied

    var color: Color {
        switch self {
        case .granted: AppTheme.success
        case .pending: AppTheme.warning
        case .denied: AppTheme.urgent
        }
    }
}

private enum DeadlinePreset: CaseIterable {
    case oneHour
    case fourHours
    case oneDay
    case threeDays

    var hours: Double {
        switch self {
        case .oneHour: 1
        case .fourHours: 4
        case .oneDay: 24
        case .threeDays: 72
        }
    }

    var title: String {
        switch self {
        case .oneHour: "1h"
        case .fourHours: "4h"
        case .oneDay: "1d"
        case .threeDays: "3d"
        }
    }
}
