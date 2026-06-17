import SwiftUI

struct ActiveCasesScreen: View {
    @EnvironmentObject private var store: JaksTeamStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var liveActivityManager: LiveActivityManager

    @State private var showDropCreation = false
    @State private var crumbToDelete: Crumb?
    @State private var showDeleteConfirm = false
    @State private var detailCrumb: Crumb?
    @State private var betsCrumb: Crumb?
    @State private var showErrorAlert = false

    var body: some View {
        ZStack {
            ScreenBackdrop()

            Group {
                if store.isLoading {
                    loadingState
                } else if let error = store.errorMessage {
                    errorState(message: error)
                } else if store.activeCrumbs.isEmpty {
                    emptyState
                } else {
                    activeList
                }
            }
        }
        .navigationTitle("Active")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Haptics.tap()
                    showDropCreation = true
                } label: {
                    Label("New Drop", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showDropCreation) {
            DropCreationScreen()
        }
        .sheet(item: $detailCrumb) { crumb in
            NavigationStack {
                BreadcrumbDetailScreen(crumb: crumb)
            }
        }
        .sheet(item: $betsCrumb) { crumb in
            NavigationStack {
                FriendBetsScreen(crumb: crumb)
            }
        }
        .confirmationDialog(
            "Delete breadcrumb?",
            isPresented: $showDeleteConfirm,
            presenting: crumbToDelete
        ) { crumb in
            Button("Delete", role: .destructive) {
                try? store.deleteBreadcrumb(crumb)
                Haptics.warning()
            }
            Button("Cancel", role: .cancel) {}
        } message: { crumb in
            Text("'\(crumb.title)' will be removed and its notifications cancelled.")
        }
        .onChange(of: store.errorMessage) { _, message in
            showErrorAlert = message != nil
        }
        .alert("Couldn't load", isPresented: $showErrorAlert) {
            Button("OK") { store.errorMessage = nil }
            Button("Retry") { store.load() }
        } message: {
            Text(store.errorMessage ?? "Unknown error")
        }
    }

    private var loadingState: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Loading…")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityLabel("Loading active breadcrumbs")
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.warning)
            Text("Couldn't load")
                .font(.title3.bold())
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("Retry") {
                store.load()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            GlassCard {
                VStack(spacing: 16) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .symbolEffect(.pulse)

                    Text("No active breadcrumbs")
                        .font(.title2.bold())

                    Text("Drop a breadcrumb at a place you want to come back to. Set a deadline, snap a photo, and return before time runs out.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)

            Button("Drop your first breadcrumb") {
                Haptics.tap()
                showDropCreation = true
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 40)

            Button("Load demo data for screenshots") {
                Haptics.tap()
                loadDemoData()
            }
            .buttonStyle(.bordered)
            .padding(.horizontal, 40)

            if !storeManager.isProUnlocked {
                Text("Unlock Pro for unlimited drops")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical)
    }

    private var activeList: some View {
        List {
            purposeSection
            headerSection
            crumbsSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .refreshable {
            store.load()
        }
    }

    private var purposeSection: some View {
        Section {
            AppPurposeCard()
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        }
    }

    private var headerSection: some View {
        Section {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("\(store.activeCrumbs.count) of \(storeManager.isProUnlocked ? "∞" : "\(storeManager.activeBreadcrumbsLimit)") active drops", systemImage: "tray.full")
                            .font(.subheadline.bold())
                        Spacer()
                        if liveActivityManager.areActivitiesEnabled, !store.activeCrumbs.isEmpty {
                            Label("Live", systemImage: "livephoto")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.warning)
                        }
                    }

                    if !storeManager.isProUnlocked,
                       store.activeCrumbs.count >= storeManager.activeBreadcrumbsLimit {
                        Text("Unlock Pro for unlimited drops")
                            .font(.caption)
                            .foregroundStyle(AppTheme.warning)
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private var crumbsSection: some View {
        Section {
            ForEach(store.activeCrumbs) { crumb in
                NavigationLink {
                    CheckInScreen(crumb: crumb)
                } label: {
                    ActiveCrumbRow(crumb: crumb)
                }
                .swipeActions(edge: .leading) {
                    Button {
                        betsCrumb = crumb
                    } label: {
                        Label("Bets", systemImage: "person.2")
                    }
                    .tint(AppTheme.brand)
                }
                .swipeActions(edge: .trailing) {
                    Button {
                        detailCrumb = crumb
                    } label: {
                        Label("Details", systemImage: "info.circle")
                    }
                    .tint(AppTheme.urgent)

                    Button(role: .destructive) {
                        crumbToDelete = crumb
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
    }

    private func loadDemoData() {
        do {
            try store.loadScreenshotDemoData(replaceExisting: true)
            Haptics.success()
        } catch {
            Haptics.error()
        }
    }
}

private struct ActiveCrumbRow: View {
    let crumb: Crumb

    private var isUrgent: Bool {
        crumb.timeRemaining < 900
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                AsyncImageRenderer(data: crumb.beforePhotoData, height: 58)
                    .frame(width: 58)
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(isUrgent ? AppTheme.urgent.opacity(0.6) : Color.clear, lineWidth: 2)
                    }

                if isUrgent {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(AppTheme.urgent)
                        .background(Circle().fill(.background))
                        .offset(x: 4, y: 4)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(crumb.title)
                        .font(.headline)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    CountdownTimer(deadline: crumb.deadline)
                        .foregroundStyle(isUrgent ? AppTheme.urgent : .secondary)
                }

                if let note = crumb.note {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 12) {
                    Label("Check in", systemImage: "arrow.counterclockwise")
                        .font(.caption)
                        .foregroundStyle(.tint)

                    if crumb.friendBetCount > 0 {
                        Text("\(crumb.friendBetCount) friend bets")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    DeadlineProgressRing(deadline: crumb.deadline, createdAt: crumb.timestamp)
                        .frame(width: 28, height: 28)
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(crumb.title), \(isUrgent ? "urgent" : "active"), \(crumb.friendBetCount) friend bets")
    }
}

private struct DeadlineProgressRing: View {
    let deadline: Date
    let createdAt: Date

    private var progress: Double {
        let total = max(deadline.timeIntervalSince(createdAt), 1)
        let remaining = max(0, deadline.timeIntervalSinceNow)
        return min(1, max(0, remaining / total))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.2), lineWidth: 3)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(progress < 0.15 ? AppTheme.urgent : AppTheme.warning, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}
