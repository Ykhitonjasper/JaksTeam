import SwiftUI
import CoreLocation
import MapKit

struct CheckInScreen: View {
    @EnvironmentObject private var store: JaksTeamStore
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var settingsStore: SettingsStore
    @Environment(\.dismiss) private var dismiss

    @Bindable var crumb: Crumb

    @State private var afterPhotoData: Data?
    @State private var showCamera = false
    @State private var userMarkedMatch: Bool?
    @State private var didComplete = false
    @State private var isVerifying = false
    @State private var showVerifyError = false

    private var isUrgent: Bool {
        crumb.timeRemaining < 900
    }

    private var distanceMeters: CLLocationDistance? {
        locationManager.distance(to: crumb)
    }

    private var locationConfidence: Double? {
        guard let distance = distanceMeters else { return nil }
        let radius = locationManager.computeRadius(requested: settingsStore.geofenceRadius)
        return max(0, min(1, 1 - distance / max(radius, 50)))
    }

    private var inGeofence: Bool {
        locationManager.isInGeofence(for: crumb, radius: settingsStore.geofenceRadius)
    }

    private var comparisonPreview: PhotoComparisonResult? {
        guard let userMarkedMatch, afterPhotoData != nil else { return nil }
        return JaksTeamStore.comparePhotos(
            before: crumb.beforePhotoData,
            after: afterPhotoData,
            userMarkedMatch: userMarkedMatch
        )
    }

    private var currentStep: CheckInStep {
        if afterPhotoData == nil { return .photo }
        if userMarkedMatch == nil { return .compare }
        return .verify
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerCard
                progressCard
                returnPhotoSection
                comparisonSection
                locationCard
                if crumb.friendBetCount > 0 {
                    friendBetsCard
                }
                verifyButton
            }
            .padding()
        }
        .background { ScreenBackdrop() }
        .navigationTitle("Check in")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if userMarkedMatch != nil, afterPhotoData != nil {
                    Button("Verify return") {
                        completeCheckIn(markedMatch: userMarkedMatch ?? false)
                    }
                    .disabled(isVerifying)
                }
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker { data in
                afterPhotoData = data
                userMarkedMatch = nil
                Haptics.success()
            }
        }
        .alert(resultTitle, isPresented: $didComplete) {
            Button("Done") { dismiss() }
        } message: {
            Text(resultMessage)
        }
        .alert("Couldn't verify", isPresented: $showVerifyError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong saving your check-in. Try again.")
        }
        .onAppear {
            locationManager.startMonitoring()
        }
    }

    private var headerCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(crumb.title)
                            .font(.title2.bold())
                        if let note = crumb.note {
                            Text(note)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        CountdownTimer(deadline: crumb.deadline)
                            .font(.subheadline.monospacedDigit().bold())
                            .foregroundStyle(isUrgent ? AppTheme.urgent : .primary)
                        if isUrgent {
                            Text("Hurry")
                                .font(.caption2.bold())
                                .foregroundStyle(AppTheme.urgent)
                        }
                    }
                }

                Map(initialPosition: .region(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: crumb.latitude, longitude: crumb.longitude),
                    span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
                ))) {
                    Marker(crumb.title, coordinate: CLLocationCoordinate2D(latitude: crumb.latitude, longitude: crumb.longitude))
                    if let current = locationManager.lastLocation {
                        Marker("You", coordinate: current.coordinate)
                    }
                }
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .allowsHitTesting(false)
            }
        }
    }

    private var progressCard: some View {
        GlassCard {
            HStack(spacing: 0) {
                ForEach(CheckInStep.allCases, id: \.self) { step in
                    VStack(spacing: 6) {
                        Image(systemName: step.icon)
                            .foregroundStyle(step.rawValue <= currentStep.rawValue ? Color.accentColor : Color.secondary)
                        Text(step.title)
                            .font(.caption2)
                            .foregroundStyle(step.rawValue <= currentStep.rawValue ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)

                    if step != .verify {
                        Rectangle()
                            .fill(step.rawValue < currentStep.rawValue ? Color.accentColor : Color.secondary.opacity(0.3))
                            .frame(width: 24, height: 2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var returnPhotoSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Your return", systemImage: "camera.rotate")
                    .font(.headline)

                if let afterPhotoData {
                    AsyncImageRenderer(data: afterPhotoData, height: 180)
                    Button("Retake") {
                        Haptics.tap()
                        showCamera = true
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button {
                        Haptics.tap()
                        showCamera = true
                    } label: {
                        Label("Take return photo at the location", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!inGeofence && locationManager.lastLocation == nil)

                    if !inGeofence, let distance = distanceMeters {
                        Text("You're about \(Int(distance))m away — get closer for a better check-in.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.warning)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var comparisonSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Photo comparison", systemImage: "square.on.square")
                    .font(.headline)

                PhotoComparison(
                    beforeData: crumb.beforePhotoData,
                    afterData: afterPhotoData,
                    userMarkedMatch: $userMarkedMatch
                )

                if let preview = comparisonPreview {
                    HStack {
                        Image(systemName: preview.isMatch ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(preview.isMatch ? AppTheme.success : AppTheme.urgent)
                        Text(preview.isMatch ? "Match" : "Different")
                            .font(.caption.bold())
                        Spacer()
                        Text("Similarity \(Int(preview.similarity * 100))%")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else if afterPhotoData != nil {
                    Text("Tap Match or Different to compare with your original drop.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var locationCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Location confidence", systemImage: "location.circle")
                    .font(.headline)

                if let confidence = locationConfidence, let distance = distanceMeters {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(Int(confidence * 100))%")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(confidence >= 0.7 ? AppTheme.success : confidence >= 0.4 ? AppTheme.warning : AppTheme.urgent)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(Int(distance))m away")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Label(inGeofence ? "In zone" : "Outside zone", systemImage: inGeofence ? "checkmark.circle" : "xmark.circle")
                                .font(.caption2)
                                .foregroundStyle(inGeofence ? AppTheme.success : AppTheme.warning)
                        }
                    }

                    ProgressView(value: confidence)
                        .tint(confidence >= 0.7 ? AppTheme.success : AppTheme.warning)
                } else {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Waiting for GPS fix…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var friendBetsCard: some View {
        GlassCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Friend bets")
                        .font(.headline)
                    Text("\(crumb.friendBetCount) friends are watching")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                NavigationLink {
                    FriendBetsScreen(crumb: crumb)
                } label: {
                    Text("View")
                        .font(.caption.bold())
                }
                .buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder
    private var verifyButton: some View {
        if let userMarkedMatch, afterPhotoData != nil {
            Button {
                completeCheckIn(markedMatch: userMarkedMatch)
            } label: {
                Group {
                    if isVerifying {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Label("Verify return", systemImage: "checkmark.shield")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isVerifying)
        }
    }

    private var resultTitle: String {
        crumb.status == .returned ? "Returned in time" : "Missed the deadline"
    }

    private var resultMessage: String {
        if crumb.status == .returned {
            if let preview = comparisonPreview, preview.isMatch {
                return "Streak continues. Photo match confirmed."
            }
            return "Streak continues."
        }
        return "Better luck next time."
    }

    private func completeCheckIn(markedMatch: Bool) {
        guard let comparison = comparisonPreview ?? Optional(JaksTeamStore.comparePhotos(
            before: crumb.beforePhotoData,
            after: afterPhotoData,
            userMarkedMatch: markedMatch
        )) else { return }

        isVerifying = true
        defer { isVerifying = false }

        do {
            try store.completeBreadcrumb(
                crumb,
                afterPhoto: afterPhotoData,
                confidence: locationConfidence,
                comparison: comparison
            )
            didComplete = true
            Haptics.success()
        } catch {
            showVerifyError = true
            Haptics.error()
        }
    }
}

private enum CheckInStep: Int, CaseIterable {
    case photo = 1
    case compare = 2
    case verify = 3

    var title: String {
        switch self {
        case .photo: "Photo"
        case .compare: "Compare"
        case .verify: "Verify"
        }
    }

    var icon: String {
        switch self {
        case .photo: "camera"
        case .compare: "square.on.square"
        case .verify: "checkmark.shield"
        }
    }
}
