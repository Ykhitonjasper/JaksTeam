import Foundation
import SwiftData
@testable import JaksTeam

func createInMemoryContainer() -> ModelContainer {
    let schema = Schema([Crumb.self, FriendBet.self])
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    return try! ModelContainer(for: schema, configurations: [config])
}
