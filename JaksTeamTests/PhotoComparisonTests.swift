import XCTest
@testable import JaksTeam

@MainActor
final class PhotoComparisonTests: XCTestCase {
    func testCrumbWithPhoto() throws {
        let data = "test".data(using: .utf8)
        let crumb = Crumb(title: "Photo Crumb", latitude: 37.7749, longitude: -122.4194, photoData: data)
        XCTAssertNotNil(crumb.beforePhotoData)
    }

    func testCrumbWithoutPhoto() throws {
        let crumb = Crumb(title: "No Photo", latitude: 37.7749, longitude: -122.4194)
        XCTAssertNil(crumb.beforePhotoData)
    }

    func testMultipleCrumbsUniqueIDs() throws {
        let crumb1 = Crumb(title: "First", latitude: 0, longitude: 0)
        let crumb2 = Crumb(title: "Second", latitude: 1, longitude: 1)
        XCTAssertNotEqual(crumb1.id, crumb2.id)
    }

    func testPhotoComparisonMarksMatch() {
        let result = JaksTeamStore.comparePhotos(before: Data([1, 2, 3]), after: Data([1, 2, 3]), userMarkedMatch: true)
        XCTAssertTrue(result.isMatch)
    }
}
