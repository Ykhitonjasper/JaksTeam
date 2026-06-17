import Foundation

struct DailyRecord: Identifiable, Hashable, Sendable {
    let id: Date
    let date: Date
    let returnedCount: Int
    let missedCount: Int
}

struct UserStats: Hashable, Sendable {
    var totalCreated: Int
    var totalReturned: Int
    var totalMissed: Int
    var currentStreak: Int
    var longestStreak: Int
    var dailyHistory: [DailyRecord]

    var accuracyPercentage: Double {
        let completed = totalReturned + totalMissed
        guard completed > 0 else { return 0 }
        return Double(totalReturned) / Double(completed) * 100
    }

    static let empty = UserStats(
        totalCreated: 0,
        totalReturned: 0,
        totalMissed: 0,
        currentStreak: 0,
        longestStreak: 0,
        dailyHistory: []
    )
}
