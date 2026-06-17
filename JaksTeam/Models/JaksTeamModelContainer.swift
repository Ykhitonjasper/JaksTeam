import Foundation
import SwiftData

enum JaksTeamModelContainer {
    @MainActor
    static let shared: ModelContainer = {
        let schema = Schema([
            Crumb.self,
            FriendBet.self,
        ])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
