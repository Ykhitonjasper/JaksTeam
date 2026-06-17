import Foundation

enum JaksTeamMocks {
    static func sampleCrumbs() -> [Crumb] {
        let active = Crumb(
            title: "Hidden ramen spot",
            subtitle: "Alley behind the station",
            latitude: 35.6812,
            longitude: 139.7671,
            photoData: nil,
            deadline: .now.addingTimeInterval(7200)
        )

        let returned = Crumb(
            title: "Rooftop view",
            latitude: 35.6586,
            longitude: 139.7454,
            timestamp: .now.addingTimeInterval(-86_400),
            deadline: .now.addingTimeInterval(-43_200),
            status: .returned,
            checkInDate: .now.addingTimeInterval(-50_000),
            locationConfidence: 0.92,
            photoSimilarity: 0.88
        )

        let missed = Crumb(
            title: "Bookstore cafe",
            latitude: 35.6900,
            longitude: 139.7000,
            timestamp: .now.addingTimeInterval(-172_800),
            deadline: .now.addingTimeInterval(-100_000),
            status: .missed
        )

        let bet = FriendBet(bettorName: "Alex", prediction: .willReturn, crumb: active)
        active.friendBets = [bet]

        return [active, returned, missed]
    }

    static func sampleStats() -> UserStats {
        UserStats(
            totalCreated: 12,
            totalReturned: 8,
            totalMissed: 2,
            currentStreak: 3,
            longestStreak: 5,
            dailyHistory: (0..<7).map { offset in
                DailyRecord(
                    id: Calendar.current.date(byAdding: .day, value: -offset, to: .now)!,
                    date: Calendar.current.date(byAdding: .day, value: -offset, to: .now)!,
                    returnedCount: Int.random(in: 0...2),
                    missedCount: Int.random(in: 0...1)
                )
            }.reversed()
        )
    }
}
