import XCTest
import SwiftData
@testable import JaksTeam

@MainActor
final class SwiftDataPersistenceTests: XCTestCase {
    func testInsertAndFetchCrumb() throws {
        let container = createInMemoryContainer()
        let context = container.mainContext

        let crumb = Crumb(title: "Test Crumb", subtitle: "Subtitle", latitude: 55.7558, longitude: 37.6173)
        context.insert(crumb)
        try context.save()

        let descriptor = FetchDescriptor<Crumb>()
        let results = try context.fetch(descriptor)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.title, "Test Crumb")
        XCTAssertEqual(results.first?.status, .active)
    }

    func testInsertAndFetchFriendBet() throws {
        let container = createInMemoryContainer()
        let context = container.mainContext

        let crumb = Crumb(title: "Bet Crumb", latitude: 0, longitude: 0)
        let bet = FriendBet(bettorName: "Alex", prediction: .willReturn, crumb: crumb)
        context.insert(crumb)
        context.insert(bet)
        try context.save()

        let descriptor = FetchDescriptor<FriendBet>()
        let results = try context.fetch(descriptor)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.bettorName, "Alex")
        XCTAssertEqual(results.first?.prediction, .willReturn)
    }

    func testDeleteCrumb() throws {
        let container = createInMemoryContainer()
        let context = container.mainContext

        let crumb = Crumb(title: "Delete Me", latitude: 0, longitude: 0)
        context.insert(crumb)
        try context.save()

        context.delete(crumb)
        try context.save()

        let descriptor = FetchDescriptor<Crumb>()
        let results = try context.fetch(descriptor)

        XCTAssertTrue(results.isEmpty)
    }

    func testMarkCrumbReturned() throws {
        let container = createInMemoryContainer()
        let context = container.mainContext

        let crumb = Crumb(title: "Return Test", latitude: 0, longitude: 0)
        context.insert(crumb)
        try context.save()

        crumb.applyReturn(afterPhoto: nil, confidence: 0.9, similarity: 0.88)
        try context.save()

        XCTAssertEqual(crumb.status, .returned)
        XCTAssertNotNil(crumb.checkInDate)
    }

    func testCrumbDefaultValues() throws {
        let crumb = Crumb(title: "Defaults", latitude: 10, longitude: 20)

        XCTAssertEqual(crumb.status, .active)
        XCTAssertNil(crumb.afterPhotoData)
        XCTAssertNil(crumb.note)
        XCTAssertGreaterThan(crumb.deadline, crumb.timestamp)
    }
}
