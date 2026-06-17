import SwiftUI

struct HistoryArchiveScreen: View {
    @EnvironmentObject private var store: JaksTeamStore

    @State private var searchText = ""
    @State private var filter: ArchiveFilter = .all
    @State private var sort: ArchiveSort = .newest
    @State private var showingExporter = false
    @State private var exportURL: URL?
    @State private var showExportError = false
    @State private var crumbToDelete: Crumb?
    @State private var showDeleteConfirm = false

    private var completedCrumbs: [Crumb] { store.completedCrumbs }

    private var filteredCrumbs: [Crumb] {
        var crumbs = completedCrumbs
        switch filter {
        case .all: break
        case .returned: crumbs = crumbs.filter { $0.status == .returned }
        case .missed: crumbs = crumbs.filter { $0.status == .missed }
        }
        if !searchText.isEmpty {
            crumbs = crumbs.filter {
                $0.title.localizedCaseInsensitiveContains(searchText)
                    || ($0.note?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        switch sort {
        case .newest:
            crumbs.sort { ($0.checkInDate ?? $0.deadline) > ($1.checkInDate ?? $1.deadline) }
        case .oldest:
            crumbs.sort { ($0.checkInDate ?? $0.deadline) < ($1.checkInDate ?? $1.deadline) }
        case .title:
            crumbs.sort { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        }
        return crumbs
    }

    private var returnedCount: Int {
        completedCrumbs.filter { $0.status == .returned }.count
    }

    private var missedCount: Int {
        completedCrumbs.filter { $0.status == .missed }.count
    }

    var body: some View {
        ZStack {
            ScreenBackdrop()

            Group {
                if store.isLoading, completedCrumbs.isEmpty {
                    loadingState
                } else if let error = store.errorMessage, completedCrumbs.isEmpty {
                    errorState(message: error)
                } else if completedCrumbs.isEmpty {
                    emptyState
                } else {
                    archiveList
                }
            }
        }
        .navigationTitle("Archive")
        .searchable(text: $searchText, prompt: "Search crumbs")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    exportArchive()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .disabled(completedCrumbs.isEmpty)
            }
        }
        .sheet(isPresented: $showingExporter) {
            if let url = exportURL {
                ShareSheet(items: [url])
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
            Text("'\(crumb.title)' will be removed from your archive.")
        }
        .alert("Couldn't export", isPresented: $showExportError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try again in a moment.")
        }
    }

    private var loadingState: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Loading archive…")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityLabel("Loading archive")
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
                    Image(systemName: "archivebox")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .symbolEffect(.pulse)

                    Text("No completed breadcrumbs yet")
                        .font(.title2.bold())

                    Text("Return to your drops to build your archive")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical)
    }

    private var archiveList: some View {
        List {
            summarySection
            controlsSection
            crumbsSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .refreshable {
            store.load()
        }
    }

    private var summarySection: some View {
        Section {
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label("\(completedCrumbs.count) completed", systemImage: "archivebox.fill")
                            .font(.subheadline.bold())
                        Spacer()
                        if store.userStats.currentStreak > 0 {
                            Label("\(store.userStats.currentStreak) streak", systemImage: "flame.fill")
                                .font(.caption.bold())
                                .foregroundStyle(AppTheme.warning)
                        }
                    }

                    HStack(spacing: 10) {
                        summaryPill(title: "Returned", value: returnedCount, color: AppTheme.success)
                        summaryPill(title: "Missed", value: missedCount, color: AppTheme.urgent)
                        summaryPill(
                            title: "Accuracy",
                            value: "\(Int(store.userStats.accuracyPercentage))%",
                            color: .accentColor
                        )
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private var controlsSection: some View {
        Section {
            Picker("Filter", selection: $filter) {
                ForEach(ArchiveFilter.allCases, id: \.self) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            .onChange(of: filter) { _, _ in Haptics.tap() }

            Picker("Sort", selection: $sort) {
                ForEach(ArchiveSort.allCases, id: \.self) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.menu)
            .listRowBackground(Color.clear)
        }
    }

    private var crumbsSection: some View {
        Section {
            if filteredCrumbs.isEmpty {
                filterEmptyState
            } else {
                ForEach(filteredCrumbs) { crumb in
                    NavigationLink {
                        BreadcrumbDetailScreen(crumb: crumb)
                    } label: {
                        ArchiveCrumbRow(crumb: crumb)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            crumbToDelete = crumb
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            Text("\(filteredCrumbs.count) crumb\(filteredCrumbs.count == 1 ? "" : "s")")
        }
    }

    private var filterEmptyState: some View {
        GlassCard {
            VStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                Text("No crumbs match your filter")
                    .font(.subheadline.bold())
                if !searchText.isEmpty {
                    Text("Try a different search or clear filters")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }

    private func summaryPill(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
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

    private func summaryPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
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

    private func exportArchive() {
        Haptics.tap()
        let crumbsToExport = filteredCrumbs.isEmpty ? completedCrumbs : filteredCrumbs
        guard let url = JaksTeamExporter.exportPDF(crumbs: crumbsToExport) else {
            showExportError = true
            Haptics.error()
            return
        }
        exportURL = url
        showingExporter = true
    }
}

private struct ArchiveCrumbRow: View {
    let crumb: Crumb

    private var completedDate: Date {
        crumb.checkInDate ?? crumb.deadline
    }

    private var photoMatched: Bool? {
        crumb.photoSimilarity.map { $0 >= 0.72 }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                AsyncImageRenderer(
                    data: crumb.afterPhotoData ?? crumb.beforePhotoData,
                    height: 58
                )
                .frame(width: 58)
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(crumb.status.color.opacity(0.5), lineWidth: 2)
                }

                Image(systemName: crumb.status == .returned ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(crumb.status.color)
                    .background(Circle().fill(.background))
                    .offset(x: 4, y: 4)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(crumb.title)
                        .font(.headline)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(crumb.status.displayName)
                        .font(.caption2.bold())
                        .foregroundStyle(crumb.status.color)
                }

                if let note = crumb.note {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 10) {
                    Label(completedDate.relativeDescription(), systemImage: "clock")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    if let matched = photoMatched {
                        Label(matched ? "Match" : "Different", systemImage: matched ? "checkmark.circle" : "xmark.circle")
                            .font(.caption2)
                            .foregroundStyle(matched ? AppTheme.success : AppTheme.urgent)
                    }

                    if crumb.friendBetCount > 0 {
                        Label("\(crumb.friendBetCount)", systemImage: "person.2")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(crumb.title), \(crumb.status.displayName), \(completedDate.relativeDescription())")
    }
}

private enum ArchiveFilter: CaseIterable {
    case all
    case returned
    case missed

    var title: String {
        switch self {
        case .all: "All"
        case .returned: "Returned"
        case .missed: "Missed"
        }
    }
}

private enum ArchiveSort: CaseIterable {
    case newest
    case oldest
    case title

    var title: String {
        switch self {
        case .newest: "Newest first"
        case .oldest: "Oldest first"
        case .title: "Title A–Z"
        }
    }
}
