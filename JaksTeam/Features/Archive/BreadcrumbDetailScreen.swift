import SwiftUI
import MapKit
import SwiftData

struct BreadcrumbDetailScreen: View {
    @EnvironmentObject private var store: JaksTeamStore
    @Environment(\.dismiss) private var dismiss
    @Bindable var crumb: Crumb

    @State private var showDeleteConfirm = false
    @State private var showShareSheet = false

    private var isUrgent: Bool {
        crumb.isActive && crumb.timeRemaining < 900
    }

    private var photoMatched: Bool? {
        crumb.photoSimilarity.map { $0 >= 0.72 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                mapSection
                headerSection
                if crumb.isActive || crumb.status.isCompleted {
                    timelineSection
                }
                if crumb.status.isCompleted {
                    verificationSection
                }
                if crumb.beforePhotoData != nil || crumb.afterPhotoData != nil {
                    photoSection
                }
                if !crumb.friendBets.isEmpty {
                    betsSection
                }
                actionsSection
            }
            .padding()
        }
        .background { ScreenBackdrop() }
        .navigationTitle(crumb.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Haptics.tap()
                    showShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [shareText])
        }
        .confirmationDialog("Delete breadcrumb?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                deleteCrumb()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the breadcrumb and its photos permanently.")
        }
    }

    private var mapSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: crumb.latitude, longitude: crumb.longitude),
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                ))) {
                    Marker(crumb.title, coordinate: CLLocationCoordinate2D(latitude: crumb.latitude, longitude: crumb.longitude))
                }
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .allowsHitTesting(false)

                HStack {
                    Label(coordinateText, systemImage: "mappin.and.ellipse")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Link(destination: mapsURL) {
                        Label("Maps", systemImage: "arrow.up.right")
                            .font(.caption.bold())
                    }
                }
            }
        }
    }

    private var headerSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(crumb.title)
                            .font(.title2.bold())
                        if let note = crumb.note, !note.isEmpty {
                            Text(note)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    statusBadge
                }

                if crumb.isActive {
                    HStack {
                        Label("Deadline", systemImage: "clock")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        CountdownTimer(deadline: crumb.deadline)
                            .font(.subheadline.monospacedDigit().bold())
                            .foregroundStyle(isUrgent ? AppTheme.urgent : .primary)
                    }
                    if isUrgent {
                        Label("Less than 15 minutes left", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                                .foregroundStyle(AppTheme.urgent)
                    }
                } else {
                    resultBanner
                }
            }
        }
    }

    private var statusBadge: some View {
        Text(crumb.status.displayName)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(crumb.status.color.opacity(0.15))
            .foregroundStyle(crumb.status.color)
            .clipShape(Capsule())
    }

    @ViewBuilder
    private var resultBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: crumb.status == .returned ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(crumb.status.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(crumb.status == .returned ? "Returned in time" : "Missed the deadline")
                    .font(.subheadline.bold())
                if let checkIn = crumb.checkInDate {
                    Text(checkIn.relativeDescription())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(10)
        .background(crumb.status.color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var timelineSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Timeline", systemImage: "calendar")
                    .font(.headline)

                timelineRow(title: "Dropped", date: crumb.timestamp, icon: "arrow.down.circle")
                timelineRow(title: "Deadline", date: crumb.deadline, icon: "flag.checkered")
                if let checkIn = crumb.checkInDate {
                    timelineRow(title: "Check-in", date: checkIn, icon: "checkmark.circle")
                }
            }
        }
    }

    @ViewBuilder
    private var verificationSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Verification", systemImage: "checkmark.shield")
                    .font(.headline)

                HStack(spacing: 12) {
                    if let confidence = crumb.locationConfidence {
                        metricPill(
                            title: "Location",
                            value: "\(Int(confidence * 100))%",
                            color: confidence >= 0.7 ? AppTheme.success : AppTheme.warning
                        )
                    }
                    if let similarity = crumb.photoSimilarity {
                        metricPill(
                            title: "Photo match",
                            value: "\(Int(similarity * 100))%",
                            color: similarity >= 0.72 ? AppTheme.success : AppTheme.urgent
                        )
                    }
                }
            }
        }
    }

    private var photoSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Before & after", systemImage: "photo.on.rectangle.angled")
                    .font(.headline)

                PhotoComparison(
                    beforeData: crumb.beforePhotoData,
                    afterData: crumb.afterPhotoData,
                    userMarkedMatch: .constant(photoMatched),
                    isInteractive: false
                )

                if let matched = photoMatched, let similarity = crumb.photoSimilarity {
                    HStack {
                        Image(systemName: matched ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(matched ? AppTheme.success : AppTheme.urgent)
                        Text("Photo match")
                            .font(.caption.bold())
                        Text(matched ? "Match" : "Different")
                            .font(.caption)
                            .foregroundStyle(matched ? AppTheme.success : AppTheme.urgent)
                        Spacer()
                        Text("\(Int(similarity * 100))% similar")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else if crumb.afterPhotoData == nil {
                    Text("No return photo yet")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var betsSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Friend bets", systemImage: "person.2")
                        .font(.headline)
                    Spacer()
                    Text("\(crumb.friendBets.count)")
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.quaternary)
                        .clipShape(Capsule())
                }

                ForEach(crumb.friendBets.prefix(3), id: \.id) { bet in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(bet.bettorName)
                                .font(.subheadline.bold())
                            Text("Predicted \(bet.prediction.displayName.lowercased())")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(bet.result.displayName)
                            .font(.caption.bold())
                            .foregroundStyle(betResultColor(bet.result))
                    }
                    if bet.id != crumb.friendBets.prefix(3).last?.id {
                        Divider()
                    }
                }

                if crumb.friendBets.count > 3 {
                    Text("+\(crumb.friendBets.count - 3) more")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                NavigationLink {
                    FriendBetsScreen(crumb: crumb)
                } label: {
                    Label("View all bets", systemImage: "chevron.right")
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder
    private var actionsSection: some View {
        if crumb.isActive {
            NavigationLink {
                CheckInScreen(crumb: crumb)
            } label: {
                Label("Check in", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .simultaneousGesture(TapGesture().onEnded { Haptics.tap() })
        }

        Button(role: .destructive) {
            Haptics.warning()
            showDeleteConfirm = true
        } label: {
            Label("Delete breadcrumb", systemImage: "trash")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
    }

    private func timelineRow(title: String, date: Date, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.tint)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(date.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline)
            }
            Spacer()
        }
    }

    private func metricPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func betResultColor(_ result: BetResult) -> Color {
        switch result {
        case .won: AppTheme.success
        case .lost: AppTheme.urgent
        case .pending: AppTheme.warning
        }
    }

    private var coordinateText: String {
        String(format: "%.5f, %.5f", crumb.latitude, crumb.longitude)
    }

    private var mapsURL: URL {
        URL(string: "maps://?ll=\(crumb.latitude),\(crumb.longitude)&q=\(crumb.title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? crumb.title)")!
    }

    private var shareText: String {
        var lines = [
            crumb.title,
            "Status: \(crumb.status.displayName)",
            "Dropped: \(crumb.timestamp.formatted(date: .abbreviated, time: .shortened))",
            "Deadline: \(crumb.deadline.formatted(date: .abbreviated, time: .shortened))"
        ]
        if let note = crumb.note, !note.isEmpty {
            lines.append("Note: \(note)")
        }
        if let similarity = crumb.photoSimilarity {
            lines.append("Photo match: \(Int(similarity * 100))%")
        }
        if crumb.friendBetCount > 0 {
            lines.append("Friend bets: \(crumb.friendBetCount)")
        }
        lines.append(coordinateText)
        return lines.joined(separator: "\n")
    }

    private func deleteCrumb() {
        try? store.deleteBreadcrumb(crumb)
        Haptics.warning()
        dismiss()
    }
}
