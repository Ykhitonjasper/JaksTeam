import UIKit
import SwiftUI
import SwiftData

enum ScreenshotDemoSeeder {
    static func seed(context: ModelContext, replaceExisting: Bool = false) throws {
        if replaceExisting {
            try context.delete(model: Crumb.self)
            try context.delete(model: FriendBet.self)
        }

        let photoA = placeholderImage(hex: "#B85C5C", label: "Drop")
        let photoB = placeholderImage(hex: "#8F4848", label: "Return")
        let photoC = placeholderImage(hex: "#C07870", label: "Spot")

        let urgent = makeCrumb(
            title: "Neon alley ramen",
            note: "Hidden door behind the red lantern — friends bet I'll be back.",
            lat: 37.7749,
            lon: -122.4194,
            hoursFromNow: 0.12,
            photo: photoA,
            bets: [
                ("Alex", .willReturn),
                ("Jordan", .willMiss)
            ]
        )

        let afternoon = makeCrumb(
            title: "Mission mural coffee",
            note: "Best flat white + wall art for check-in photo.",
            lat: 37.7599,
            lon: -122.4148,
            hoursFromNow: 3.5,
            photo: photoC,
            bets: [("Casey", .willReturn)]
        )

        let tomorrow = makeCrumb(
            title: "Embarcadero sunset pier",
            note: "Return before the ferry lights turn on.",
            lat: 37.7955,
            lon: -122.3937,
            hoursFromNow: 22,
            photo: photoB,
            bets: []
        )

        let returned1 = makeCompletedCrumb(
            title: "Rooftop garden view",
            note: "Made it with 12 minutes to spare.",
            lat: 37.7929,
            lon: -122.4029,
            daysAgo: 1,
            status: .returned,
            before: photoA,
            after: photoB,
            confidence: 0.91,
            similarity: 0.89,
            bets: [
                ("Taylor", .willReturn, .won),
                ("Sam", .willMiss, .lost)
            ]
        )

        let returned2 = makeCompletedCrumb(
            title: "Bookstore reading nook",
            note: "Perfect quiet corner — photo match confirmed.",
            lat: 37.7699,
            lon: -122.4469,
            daysAgo: 3,
            status: .returned,
            before: photoC,
            after: photoC,
            confidence: 0.84,
            similarity: 0.92,
            bets: [("Alex", .willReturn, .won)]
        )

        let returned3 = makeCompletedCrumb(
            title: "Park hill lookout",
            note: "Morning run finish line.",
            lat: 37.8024,
            lon: -122.4058,
            daysAgo: 5,
            status: .returned,
            before: photoB,
            after: photoA,
            confidence: 0.78,
            similarity: 0.81,
            bets: []
        )

        let missed1 = makeCompletedCrumb(
            title: "Late-night bakery",
            note: "Closed early — missed the window.",
            lat: 37.7813,
            lon: -122.4112,
            daysAgo: 2,
            status: .missed,
            before: photoA,
            after: nil,
            confidence: nil,
            similarity: nil,
            bets: [
                ("Jordan", .willMiss, .won),
                ("Casey", .willReturn, .lost)
            ]
        )

        let missed2 = makeCompletedCrumb(
            title: "Gallery side street",
            note: "Rain storm — couldn't get back.",
            lat: 37.7870,
            lon: -122.4312,
            daysAgo: 6,
            status: .missed,
            before: photoC,
            after: nil,
            confidence: nil,
            similarity: nil,
            bets: [("Taylor", .willReturn, .lost)]
        )

        let returned4 = makeCompletedCrumb(
            title: "Ferry building steps",
            note: "Classic return shot for the archive.",
            lat: 37.7956,
            lon: -122.3933,
            daysAgo: 8,
            status: .returned,
            before: photoB,
            after: photoB,
            confidence: 0.95,
            similarity: 0.94,
            bets: [("Sam", .willReturn, .won), ("Alex", .willReturn, .won)]
        )

        let all = [urgent, afternoon, tomorrow, returned1, returned2, returned3, missed1, missed2, returned4]

        for crumb in all {
            context.insert(crumb)
            for bet in crumb.friendBets {
                context.insert(bet)
            }
        }

        try context.save()
    }

    private static func makeCrumb(
        title: String,
        note: String,
        lat: Double,
        lon: Double,
        hoursFromNow: Double,
        photo: Data?,
        bets: [(String, BetPrediction)]
    ) -> Crumb {
        let crumb = Crumb(
            title: title,
            subtitle: note,
            latitude: lat,
            longitude: lon,
            timestamp: .now.addingTimeInterval(-3600),
            photoData: photo,
            deadline: .now.addingTimeInterval(hoursFromNow * 3600)
        )
        crumb.friendBets = bets.map { name, prediction in
            FriendBet(bettorName: name, prediction: prediction, crumb: crumb)
        }
        return crumb
    }

    private static func makeCompletedCrumb(
        title: String,
        note: String,
        lat: Double,
        lon: Double,
        daysAgo: Int,
        status: CrumbStatus,
        before: Data?,
        after: Data?,
        confidence: Double?,
        similarity: Double?,
        bets: [(String, BetPrediction, BetResult)]
    ) -> Crumb {
        let checkIn = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
        let deadline = checkIn.addingTimeInterval(status == .returned ? 3600 : -600)
        let crumb = Crumb(
            title: title,
            subtitle: note,
            latitude: lat,
            longitude: lon,
            timestamp: checkIn.addingTimeInterval(-7200),
            photoData: before,
            deadline: deadline,
            status: status,
            afterPhotoData: after,
            checkInDate: status == .returned ? checkIn : nil,
            locationConfidence: confidence,
            photoSimilarity: similarity
        )
        crumb.friendBets = bets.map { name, prediction, result in
            let bet = FriendBet(bettorName: name, prediction: prediction, crumb: crumb)
            if result != .pending {
                let actual: BetPrediction = result == .won ? prediction : (prediction == .willReturn ? .willMiss : .willReturn)
                bet.settle(actual: actual)
            }
            return bet
        }
        return crumb
    }

    private static func placeholderImage(hex: String, label: String) -> Data? {
        let size = CGSize(width: 480, height: 360)
        let renderer = UIGraphicsImageRenderer(size: size)
        let color = UIColor(Color(hex: hex))
        let image = renderer.image { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 28, weight: .semibold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.9)
            ]
            let text = label as NSString
            let textSize = text.size(withAttributes: attrs)
            let point = CGPoint(
                x: (size.width - textSize.width) / 2,
                y: (size.height - textSize.height) / 2
            )
            text.draw(at: point, withAttributes: attrs)
        }
        return image.jpegData(compressionQuality: 0.85)
    }
}
