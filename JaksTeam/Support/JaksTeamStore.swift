import Foundation
import SwiftData
import CoreLocation

struct PhotoComparisonResult: Sendable {
    let similarity: Double
    let isMatch: Bool
}

@MainActor
final class JaksTeamStore: ObservableObject {
    @Published private(set) var crumbs: [Crumb] = []
    @Published private(set) var userStats: UserStats = .empty
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let statsEngine = StatsEngine()
    private var modelContext: ModelContext?

    var activeCrumbs: [Crumb] {
        crumbs.filter { $0.status == .active }
    }

    var completedCrumbs: [Crumb] {
        crumbs.filter { $0.status.isCompleted }
            .sorted { ($0.checkInDate ?? $0.deadline) > ($1.checkInDate ?? $1.deadline) }
    }

    func bind(context: ModelContext) {
        modelContext = context
        load()
    }

    func load() {
        guard let modelContext else { return }
        isLoading = true
        defer { isLoading = false }

        let descriptor = FetchDescriptor<Crumb>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )

        do {
            crumbs = try modelContext.fetch(descriptor)
            checkExpiredCrumbs()
            recomputeStats()
        } catch {
            errorMessage = "Couldn't load"
        }
    }

    func canCreateBreadcrumb(isProUnlocked: Bool, freeLimit: Int = 3) -> Bool {
        isProUnlocked || activeCrumbs.count < freeLimit
    }

    @discardableResult
    func addBreadcrumb(
        title: String,
        note: String?,
        location: CLLocationCoordinate2D,
        beforePhoto: Data?,
        deadline: Date
    ) throws -> Crumb {
        guard let modelContext else { throw StoreError.missingContext }

        let crumb = Crumb(
            title: title,
            subtitle: note,
            latitude: location.latitude,
            longitude: location.longitude,
            photoData: beforePhoto,
            deadline: deadline
        )
        modelContext.insert(crumb)
        try modelContext.save()
        load()
        return crumb
    }

    func deleteBreadcrumb(_ crumb: Crumb) throws {
        guard let modelContext else { throw StoreError.missingContext }
        modelContext.delete(crumb)
        try modelContext.save()
        load()
    }

    func completeBreadcrumb(
        _ crumb: Crumb,
        afterPhoto: Data?,
        confidence: Double?,
        comparison: PhotoComparisonResult
    ) throws {
        crumb.applyReturn(
            afterPhoto: afterPhoto,
            confidence: confidence,
            similarity: comparison.similarity
        )
        settleBets(for: crumb)
        try persist()
    }

    func markExpired(_ crumb: Crumb) throws {
        guard crumb.status == .active else { return }
        crumb.status = .missed
        settleBets(for: crumb)
        try persist()
    }

    func checkExpiredCrumbs() {
        guard let modelContext else { return }
        var didChange = false
        for crumb in crumbs where crumb.isExpired {
            crumb.status = .missed
            settleBets(for: crumb)
            didChange = true
        }
        if didChange {
            try? modelContext.save()
            recomputeStats()
        }
    }

    func addFriendBet(
        to crumb: Crumb,
        bettorName: String,
        prediction: BetPrediction
    ) throws {
        guard let modelContext else { throw StoreError.missingContext }
        let bet = FriendBet(bettorName: bettorName, prediction: prediction, crumb: crumb)
        crumb.friendBets.append(bet)
        modelContext.insert(bet)
        try modelContext.save()
        load()
    }

    func deleteFriendBet(_ bet: FriendBet) throws {
        guard let modelContext else { throw StoreError.missingContext }
        modelContext.delete(bet)
        try modelContext.save()
        load()
    }

    func settleBets(for crumb: Crumb) {
        let actual: BetPrediction = crumb.status == .returned ? .willReturn : .willMiss
        for bet in crumb.friendBets where !bet.isSettled {
            bet.settle(actual: actual)
        }
    }

    func recomputeStats() {
        userStats = statsEngine.computeStats(from: crumbs)
    }

    func persist() throws {
        guard let modelContext else { throw StoreError.missingContext }
        try modelContext.save()
        load()
    }

    func deleteAllData() throws {
        guard let modelContext else { throw StoreError.missingContext }
        try modelContext.delete(model: Crumb.self)
        try modelContext.delete(model: FriendBet.self)
        try modelContext.save()
        load()
    }

    func loadScreenshotDemoData(replaceExisting: Bool = true) throws {
        guard let modelContext else { throw StoreError.missingContext }
        try ScreenshotDemoSeeder.seed(context: modelContext, replaceExisting: replaceExisting)
        load()
    }

    static func comparePhotos(before: Data?, after: Data?, userMarkedMatch: Bool) -> PhotoComparisonResult {
        let similarity = PhotoComparisonEngine.similarity(before: before, after: after)
        let isMatch = userMarkedMatch || similarity >= 0.72
        return PhotoComparisonResult(similarity: isMatch ? max(similarity, 0.85) : min(similarity, 0.4), isMatch: isMatch)
    }

    enum StoreError: LocalizedError {
        case missingContext

        var errorDescription: String? {
            switch self {
            case .missingContext: "Storage is unavailable."
            }
        }
    }
}
