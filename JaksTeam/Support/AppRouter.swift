import Foundation
import SwiftUI

final class AppRouter: ObservableObject {
    enum Tab: String, CaseIterable {
        case active = "Active"
        case archive = "Archive"
        case stats = "Stats"
        case profile = "Profile"
    }

    @Published var selectedTab: Tab = .active
    @Published var activePath = NavigationPath()
    @Published var archivePath = NavigationPath()
    @Published var statsPath = NavigationPath()
    @Published var profilePath = NavigationPath()

    func push(_ destination: any Hashable, for tab: Tab) {
        switch tab {
        case .active: activePath.append(destination)
        case .archive: archivePath.append(destination)
        case .stats: statsPath.append(destination)
        case .profile: profilePath.append(destination)
        }
    }
}
