import SwiftUI
import CoreLocation
import MapKit

struct DropCreationScreen: View {
    @EnvironmentObject private var store: JaksTeamStore
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var settingsStore: SettingsStore
    @EnvironmentObject private var storeManager: StoreManager
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var note = ""
    @State private var deadline = Date().addingTimeInterval(86_400)
    @State private var photoData: Data?
    @State private var showCamera = false
    @State private var showError = false
    @State private var errorText = ""
    @State private var isSaving = false
    @State private var selectedPreset: DeadlinePreset = .day

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var atFreeLimit: Bool {
        !storeManager.isProUnlocked && !store.canCreateBreadcrumb(isProUnlocked: false)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if atFreeLimit {
                        freeLimitCard
                    }

                    photoSection
                    locationSection
                    detailsSection
                    deadlineSection
                    readinessSection

                    Button {
                        createBreadcrumb()
                    } label: {
                        Group {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Label("Drop breadcrumb", systemImage: "mappin.and.ellipse")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canSave || isSaving)
                }
                .padding()
            }
            .background { ScreenBackdrop() }
            .navigationTitle("New breadcrumb")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        Haptics.tap()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create breadcrumb") {
                        createBreadcrumb()
                    }
                    .disabled(!canSave || isSaving)
                }
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { data in
                    photoData = data
                    Haptics.success()
                }
            }
            .alert("Couldn't save", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorText)
            }
            .onAppear {
                applyPreset(selectedPreset)
                locationManager.requestAuthorization()
                locationManager.startMonitoring()
            }
        }
    }

    private var canSave: Bool {
        !trimmedTitle.isEmpty
            && photoData != nil
            && locationManager.lastLocation != nil
            && store.canCreateBreadcrumb(isProUnlocked: storeManager.isProUnlocked)
    }

    private var freeLimitCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label("Free limit reached", systemImage: "lock.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.warning)
                Text("\(store.activeCrumbs.count)/\(storeManager.activeBreadcrumbsLimit) active drops — finish one or unlock Pro.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                NavigationLink {
                    ProUpgradeScreen()
                } label: {
                    Label("View Pro options", systemImage: "star.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    @ViewBuilder
    private var photoSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Take a photo of the location", systemImage: "camera")
                    .font(.headline)

                if let photoData {
                    AsyncImageRenderer(data: photoData, height: 200)
                    Button("Retake photo") {
                        Haptics.tap()
                        showCamera = true
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button {
                        Haptics.tap()
                        showCamera = true
                    } label: {
                        VStack(spacing: 10) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 36))
                            Text("Tap to take photo")
                                .font(.subheadline.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 160)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8]))
                                .foregroundStyle(.secondary.opacity(0.4))
                        )
                    }
                    .buttonStyle(.plain)
                }

                Text("This is what you'll have to match when you return.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var locationSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Drop location", systemImage: "location")
                    .font(.headline)

                if let location = locationManager.lastLocation {
                    Map(initialPosition: .region(MKCoordinateRegion(
                        center: location.coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)
                    ))) {
                        Marker("You", coordinate: location.coordinate)
                    }
                    .frame(height: 140)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .allowsHitTesting(false)

                    Text(String(format: "%.5f, %.5f", location.coordinate.latitude, location.coordinate.longitude))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 12) {
                        ProgressView()
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Getting your location…")
                                .font(.subheadline)
                            Text(locationStatusHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)

                    Button("Refresh location") {
                        locationManager.startMonitoring()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private var locationStatusHint: String {
        switch locationManager.authorizationStatus {
        case .denied, .restricted:
            "Enable location in Settings to drop a breadcrumb."
        case .notDetermined:
            "Waiting for permission."
        default:
            "Move outdoors if GPS is slow."
        }
    }

    private var detailsSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Details", systemImage: "text.alignleft")
                    .font(.headline)

                TextField("Title (e.g. 'Hidden ramen spot')", text: $title)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.words)

                TextField("Note (optional)", text: $note, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(3...6)
            }
        }
    }

    private var deadlineSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Return deadline", systemImage: "clock")
                    .font(.headline)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(DeadlinePreset.allCases) { preset in
                            Button {
                                Haptics.tap()
                                selectedPreset = preset
                                applyPreset(preset)
                            } label: {
                                Text(preset.title)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(selectedPreset == preset ? Color.accentColor : Color.secondary.opacity(0.15))
                                    .foregroundStyle(selectedPreset == preset ? Color.white : Color.primary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                DatePicker("Deadline", selection: $deadline, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.graphical)
                    .onChange(of: deadline) { _, _ in
                        selectedPreset = .custom
                    }

                HStack {
                    Text("Time until deadline")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    CountdownTimer(deadline: deadline)
                        .font(.caption.bold())
                }
            }
        }
    }

    private var readinessSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Ready to drop")
                    .font(.headline)

                readinessRow(
                    met: photoData != nil,
                    title: "Location photo",
                    icon: "camera"
                )
                readinessRow(
                    met: !trimmedTitle.isEmpty,
                    title: "Title",
                    icon: "textformat"
                )
                readinessRow(
                    met: locationManager.lastLocation != nil,
                    title: "GPS location",
                    icon: "location"
                )
                readinessRow(
                    met: store.canCreateBreadcrumb(isProUnlocked: storeManager.isProUnlocked),
                    title: storeManager.isProUnlocked ? "Pro — unlimited" : "Within free limit",
                    icon: "checkmark.seal"
                )
            }
        }
    }

    private func readinessRow(met: Bool, title: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: met ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(met ? AppTheme.success : .secondary)
            Label(title, systemImage: icon)
                .font(.caption)
            Spacer()
        }
    }

    private func applyPreset(_ preset: DeadlinePreset) {
        guard preset != .custom else { return }
        deadline = Date().addingTimeInterval(preset.interval)
    }

    private func createBreadcrumb() {
        guard !atFreeLimit else {
            errorText = "Free limit reached. Complete a drop or unlock Pro."
            showError = true
            Haptics.error()
            return
        }
        guard let location = locationManager.lastLocation else {
            errorText = "Location unavailable. Try moving outdoors or refresh location."
            showError = true
            Haptics.error()
            return
        }
        guard let photoData else {
            errorText = "A photo is required so you can match it on return."
            showError = true
            Haptics.error()
            return
        }

        isSaving = true
        defer { isSaving = false }

        do {
            _ = try store.addBreadcrumb(
                title: trimmedTitle,
                note: note.isEmpty ? nil : note,
                location: location.coordinate,
                beforePhoto: photoData,
                deadline: deadline
            )
            Haptics.success()
            dismiss()
        } catch {
            errorText = error.localizedDescription
            showError = true
            Haptics.error()
        }
    }
}

private enum DeadlinePreset: String, CaseIterable, Identifiable {
    case hour
    case fourHours
    case day
    case threeDays
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hour: "1h"
        case .fourHours: "4h"
        case .day: "24h"
        case .threeDays: "3d"
        case .custom: "Custom"
        }
    }

    var interval: TimeInterval {
        switch self {
        case .hour: 3600
        case .fourHours: 14_400
        case .day: 86_400
        case .threeDays: 259_200
        case .custom: 0
        }
    }
}
