import ActivityKit
import Foundation

struct BreadcrumbCountdownAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var deadline: Date
        var friendBetCount: Int
        var isUrgent: Bool
    }

    var crumbID: UUID
}
