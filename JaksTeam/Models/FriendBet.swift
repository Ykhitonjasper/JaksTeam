import Foundation
import SwiftData

enum BetPrediction: String, Codable, CaseIterable, Sendable {
    case willReturn
    case willMiss

    var displayName: String {
        switch self {
        case .willReturn: "Will return"
        case .willMiss: "Will miss"
        }
    }
}

enum BetResult: String, Codable, Sendable {
    case pending
    case won
    case lost

    var displayName: String {
        switch self {
        case .pending: "Pending"
        case .won: "Won"
        case .lost: "Lost"
        }
    }
}

@Model
final class FriendBet {
    var id: UUID
    var bettorName: String
    var predictedOutcomeRaw: String
    var actualOutcomeRaw: String?
    var isSettled: Bool
    var createdAt: Date
    var crumb: Crumb?

    init(
        id: UUID = UUID(),
        bettorName: String,
        prediction: BetPrediction,
        crumb: Crumb? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.bettorName = bettorName
        self.predictedOutcomeRaw = prediction.rawValue
        self.actualOutcomeRaw = nil
        self.isSettled = false
        self.createdAt = createdAt
        self.crumb = crumb
    }

    var prediction: BetPrediction {
        get { BetPrediction(rawValue: predictedOutcomeRaw) ?? .willReturn }
        set { predictedOutcomeRaw = newValue.rawValue }
    }

    var result: BetResult {
        guard isSettled else { return .pending }
        guard let actualOutcomeRaw,
              let actual = BetPrediction(rawValue: actualOutcomeRaw) else {
            return .pending
        }
        return actual == prediction ? .won : .lost
    }

    func settle(actual: BetPrediction) {
        actualOutcomeRaw = actual.rawValue
        isSettled = true
    }
}
