import Foundation
import SwiftData

@Model
final class Crumb {
    var id: UUID
    var title: String
    var subtitle: String?
    var latitude: Double
    var longitude: Double
    var timestamp: Date
    var photoData: Data?
    var isReturned: Bool
    var returnedAt: Date?

    var deadline: Date
    var statusRaw: String
    var afterPhotoData: Data?
    var checkInDate: Date?
    var locationConfidence: Double?
    var photoSimilarity: Double?

    @Relationship(deleteRule: .cascade, inverse: \FriendBet.crumb)
    var friendBets: [FriendBet]

    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String? = nil,
        latitude: Double,
        longitude: Double,
        timestamp: Date = .now,
        photoData: Data? = nil,
        deadline: Date? = nil,
        status: CrumbStatus = .active,
        afterPhotoData: Data? = nil,
        checkInDate: Date? = nil,
        locationConfidence: Double? = nil,
        photoSimilarity: Double? = nil,
        friendBets: [FriendBet] = []
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.photoData = photoData
        self.deadline = deadline ?? timestamp.addingTimeInterval(86_400)
        self.statusRaw = status.rawValue
        self.afterPhotoData = afterPhotoData
        self.checkInDate = checkInDate
        self.locationConfidence = locationConfidence
        self.photoSimilarity = photoSimilarity
        self.friendBets = friendBets
        self.isReturned = status == .returned
        self.returnedAt = status == .returned ? checkInDate : nil
    }

    var note: String? {
        get { subtitle }
        set { subtitle = newValue }
    }

    var beforePhotoData: Data? {
        get { photoData }
        set { photoData = newValue }
    }

    var status: CrumbStatus {
        get { CrumbStatus(rawValue: statusRaw) ?? (isReturned ? .returned : .active) }
        set {
            statusRaw = newValue.rawValue
            switch newValue {
            case .active:
                isReturned = false
                returnedAt = nil
            case .returned:
                isReturned = true
                if returnedAt == nil { returnedAt = checkInDate ?? .now }
                if checkInDate == nil { checkInDate = returnedAt }
            case .missed:
                isReturned = false
                returnedAt = nil
            }
        }
    }

    var isActive: Bool {
        status == .active
    }

    var isExpired: Bool {
        status == .active && deadline < .now
    }

    var timeRemaining: TimeInterval {
        max(0, deadline.timeIntervalSinceNow)
    }

    var friendBetCount: Int {
        friendBets.count
    }

    func applyReturn(
        at date: Date = .now,
        afterPhoto: Data?,
        confidence: Double?,
        similarity: Double?
    ) {
        let returnedInTime = date <= deadline
        status = returnedInTime ? .returned : .missed
        checkInDate = date
        afterPhotoData = afterPhoto
        locationConfidence = confidence
        photoSimilarity = similarity
        if returnedInTime {
            returnedAt = date
        }
    }
}
