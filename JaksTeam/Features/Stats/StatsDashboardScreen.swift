import SwiftUI
import Charts

struct StatsDashboardScreen: View {
    @EnvironmentObject private var store: JaksTeamStore

    private var stats: UserStats { store.userStats }

    private var completedCrumbs: [Crumb] { store.completedCrumbs }

    private var averagePhotoMatch: Double? {
        let values = completedCrumbs.compactMap(\.photoSimilarity)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private var averageLocationConfidence: Double? {
        let values = completedCrumbs.compactMap(\.locationConfidence)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private var weekReturned: Int {
        stats.dailyHistory.suffix(7).map(\.returnedCount).reduce(0, +)
    }

    private var weekMissed: Int {
        stats.dailyHistory.suffix(7).map(\.missedCount).reduce(0, +)
    }

    private var hasChartActivity: Bool {
        stats.dailyHistory.contains { $0.returnedCount > 0 || $0.missedCount > 0 }
    }

    var body: some View {
        ZStack {
            ScreenBackdrop()

            Group {
                if store.isLoading, stats.totalCreated == 0 {
                    loadingState
                } else if let error = store.errorMessage, stats.totalCreated == 0 {
                    errorState(message: error)
                } else if stats.totalCreated == 0 {
                    emptyState
                } else {
                    statsContent
                }
            }
        }
        .navigationTitle("Stats")
    }

    private var loadingState: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Loading stats…")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityLabel("Loading stats")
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
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .symbolEffect(.pulse)

                    Text("No stats yet")
                        .font(.title2.bold())

                    Text("Drop and return a few breadcrumbs to start tracking your accuracy and streaks.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical)
    }

    private var statsContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                overviewCard
                accuracyCard
                totalsGrid
                weekSummaryCard
                trendChart
                if averagePhotoMatch != nil || averageLocationConfidence != nil {
                    verificationCard
                }
                streakRow
            }
            .padding()
        }
        .refreshable {
            store.load()
        }
    }

    private var overviewCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Your performance", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline)

                HStack(spacing: 10) {
                    overviewPill(title: "Active", value: "\(store.activeCrumbs.count)", color: AppTheme.warning)
                    overviewPill(title: "Completed", value: "\(stats.totalReturned + stats.totalMissed)", color: .accentColor)
                    overviewPill(title: "Created", value: "\(stats.totalCreated)", color: .secondary)
                }

                Text(accuracyMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var accuracyCard: some View {
        GlassCard {
            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: stats.accuracyPercentage / 100)
                        .stroke(accuracyColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(stats.accuracyPercentage))%")
                        .font(.title2.bold())
                }
                .frame(width: 88, height: 88)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Accuracy")
                        .font(.headline)
                    Text("return rate")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        Label("\(stats.totalReturned)", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.success)
                        Label("\(stats.totalMissed)", systemImage: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.urgent)
                    }
                }

                Spacer(minLength: 0)
            }
        }
    }

    private var totalsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(title: "Created", value: "\(stats.totalCreated)", icon: "mappin")
            StatCard(title: "Returned", value: "\(stats.totalReturned)", icon: "checkmark.circle")
            StatCard(title: "Missed", value: "\(stats.totalMissed)", icon: "xmark.circle")
            StatCard(title: "Completed", value: "\(stats.totalReturned + stats.totalMissed)", icon: "flag.checkered")
        }
    }

    private var weekSummaryCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("This week", systemImage: "calendar")
                    .font(.headline)

                HStack(spacing: 12) {
                    weekPill(title: "Returned", value: weekReturned, color: AppTheme.success)
                    weekPill(title: "Missed", value: weekMissed, color: AppTheme.urgent)
                    weekPill(
                        title: "Rate",
                        value: weekRateText,
                        color: .accentColor
                    )
                }
            }
        }
    }

    private var trendChart: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("30-day trend")
                        .font(.headline)
                    Spacer()
                    HStack(spacing: 12) {
                        legendDot(color: AppTheme.success, label: "Returned")
                        legendDot(color: AppTheme.urgent, label: "Missed")
                    }
                    .font(.caption2)
                }

                if hasChartActivity {
                    Chart(stats.dailyHistory) { record in
                        BarMark(
                            x: .value("Date", record.date, unit: .day),
                            y: .value("Returned", record.returnedCount)
                        )
                        .foregroundStyle(AppTheme.success)
                        BarMark(
                            x: .value("Date", record.date, unit: .day),
                            y: .value("Missed", record.missedCount)
                        )
                        .foregroundStyle(AppTheme.urgent)
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        }
                    }
                    .frame(height: 200)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "chart.bar.xaxis")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        Text("Complete a few breadcrumbs to see your trend")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 160)
                }
            }
        }
    }

    @ViewBuilder
    private var verificationCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("Verification averages", systemImage: "checkmark.shield")
                    .font(.headline)

                HStack(spacing: 12) {
                    if let photo = averagePhotoMatch {
                        verificationPill(
                            title: "Photo match",
                            value: "\(Int(photo * 100))%",
                            color: photo >= 0.72 ? AppTheme.success : AppTheme.warning
                        )
                    }
                    if let location = averageLocationConfidence {
                        verificationPill(
                            title: "Location",
                            value: "\(Int(location * 100))%",
                            color: location >= 0.7 ? AppTheme.success : AppTheme.warning
                        )
                    }
                }
            }
        }
    }

    private var streakRow: some View {
        HStack(spacing: 16) {
            streakCard(
                title: "Current streak",
                value: stats.currentStreak,
                icon: "flame.fill",
                highlight: stats.currentStreak > 0
            )
            streakCard(
                title: "Best streak",
                value: stats.longestStreak,
                icon: "trophy.fill",
                highlight: stats.longestStreak > 0 && stats.longestStreak == stats.currentStreak
            )
        }
    }

    private func overviewPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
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

    private func weekPill(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title3.bold())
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

    private func weekPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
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

    private func verificationPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.title2.bold())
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

    private func streakCard(title: String, value: Int, icon: String, highlight: Bool) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(highlight ? AppTheme.warning : Color.accentColor)
                .symbolEffect(.bounce, value: highlight)

            Text("\(value)")
                .font(.title.bold())

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay {
            if highlight {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(AppTheme.warning.opacity(0.4), lineWidth: 1)
            }
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .foregroundStyle(.secondary)
        }
    }

    private var accuracyColor: Color {
        switch stats.accuracyPercentage {
        case 80...: AppTheme.success
        case 50..<80: AppTheme.warning
        default: AppTheme.urgent
        }
    }

    private var accuracyMessage: String {
        switch stats.accuracyPercentage {
        case 80...: "Excellent return rate — keep it up."
        case 50..<80: "Solid progress — build your streak."
        default: "Every return counts — you've got this."
        }
    }

    private var weekRateText: String {
        let total = weekReturned + weekMissed
        guard total > 0 else { return "—" }
        return "\(Int(Double(weekReturned) / Double(total) * 100))%"
    }
}
