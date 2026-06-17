import Foundation

struct StatsEngine {
    func computeStats(from crumbs: [Crumb]) -> UserStats {
        let completed = crumbs.filter { $0.status.isCompleted }
        let returned = completed.filter { $0.status == .returned }
        let missed = completed.filter { $0.status == .missed }

        let dailyHistory = computeDailyHistory(from: completed)
        let currentStreak = computeCurrentStreak(from: completed)
        let longestStreak = computeLongestStreak(from: completed)

        return UserStats(
            totalCreated: crumbs.count,
            totalReturned: returned.count,
            totalMissed: missed.count,
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            dailyHistory: dailyHistory
        )
    }

    private func computeDailyHistory(from crumbs: [Crumb]) -> [DailyRecord] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<30).compactMap { offset -> DailyRecord? in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            let dayCrumbs = crumbs.filter {
                let eventDate = $0.checkInDate ?? $0.deadline
                return eventDate >= day && eventDate < nextDay
            }
            return DailyRecord(
                id: day,
                date: day,
                returnedCount: dayCrumbs.filter { $0.status == .returned }.count,
                missedCount: dayCrumbs.filter { $0.status == .missed }.count
            )
        }
        .reversed()
    }

    private func computeCurrentStreak(from crumbs: [Crumb]) -> Int {
        let sorted = crumbs
            .filter { $0.status == .returned }
            .sorted { ($0.checkInDate ?? $0.deadline) > ($1.checkInDate ?? $1.deadline) }

        var streak = 0
        for crumb in sorted {
            guard let checkIn = crumb.checkInDate, checkIn <= crumb.deadline else { break }
            streak += 1
        }
        return streak
    }

    private func computeLongestStreak(from crumbs: [Crumb]) -> Int {
        let sorted = crumbs
            .filter { $0.status.isCompleted }
            .sorted { ($0.checkInDate ?? $0.deadline) < ($1.checkInDate ?? $1.deadline) }

        var maxStreak = 0
        var current = 0
        for crumb in sorted {
            if crumb.status == .returned,
               let checkIn = crumb.checkInDate,
               checkIn <= crumb.deadline {
                current += 1
                maxStreak = max(maxStreak, current)
            } else {
                current = 0
            }
        }
        return maxStreak
    }
}
