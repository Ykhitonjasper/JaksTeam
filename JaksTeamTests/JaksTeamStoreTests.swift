import XCTest
import SwiftData
import CoreLocation
@testable import JaksTeam

@MainActor
final class JaksTeamStoreTests: XCTestCase {
    func testAddAndSettleFriendBet() throws {
        let container = createInMemoryContainer()
        let store = JaksTeamStore()
        store.bind(context: container.mainContext)

        let crumb = try store.addBreadcrumb(
            title: "Bet Test",
            note: nil,
            location: CLLocationCoordinate2D(latitude: 1, longitude: 2),
            beforePhoto: Data([0xFF]),
            deadline: .now.addingTimeInterval(3600)
        )

        try store.addFriendBet(to: crumb, bettorName: "Alex", prediction: .willReturn)
        XCTAssertEqual(crumb.friendBets.count, 1)

        try store.completeBreadcrumb(
            crumb,
            afterPhoto: Data([0xFE]),
            confidence: 0.9,
            comparison: PhotoComparisonResult(similarity: 0.9, isMatch: true)
        )

        XCTAssertEqual(crumb.friendBets.first?.result, .won)
    }

    func testExpiredCrumbMarkedMissed() throws {
        let container = createInMemoryContainer()
        let context = container.mainContext
        let store = JaksTeamStore()
        store.bind(context: context)

        let crumb = Crumb(
            title: "Late",
            latitude: 0,
            longitude: 0,
            deadline: .now.addingTimeInterval(-60)
        )
        context.insert(crumb)
        try context.save()

        store.load()
        XCTAssertEqual(crumb.status, .missed)
    }

    func testFreeLimitBlocksCreation() {
        let store = JaksTeamStore()
        XCTAssertTrue(store.canCreateBreadcrumb(isProUnlocked: false, freeLimit: 3))
        XCTAssertFalse(store.canCreateBreadcrumb(isProUnlocked: false, freeLimit: 0))
        XCTAssertTrue(store.canCreateBreadcrumb(isProUnlocked: true, freeLimit: 0))
    }
}
